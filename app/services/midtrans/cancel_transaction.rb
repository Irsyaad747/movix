module Midtrans
  # Best-effort: minta Midtrans membatalkan transaksi yang masih pending.
  # Kegagalan di sini tidak boleh menggagalkan pembatalan booking lokal.
  class CancelTransaction
    def self.call(booking)
      new(booking).call
    end

    def initialize(booking)
      @booking = booking
    end

    def call
      payment = @booking.payment
      return if payment.blank? || payment.snap_token.blank? || Midtrans.server_key.blank?

      order_id = payment.order_id.presence || @booking.booking_code
      url = "#{Midtrans.core_base_url}/v2/#{CGI.escape(order_id)}/cancel"

      HttpClient.post(url: url, body: {}, server_key: Midtrans.server_key)
    rescue Midtrans::Error => e
      Rails.logger.warn("[Midtrans] Gagal membatalkan transaksi #{order_id}: #{e.message}")
    end
  end
end
