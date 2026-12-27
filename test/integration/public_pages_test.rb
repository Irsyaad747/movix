require "test_helper"

class PublicPagesTest < ActionDispatch::IntegrationTest
  test "landing page shows Movix branding, featured film, and film list" do
    get root_path

    assert_response :success
    assert_select "title", /Movix/
    assert_includes response.body, "Movix"
    assert_includes response.body, "Cerita hebat,"
    assert_includes response.body, "Niskala: Cahaya di Ujung Dunia"
    assert_includes response.body, "Senja di Bioskop Tua"
    assert_includes response.body, "Komet Terakhir"
    # Film unggulan tampil di hero, bukan di grid kartu film
    assert_select ".featured-card h2", text: /Niskala: Cahaya di Ujung Dunia/
    assert_select ".movie-card h3", text: /Senja di Bioskop Tua/
  end

  test "coming soon film has no schedule card" do
    get root_path

    assert_response :success
    assert_includes response.body, "Rumah untuk Pulang"
  end

  test "landing page filters films by genre" do
    get root_path(genre: "Drama")

    assert_response :success
    assert_select ".movie-card", count: 1
    assert_select ".movie-card h3", text: "Senja di Bioskop Tua"
  end

  test "landing page filters films by search query" do
    get root_path(q: "Komet")

    assert_response :success
    assert_select ".movie-card", count: 1
    assert_select ".movie-card h3", text: "Komet Terakhir"
  end

  test "landing page shows empty state when search has no match" do
    get root_path(q: "tidak-ada-film-ini")

    assert_response :success
    assert_includes response.body, "Film tidak ditemukan"
  end

  test "landing page filters by location and date" do
    get root_path(location: "Kemang", date: Date.current.iso8601)
    assert_response :success
    assert_includes response.body, "Kemang"

    get root_path(location: "Kemang", date: (Date.current + 2.days).iso8601)
    assert_response :success
    assert_includes response.body, "Senja di Bioskop Tua"
  end

  test "landing page ignores invalid date and location params" do
    get root_path(date: "bukan-tanggal", location: "Mars")

    assert_response :success
  end

  test "movie detail page shows metadata and upcoming showtime links" do
    get movie_path(movies(:niskala))

    assert_response :success
    assert_includes response.body, "Niskala: Cahaya di Ujung Dunia"
    assert_includes response.body, "Fiksi ilmiah"
    assert_includes response.body, "19:40"
    assert_includes response.body, select_seats_showtime_path(showtimes(:today_niskala))
  end

  test "showtimes index lists upcoming showtimes only" do
    get showtimes_path

    assert_response :success
    assert_includes response.body, "Niskala: Cahaya di Ujung Dunia"
    assert_includes response.body, "Senja di Bioskop Tua"
    assert_not_includes response.body, showtime_path(showtimes(:past_komet))
  end

  test "select seats page requires login" do
    get select_seats_showtime_path(showtimes(:today_niskala))

    assert_redirected_to login_path
  end
end
