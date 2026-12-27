module Midtrans
  # Membuat transaksi Snap untuk sebuah booking lalu menyimpan token + URL redirect.
  class CreateTransaction
    SNAP_PATH = "/snap/v1/transactions"

    def self.call(booking)
      new(booking).call
    end

    def initialize(booking)
      @booking = booking
      @payment = booking.payment
    end

    def call
      raise Midtrans::Error, "Midtrans belum dikonfigurasi (MIDTRANS_SERVER_KEY kosong)." if Midtrans.server_key.blank?
      raise Midtrans::Error, "Booking tidak menunggu pembayaran." unless @booking.pending?
      return @payment if reusable_token?

      response = HttpClient.post(
        url: "#{Midtrans.snap_base_url}#{SNAP_PATH}",
        body: payload,
        server_key: Midtrans.server_key
      )

      if response["token"].blank? || response["redirect_url"].blank?
        raise Midtrans::Error, "Respons Midtrans tidak lengkap."
      end

      @payment.update!(
        order_id: order_id,
        snap_token: response["token"],
        snap_redirect_url: response["redirect_url"]
      )

      @payment
    end

    private

    def reusable_token?
      @payment.snap_redirect_url.present? && @payment.updated_at.present? && @payment.updated_at > 23.hours.ago
    end

    def order_id
      @payment.order_id.presence || @booking.booking_code
    end

    def quantity
      @booking.booking_seats.size
    end

    def unit_price
      @booking.showtime.price.to_i
    end

    def payload
      {
        transaction_details: {
          order_id: order_id,
          gross_amount: unit_price * quantity
        },
        item_details: [
          {
            id: @booking.showtime.movie_id.to_s,
            price: unit_price,
            quantity: quantity,
            name: "Tiket #{@booking.showtime.movie.title}"[0, 50]
          }
        ],
        customer_details: {
          first_name: @booking.user.name.to_s.strip[0, 50],
          email: @booking.user.email
        },
        callbacks: {
          finish: finish_url
        },
        expiry: {
          start_time: Time.current.strftime("%Y-%m-%d %H:%M:%S %z"),
          unit: "hour",
          duration: 2
        }
      }
    end

    def finish_url
      Rails.application.routes.url_helpers.booking_url(
        @booking,
        host: Midtrans.app_host,
        protocol: Midtrans.app_protocol
      )
    end
  end
end
