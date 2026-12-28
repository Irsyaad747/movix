require "net/http"
require "uri"
require "json"
require "openssl"
require "timeout"
require "socket"


module Midtrans
  # Pembungkus tipis Net::HTTP untuk API Midtrans.
  class HttpClient
    OPEN_TIMEOUT = 5
    READ_TIMEOUT = 15

    def self.post(url:, body:, server_key:)
      new.post(url: url, body: body, server_key: server_key)
    end

    def post(url:, body:, server_key:)
      uri = URI.parse(url)
      request = Net::HTTP::Post.new(uri)
      request.basic_auth(server_key, "")
      request["Content-Type"] = "application/json"
      request["Accept"] = "application/json"
      request.body = JSON.generate(body)

      response = build_http(uri).request(request)
      parsed = parse_body(response.body)

      unless response.is_a?(Net::HTTPSuccess)
        messages = Array(parsed["error_messages"]).join(", ")
        raise Midtrans::Error, messages.presence || "Midtrans membalas HTTP #{response.code}"
      end

      parsed
    rescue Timeout::Error, SocketError, OpenSSL::SSL::SSLError, SystemCallError => e
      raise Midtrans::Error, "Tidak dapat terhubung ke Midtrans (#{e.class})"
    end

    private

    def build_http(uri)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = OPEN_TIMEOUT
      http.read_timeout = READ_TIMEOUT
      http
    end

    def parse_body(body)
      return {} if body.blank?

      JSON.parse(body)
    rescue JSON::ParserError
      {}
    end
  end
end
