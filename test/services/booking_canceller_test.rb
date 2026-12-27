require "test_helper"

class BookingCancellerTest < ActiveSupport::TestCase
  test "cancels a pending booking, cancels its payment, and releases seats" do
    booking = bookings(:pending)
    seat = seats(:senja_c1)
    assert seat.booked?

    result = BookingCanceller.call(booking, cancel_midtrans: false)

    assert result
    assert booking.reload.cancelled?
    assert booking.payment.reload.cancelled?
    assert_not seat.reload.booked?
  end

  test "does not cancel an already paid booking" do
    booking = bookings(:paid)

    result = BookingCanceller.call(booking, cancel_midtrans: false)

    assert_not result
    assert booking.reload.paid?
    assert booking.payment.reload.paid?
    assert seats(:niskala_a1).reload.booked?
  end

  test "is idempotent for already cancelled bookings" do
    booking = bookings(:pending)
    BookingCanceller.call(booking, cancel_midtrans: false)

    assert_not BookingCanceller.call(booking.reload, cancel_midtrans: false)
  end

  test "asks Midtrans to cancel when requested and ignores Midtrans failures" do
    booking = bookings(:pending)
    called_with = nil

    stub_method(Midtrans::CancelTransaction, :call, ->(arg) { called_with = arg }) do
      BookingCanceller.call(booking, cancel_midtrans: true)
    end

    assert_equal booking, called_with
    assert booking.reload.cancelled?
  end
end
