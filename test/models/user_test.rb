require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "normalizes email and requires a unique address" do
    user = User.new(name: "Baru", email: "  DEMO@Movix.Test ", password: "password123", password_confirmation: "password123")

    assert_not user.valid?
    assert_equal "demo@movix.test", user.email
    assert user.errors[:email].any?
  end

  test "requires password of at least 8 characters on create" do
    user = User.new(name: "Baru", email: "baru@movix.test", password: "short", password_confirmation: "short")

    assert_not user.valid?
    assert user.errors[:password].any?
  end

  test "authenticates with bcrypt password" do
    assert users(:customer).authenticate("password123")
    assert_not users(:customer).authenticate("wrong-password")
  end

  test "roles default to customer" do
    assert User.new.customer?
    assert users(:admin).admin?
  end
end
