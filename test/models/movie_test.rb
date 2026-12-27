require "test_helper"

class MovieTest < ActiveSupport::TestCase
  test "valid with title, genre, and status" do
    movie = Movie.new(title: "Judul Baru", genre: "Drama", status: "now_showing")
    assert movie.valid?
    assert movie.now_showing?
  end

  test "requires title and genre" do
    movie = Movie.new
    assert_not movie.valid?
    assert_includes movie.errors[:title], "can't be blank"
    assert_includes movie.errors[:genre], "can't be blank"
  end

  test "rejects unknown status" do
    assert_raises(ArgumentError) { Movie.new(status: "archived") }
  end

  test "validates imdb rating range" do
    movie = movies(:niskala)
    movie.imdb_rating = 11
    assert_not movie.valid?
    assert movie.errors[:imdb_rating].any?
  end

  test "defaults status to now_showing" do
    assert_equal "now_showing", Movie.new.status
  end
end
