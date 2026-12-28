# frozen_string_literal: true

require_relative "link/parser"

module SpinUnfurl
  # An absolute http or https URL to fetch: no user or password, only the scheme's usual
  # port, and a host that is a plain ASCII name or an IP address.
  class Link
    PORTS = { "http" => 80, "https" => 443 }.freeze

    # A Link, or nil for anything else.
    def self.parse(url) = Parser.parse(url)

    attr_reader :scheme, :host, :target

    def initialize(scheme, host, target)
      @scheme = scheme
      @host = host
      @target = target
    end

    def port = PORTS.fetch(@scheme)
    def authority = @host.include?(":") ? "[#{@host}]" : @host
    def origin = "#{@scheme}://#{authority}"
    def to_s = "#{origin}#{@target}"
    def path = @target.split("?").first.to_s

    # The same path and query on another host.
    def with_host(host) = Link.new(@scheme, host, @target)

    # Where a redirect goes from here, or nil for anything but http and https.
    def follow(location)
      location = location.strip
      return Link.parse(location) if location.match?(%r{\Ahttps?://}i)
      return nil if location.empty? || location.match?(/\A[a-z][a-z0-9+.-]*:/i)
      return Link.parse("#{@scheme}:#{location}") if location.start_with?("//")

      Link.parse("#{origin}#{absolute_path(location)}")
    end

    private

    def absolute_path(location)
      return location if location.start_with?("/")

      "#{path[0, path.rindex("/").to_i + 1]}#{location}"
    end
  end
end
