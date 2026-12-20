# frozen_string_literal: true

require "openssl"
require "socket"
require_relative "response"
require_relative "wire"

module SpinUnfurl
  # One request per connection, redirects followed, and every hop checked by the resolver.
  class Client
    MAX_REDIRECTS = 5

    Request = Struct.new(:verb, :link) do
      def to_s
        "#{verb} #{link.target} HTTP/1.1\r\nHost: #{link.authority}\r\nUser-Agent: Ruby\r\nAccept: */*\r\n" \
          "Accept-Encoding: identity\r\nConnection: close\r\n\r\n"
      end
    end

    def initialize(resolver, deadline)
      @resolver = resolver
      @deadline = deadline
    end

    # The response at the end of at most MAX_REDIRECTS redirects, or nil.
    def fetch(link, verb)
      (MAX_REDIRECTS + 1).times do
        route = @resolver.route(link)
        return nil if route.nil?

        response = exchange(Request.new(verb, link), route)
        return response unless response.redirect?

        link = link.follow(response.location)
        return nil if link.nil?
      end
      nil
    rescue SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Refused
      nil
    end

    private

    def exchange(request, route)
      wire = Wire.new(route, @deadline)
      begin
        wire.secure(request.link.host) if request.link.scheme == "https"
        wire.write(request.to_s)
        response = Response.read(wire)
        response.read_body(wire) if request.verb == "GET" && response.page?
        response
      ensure
        wire.close
      end
    end
  end
end
