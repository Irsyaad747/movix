module Midtrans
  # Memproses notifikasi (webhook) Midtrans.
  # Satu-satunya jalur yang boleh mengubah status pembayaran menjadi paid.
  class NotificationHandler
    PAID_STATUSES = %w[capture settlement].freeze

    def self.call(payload)
      new(payload).call
    end

    def initialize(payload)
      @payload = payload.to_h.stringify_keys
    end

    def call
      raise Midtrans::Error, "MIDTRANS_SERVER_KEY belum diatur." if Midtrans.server_key.blank?

      verify_signature!

      booking = Booking.find_by(booking_code: order_id)
      raise Midtrans::UnknownOrder, "Booking #{order_id} tidak ditemukan." if booking.nil?

      payment = booking.payment
      raise Midtrans::UnknownOrder, "Pembayaran untuk #{order_id} tidak ditemukan." if payment.nil?

      verify_amount!(payment)

      result = nil
      ActiveRecord::Base.transaction do
        booking.lock!
        payment.lock!
        result = apply_status!(booking, payment)
      end
      result
    end

    private

    def apply_status!(booking, payment)
      # Idempotent: notifikasi ulang untuk pembayaran yang sudah final diabaikan.
      return payment if terminal?(booking, payment)

      case transaction_status
      when *PAID_STATUSES
        if transaction_status == "capture" && fraud_status == "challenge"
          mark_pending!(payment)
        else
          mark_paid!(booking, payment)
        end
      when "pending"
        mark_pending!(payment)
      when "deny", "cancel", "failure"
        mark_cancelled!(booking, payment, payment_status: "failed")
      when "expire"
        mark_cancelled!(booking, payment, payment_status: "expired", booking_status: "expired")
      when "refund", "partial_refund"
        mark_cancelled!(booking, payment, payment_status: "refunded")
      else
        Rails.logger.info("[Midtrans] Status tidak dikenal: #{transaction_status.inspect}")
        payment
      end
    end

    def terminal?(booking, payment)
      payment.paid? || booking.cancelled? || booking.expired?
    end

    def mark_pending!(payment)
      payment.update!(
        status: "pending",
        order_id: order_id,
        transaction_id: presence(transaction_id) || payment.transaction_id,
        payment_method: presence(payment_type) || payment.payment_method
      )
      payment
    end

    def mark_paid!(booking, payment)
      payment.update!(
        status: "paid",
        paid_at: Time.current,
        order_id: order_id,
        transaction_id: presence(transaction_id) || payment.transaction_id,
        payment_method: presence(payment_type) || payment.payment_method
      )
      booking.update!(status: "paid")
      payment
    end

    def mark_cancelled!(booking, payment, payment_status:, booking_status: "cancelled")
      payment.update!(
        status: payment_status,
        order_id: order_id,
        transaction_id: presence(transaction_id) || payment.transaction_id,
        payment_method: presence(payment_type) || payment.payment_method
      )
      booking.update!(status: booking_status)
      booking.release_seats!
      payment
    end

    def verify_signature!
      raw = "#{order_id}#{status_code}#{gross_amount}#{Midtrans.server_key}"
      expected = Digest::SHA512.hexdigest(raw)
      given = signature_key.downcase

      return if given.present? && ActiveSupport::SecurityUtils.secure_compare(expected, given)

      raise Midtrans::InvalidSignature, "Signature notifikasi Midtrans tidak valid."
    end

    def verify_amount!(payment)
      actual = BigDecimal(gross_amount)
      raise Midtrans::InvalidAmount, "Nominal notifikasi tidak sesuai." unless actual == payment.amount.to_d
    rescue ArgumentError
      raise Midtrans::InvalidAmount, "Nominal notifikasi tidak valid."
    end

    def presence(value)
      value.presence
    end

    def order_id = @payload["order_id"].to_s
    def status_code = @payload["status_code"].to_s
    def gross_amount = @payload["gross_amount"].to_s
    def signature_key = @payload["signature_key"].to_s
    def transaction_status = @payload["transaction_status"].to_s
    def fraud_status = @payload["fraud_status"].to_s
    def transaction_id = @payload["transaction_id"].to_s
    def payment_type = @payload["payment_type"].to_s
  end
end
