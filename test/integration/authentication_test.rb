require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  test "guest is redirected from protected pages to login" do
    [ bookings_path, profile_path, admin_path, payments_path ].each do |path|
      get path
      assert_redirected_to login_path
    end
  end

  test "user can register and is logged in as customer" do
    assert_difference -> { User.count } => 1 do
      post register_path, params: {
        user: {
          name: "Penonton Baru",
          email: "baru@movix.test",
          password: "password123",
          password_confirmation: "password123",
          role: "admin"
        }
      }
    end

    user = User.find_by!(email: "baru@movix.test")
    assert user.customer?, "role should never be assignable through registration"
    assert_redirected_to root_path

    get profile_path
    assert_response :success
    assert_includes response.body, "Penonton Baru"
  end

  test "registration fails with mismatched confirmation" do
    assert_no_difference -> { User.count } do
      post register_path, params: {
        user: {
          name: "Penonton Baru",
          email: "baru@movix.test",
          password: "password123",
          password_confirmation: "password-lain"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "login succeeds with correct credentials and redirects to intended page" do
    get bookings_path
    assert_redirected_to login_path

    post login_path, params: { email: "demo@movix.test", password: "password123" }

    assert_redirected_to bookings_path
    follow_redirect!
    assert_response :success
  end

  test "login fails with wrong password" do
    post login_path, params: { email: "demo@movix.test", password: "salah" }

    assert_response :unprocessable_entity
    assert_includes response.body, "Email atau password salah."
  end

  test "logout clears the session" do
    sign_in_as users(:customer)

    delete logout_path
    assert_redirected_to root_path

    get profile_path
    assert_redirected_to login_path
  end

  test "logout uses DELETE only" do
    post logout_path
    assert_response :not_found
  end

  test "login page redirects to root when already logged in" do
    sign_in_as users(:customer)

    get login_path
    assert_redirected_to root_path
  end
end
