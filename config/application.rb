require_relative "boot"

require "rails/all"

Bundler.require(*Rails.groups)

module CinemaTicket
  class Application < Rails::Application
    config.load_defaults 8.1

    config.autoload_lib(ignore: %w[assets tasks])

    # Waktu lokal bioskop
    config.time_zone = "Asia/Jakarta"
    config.active_record.default_timezone = :utc
  end
end
