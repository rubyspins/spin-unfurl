# frozen_string_literal: true

require_relative "ipv4"

module SpinUnfurl
  module Address
    # Only global unicast (2000::/3) outside the special ranges inside it. IPv4 inside IPv6
    # (mapped, or NAT64's well-known prefix) is checked as IPv4. Zones and the rest are refused.
    module IPv6
      MAPPED = [0, 0, 0, 0, 0, 0xffff].freeze
      NAT64 = [0x64, 0xff9b, 0, 0, 0, 0].freeze

      class << self
        def public?(text)
          groups = parse(text)
          return false if groups.nil?

          prefix = groups[0, 6]
          return IPv4.public_number?((groups[6] << 16) | groups[7]) if prefix == MAPPED || prefix == NAT64

          global?(groups[0], groups[1])
        end

        # Eight 16-bit groups, or nil. Takes "::" and a dotted quad at the end.
        def parse(text)
          return nil if !text.match?(/\A[0-9a-fA-F:.]+\z/) || text.scan("::").size > 1
          return expand(text, []) unless text.include?(".")

          head, tail = split_quad(text)
          tail.nil? ? nil : expand(head, tail)
        end

        private

        # 2001::/23 and documentation, 6to4, and the second documentation range are special.
        def global?(first, second)
          return false unless (first & 0xe000) == 0x2000
          return false if first == 0x2001 && (second < 0x200 || second == 0xdb8)

          !(first == 0x2002 || (first == 0x3fff && second < 0x1000))
        end

        # The text before a trailing dotted quad, and the quad as two groups.
        def split_quad(text)
          last = text.rindex(":")
          return [text, nil] if last.nil?

          number = IPv4.parse(text[(last + 1)..].to_s)
          return [text, nil] if number.nil?

          head = text[0, last + 1].to_s
          head = head.delete_suffix(":") unless head.end_with?("::")
          [head, [number >> 16, number & 0xffff]]
        end

        def expand(text, tail)
          halves = text.split("::", -1)
          front = groups_of(halves[0].to_s)
          back = groups_of(halves[1].to_s)
          return nil if front.nil? || back.nil?

          gap = 8 - front.size - back.size - tail.size
          return nil unless halves.size > 1 ? gap >= 1 : gap == 0

          front + Array.new(gap, 0) + back + tail
        end

        def groups_of(text)
          return [] if text.empty?

          groups = text.split(":", -1)
          return nil unless groups.all? { |group| group.match?(/\A[0-9a-fA-F]{1,4}\z/) }

          groups.map { |group| group.to_i(16) }
        end
      end
    end
  end
end
