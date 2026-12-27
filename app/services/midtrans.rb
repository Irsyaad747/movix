module Midtrans
  class Error < StandardError; end
  class InvalidSignature < Error; end
  class UnknownOrder < Error; end
  class InvalidAmount < Error; end

  class << self
    def server_key
      ENV.fetch("MIDTRANS_SERVER_KEY", "").to_s.strip
    end

    def client_key
      ENV.fetch("MIDTRANS_CLIENT_KEY", "").to_s.strip
    end

    def production?
      ENV["MIDTRANS_PRODUCTION"] == "true"
    end

    def snap_base_url
      production? ? "https://app.midtrans.com" : "https://app.sandbox.midtrans.com"
    end

    def core_base_url
      production? ? "https://api.midtrans.com" : "https://api.sandbox.midtrans.com"
    end

    def app_host
      raw = ENV["APP_HOST"].presence ||
            ENV["VERCEL_PROJECT_PRODUCTION_URL"].presence ||
            ENV["VERCEL_URL"].presence ||
            "localhost:3000"

      raw.sub(%r{\Ahttps?://}, "").chomp("/")
    end

    def app_protocol
      app_host.start_with?("localhost", "127.0.0.1") ? "http" : "https"
    end
  end
end
