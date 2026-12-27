class BookingCreator
  MAX_SEATS_PER_BOOKING = 4

  class InvalidSelection < StandardError
    def initialize(message = "Pilih 1 sampai 4 kursi yang tersedia.")
      super
    end
  end

  class SeatUnavailable < StandardError
    def initialize(message = "Maaf, salah satu kursi baru saja terisi. Silakan pilih kursi lain.")
      super
    end
  end

  def self.call(user:, showtime:, seat_ids:)
    new(user: user, showtime: showtime, seat_ids: seat_ids).call
  end

  def initialize(user:, showtime:, seat_ids:)
    @user = user
    @showtime = showtime
    @seat_ids = Array(seat_ids).map(&:to_i).uniq
  end

  def call
    raise InvalidSelection if @seat_ids.empty? || @seat_ids.size > MAX_SEATS_PER_BOOKING

    ActiveRecord::Base.transaction do
      seats = @showtime.seats.where(id: @seat_ids).order(:id).lock.to_a

      # Pastikan semua kursi yang diminta memang milik jadwal ini.
      raise InvalidSelection if seats.size != @seat_ids.size
      raise SeatUnavailable if seats.any?(&:booked?)

      booking = @user.bookings.create!(
        showtime: @showtime,
        booking_code: generate_booking_code,
        total_price: @showtime.price * seats.size,
        status: "pending"
      )

      seats.each do |seat|
        booking.booking_seats.create!(seat: seat)
        seat.update!(booked: true)
      end

      Payment.create!(
        booking: booking,
        order_id: booking.booking_code,
        amount: booking.total_price,
        status: "pending"
      )

      booking
    end
  end

  private

  def generate_booking_code
    loop do
      code = "MVX-#{SecureRandom.hex(4).upcase}"
      break code unless Booking.exists?(booking_code: code)
    end
  end
end
