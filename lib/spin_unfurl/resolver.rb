# frozen_string_literal: true

require "socket"
require_relative "address"

module SpinUnfurl
  # Where to connect for a link. A name is looked up once, every address it has must be
  # public, and the connection goes to the address that was checked.
  class Resolver
    Route = Struct.new(:ip, :port)

    # connect_to sends the names it lists to "ip:port", with no address check. For tests.
    def initialize(connect_to)
      @connect_to = connect_to
    end

    # A Route, or nil when the link may not be fetched.
    def route(link)
      pinned = @connect_to.fetch(link.host, "")
      return pinned_route(pinned) unless pinned.empty?

      ip = public_ip(link)
      ip.empty? ? nil : Route.new(ip, link.port)
    rescue SocketError, SystemCallError
      nil
    end

    private

    def pinned_route(pinned)
      colon = pinned.rindex(":").to_i
      Route.new(pinned[0, colon].to_s, pinned[(colon + 1)..].to_s.to_i)
    end

    # The first address of the host when every one is public, else "".
    def public_ip(link)
      ips = addresses(link)
      ips.all? { |ip| Address.public?(ip) } ? ips.first.to_s : ""
    end

    def addresses(link)
      host = link.host
      return [host] if host.include?(":") || host.match?(/\A[0-9.]+\z/)

      Socket.getaddrinfo(host, link.port, nil, Socket::SOCK_STREAM).map { |row| row[3].to_s }.uniq
    end
  end
end
