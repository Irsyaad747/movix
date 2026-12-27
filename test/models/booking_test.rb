require "test_helper"

class BookingTest < ActiveSupport::TestCase
  test "release_seats! frees every booked seat of the booking" do
    booking = bookings(:pending)
    seat = seats(:senja_c1)
    assert seat.booked?

    booking.release_seats!

    assert_not seat.reload.booked?
  end

  test "release_seats! does not touch seats from other bookings" do
    booking = bookings(:pending)
    other_seat = seats(:niskala_a1)

    booking.release_seats!

    assert other_seat.reload.booked?
  end

  test "requires unique booking code and positive total price" do
    duplicate = Booking.new(
      user: users(:customer),
      showtime: showtimes(:today_niskala),
      booking_code: bookings(:paid).booking_code,
      total_price: 0,
      status: "pending"
    )

    assert_not duplicate.valid?
    assert duplicate.errors[:booking_code].any?
    assert duplicate.errors[:total_price].any?
  end

  test "status enum rejects unknown values" do
    assert_raises(ArgumentError) { Booking.new(status: "unknown") }
  end
end
