require "test_helper"

class ShowtimeTest < ActiveSupport::TestCase
  test "from_today excludes past showtimes" do
    showtimes = Showtime.from_today

    assert_includes showtimes, showtimes(:today_niskala)
    assert_not_includes showtimes, showtimes(:past_komet)
  end

  test "chronological orders by date then time" do
    ordered = showtimes(:today_niskala).movie.showtimes.from_today.chronological.to_a

    assert_equal [ "16:25", "19:40" ], ordered.map { |showtime| showtime.show_time.strftime("%H:%M") }
  end

  test "seats_available counts unbooked seats" do
    assert_equal 5, showtimes(:today_niskala).seats_available
  end

  test "requires positive price" do
    showtime = Showtime.new(movie: movies(:niskala), studio: studios(:setiabudi), show_date: Date.current, show_time: "19:40", price: 0)
    assert_not showtime.valid?
    assert showtime.errors[:price].any?
  end
end
