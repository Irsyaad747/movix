ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module StubHelper
  # Mengganti sementara sebuah singleton method dengan callable, lalu
  # mengembalikannya seperti semula. Tidak butuh gem tambahan.
  def stub_method(object, name, callable)
    singleton = object.singleton_class
    backup = :"__stub_backup_#{name}_#{object.object_id}"
    singleton.alias_method backup, name
    singleton.define_method(name) do |*args, **kwargs, &block|
      callable.call(*args, **kwargs, &block)
    end

    yield
  ensure
    singleton.alias_method name, backup
    singleton.remove_method backup
  end
end

module ActiveSupport
  class TestCase
    include StubHelper

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all
  end
end

module ActionDispatch
  class IntegrationTest
    def sign_in_as(user, password: "password123")
      post login_path, params: { email: user.email, password: password }
      assert_response :redirect
    end

    def sign_out
      delete logout_path
    end
  end
end
