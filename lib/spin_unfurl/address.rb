# frozen_string_literal: true

require_relative "address/ipv4"
require_relative "address/ipv6"

module SpinUnfurl
  # Whether an IP address is on the public internet. Anything that is not clearly public,
  # text that is no address included, is not.
  module Address
    def self.public?(ip)
      ip.include?(":") ? IPv6.public?(ip) : IPv4.public?(ip)
    end
  end
end
