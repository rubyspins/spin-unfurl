# frozen_string_literal: true

module SpinUnfurl
  module Address
    # IPv4 addresses as Integers.
    module IPv4
      # Private, loopback, link-local, shared, documentation, benchmark, multicast and
      # reserved networks, and Azure's host address, as [first address, prefix length].
      REFUSED = [
        [0x00000000, 8], [0x0a000000, 8], [0x64400000, 10], [0x7f000000, 8], [0xa83f8110, 32],
        [0xa9fe0000, 16], [0xac100000, 12], [0xc0000000, 24], [0xc0000200, 24], [0xc0586300, 24],
        [0xc0a80000, 16], [0xc6120000, 15], [0xc6336400, 24], [0xcb007100, 24], [0xe0000000, 4],
        [0xf0000000, 4]
      ].freeze

      class << self
        def public?(text)
          number = parse(text)
          !number.nil? && public_number?(number)
        end

        def public_number?(number)
          REFUSED.none? { |first, bits| (number >> (32 - bits)) == (first >> (32 - bits)) }
        end

        # A dotted quad as an Integer, or nil.
        def parse(text)
          parts = text.split(".", -1)
          return nil unless parts.size == 4 && parts.all? { |part| octet?(part) }

          parts.reduce(0) { |number, part| (number << 8) | part.to_i }
        end

        private

        def octet?(part) = part.match?(/\A\d{1,3}\z/) && part.to_i <= 255
      end
    end
  end
end
