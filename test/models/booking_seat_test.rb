require "test_helper"

class BookingSeatTest < ActiveSupport::TestCase
  test "same seat cannot be attached twice to one booking" do
    duplicate = BookingSeat.new(booking: bookings(:paid), seat: seats(:niskala_a1))
    assert_not duplicate.valid?
  end

  test "belongs to booking and seat" do
    booking_seat = booking_seats(:paid_a1)
    assert_equal bookings(:paid), booking_seat.booking
    assert_equal seats(:niskala_a1), booking_seat.seat
  end
end
