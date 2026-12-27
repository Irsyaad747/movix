require "test_helper"

class SeatTest < ActiveSupport::TestCase
  test "seat number must be unique within a showtime" do
    duplicate = Seat.new(showtime: showtimes(:today_niskala), seat_number: "A1")
    assert_not duplicate.valid?
    assert duplicate.errors[:seat_number].any?
  end

  test "same seat number may exist on another showtime" do
    seat = Seat.new(showtime: showtimes(:day3_senja), seat_number: "A1")
    assert seat.valid?
  end

  test "available scope only returns unbooked seats" do
    available = showtimes(:today_niskala).seats.available.pluck(:seat_number)

    assert_includes available, "A3"
    assert_not_includes available, "A1"
  end
end
