require "test_helper"

class BookingCreatorTest < ActiveSupport::TestCase
  setup do
    @user = users(:customer)
    @showtime = showtimes(:today_niskala)
    @seats = [ seats(:niskala_a3), seats(:niskala_a4), seats(:niskala_a5) ]
  end

  test "creates a pending booking, payment, and marks seats as booked" do
    booking = nil

    assert_difference -> { Booking.count } => 1, -> { Payment.count } => 1, -> { BookingSeat.count } => 3 do
      booking = BookingCreator.call(user: @user, showtime: @showtime, seat_ids: @seats.map(&:id))
    end

    assert booking.pending?
    assert booking.booking_code.start_with?("MVX-")
    assert_equal 150_000, booking.total_price
    assert_equal @seats.map(&:id).sort, booking.seat_ids.sort
    assert @seats.all? { |seat| seat.reload.booked? }

    payment = booking.payment
    assert payment.pending?
    assert_equal booking.booking_code, payment.order_id
    assert_equal 150_000, payment.amount
  end

  test "rejects an empty selection" do
    assert_raises(BookingCreator::InvalidSelection) do
      BookingCreator.call(user: @user, showtime: @showtime, seat_ids: [])
    end
  end

  test "rejects more than four seats in one booking" do
    too_many = @showtime.seats.where(booked: false).limit(5).pluck(:id)
    assert_operator too_many.size, :>, 4

    error = assert_raises(BookingCreator::InvalidSelection) do
      BookingCreator.call(user: @user, showtime: @showtime, seat_ids: too_many)
    end

    assert_match(/1 sampai 4/, error.message) if error.message.present?
  end

  test "rejects a seat that is already booked" do
    assert_raises(BookingCreator::SeatUnavailable) do
      BookingCreator.call(user: @user, showtime: @showtime, seat_ids: [ seats(:niskala_a1).id ])
    end
  end

  test "rejects seats belonging to another showtime" do
    assert_raises(BookingCreator::InvalidSelection) do
      BookingCreator.call(user: @user, showtime: @showtime, seat_ids: [ seats(:senja_c2).id ])
    end
  end

  test "deduplicates repeated seat ids" do
    booking = BookingCreator.call(
      user: @user,
      showtime: @showtime,
      seat_ids: [ @seats.first.id, @seats.first.id ]
    )

    assert_equal 1, booking.booking_seats.count
    assert_equal 50_000, booking.total_price
  end

  test "rolls back everything when a seat becomes unavailable mid-flight" do
    assert_no_difference -> { Booking.count } do
      assert_raises(BookingCreator::SeatUnavailable) do
        BookingCreator.call(
          user: @user,
          showtime: @showtime,
          seat_ids: [ @seats.first.id, seats(:niskala_a1).id ]
        )
      end
    end

    assert_not @seats.first.reload.booked?
  end
end
