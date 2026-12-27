require "test_helper"

class AdminAccessTest < ActionDispatch::IntegrationTest
  test "guest cannot access admin pages" do
    get admin_path
    assert_redirected_to login_path

    get admin_movies_path
    assert_redirected_to login_path
  end

  test "customer is redirected away from admin pages" do
    sign_in_as users(:customer)

    get admin_path
    assert_redirected_to root_path

    get admin_movies_path
    assert_redirected_to root_path

    get new_movie_path
    assert_redirected_to root_path
  end

  test "admin sees dashboard stats and recent bookings" do
    sign_in_as users(:admin)

    get admin_path

    assert_response :success
    assert_includes response.body, "Dashboard admin"
    assert_includes response.body, "MVX-PEND01"
    assert_includes response.body, "MVX-PAID01"
    assert_includes response.body, "Rp"
  end

  test "admin can manage films through full CRUD" do
    sign_in_as users(:admin)

    get admin_movies_path
    assert_response :success
    assert_includes response.body, "Niskala: Cahaya di Ujung Dunia"

    assert_difference -> { Movie.count } => 1 do
      post movies_path, params: {
        movie: {
          title: "Film Baru",
          genre: "Drama",
          duration: 100,
          imdb_rating: 8.2,
          poster_path: "posters/poster-senja.webp",
          status: "coming_soon",
          description: "Sinopsis singkat."
        }
      }
    end
    movie = Movie.find_by!(title: "Film Baru")
    assert_redirected_to movie_path(movie)

    patch movie_path(movie), params: { movie: { title: "Film Baru Diperbarui" } }
    assert_redirected_to movie_path(movie)
    assert_equal "Film Baru Diperbarui", movie.reload.title

    assert_difference -> { Movie.count } => -1 do
      delete movie_path(movie)
    end
    assert_redirected_to movies_path
  end

  test "invalid film form re-renders with 422" do
    sign_in_as users(:admin)

    assert_no_difference -> { Movie.count } do
      post movies_path, params: { movie: { title: "", genre: "" } }
    end
    assert_response :unprocessable_entity
  end

  test "admin can create, update, and delete studios" do
    sign_in_as users(:admin)

    get studios_path
    assert_response :success

    assert_difference -> { Studio.count } => 1 do
      post studios_path, params: { studio: { name: "Studio 9", location: "Blok M", capacity: 60 } }
    end
    studio = Studio.find_by!(name: "Studio 9")
    assert_redirected_to studio_path(studio)

    patch studio_path(studio), params: { studio: { capacity: 72 } }
    assert_equal 72, studio.reload.capacity

    get studio_path(studio)
    assert_response :success

    assert_difference -> { Studio.count } => -1 do
      delete studio_path(studio)
    end
    assert_redirected_to studios_path
  end

  test "admin can create showtime and generate 80 seats" do
    sign_in_as users(:admin)

    assert_difference -> { Showtime.count } => 1 do
      post showtimes_path, params: {
        showtime: {
          movie_id: movies(:rumah).id,
          studio_id: studios(:kemang).id,
          show_date: (Date.current + 1.day).iso8601,
          show_time: "19:00",
          price: 45_000
        }
      }
    end
    showtime = Showtime.order(:id).last
    assert_redirected_to showtime_path(showtime)

    assert_difference -> { showtime.seats.count } => 80 do
      post generate_seats_showtime_path(showtime)
    end
    assert_redirected_to showtime_path(showtime)
    assert_equal 80, showtime.seats.count

    assert_no_difference -> { showtime.seats.count } do
      post generate_seats_showtime_path(showtime)
    end

    assert_difference -> { Showtime.count } => -1 do
      delete showtime_path(showtime)
    end
    assert_redirected_to showtimes_path
  end

  test "admin showtime can be edited" do
    sign_in_as users(:admin)
    showtime = showtimes(:today_niskala)

    patch showtime_path(showtime), params: { showtime: { price: 55_000 } }

    assert_redirected_to showtime_path(showtime)
    assert_equal 55_000, showtime.reload.price
  end
end
