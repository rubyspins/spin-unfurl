# frozen_string_literal: true

module SpinUnfurl
  class Link
    # The strict reading of a URL behind Link.parse.
    module Parser
      MAX_URL = 2000
      URL = %r{\A(https?)://([^/?#\\]*)([^#]*)}i
      NAME = /\A[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*\z/

      class << self
        def parse(url)
          return nil if url.bytesize > MAX_URL || !url.valid_encoding?

          match = url.strip.match(URL)
          return nil if match.nil?

          scheme = match[1].to_s.downcase
          host = host_of(match[2].to_s, scheme)
          target = target_of(match[3].to_s)
          host.nil? || target.nil? ? nil : Link.new(scheme, host, target)
        end

        private

        def host_of(authority, scheme)
          return nil if authority.empty? || authority.include?("@")

          host, port = authority.start_with?("[") ? split_bracketed(authority) : split_plain(authority)
          return nil unless usual_port?(port.to_s, scheme)

          valid_host(host.to_s.downcase.delete_suffix("."))
        end

        # "[::1]:80" as ["::1", ":80"]; an empty host when the brackets hold no IPv6 address.
        def split_bracketed(authority)
          close = authority.index("]")
          return ["", ""] if close.nil?

          host = authority[1, close - 1].to_s
          host = "" unless host.match?(/\A[0-9a-fA-F:.]+\z/) && host.include?(":")
          [host, authority[(close + 1)..].to_s]
        end

        def split_plain(authority)
          colon = authority.index(":")
          return [authority, ""] if colon.nil?

          [authority[0, colon].to_s, authority[colon..].to_s]
        end

        def usual_port?(port, scheme) = port.empty? || port == ":" || port == ":#{PORTS.fetch(scheme)}"

        def valid_host(host)
          return host if host.include?(":")

          host.bytesize <= 253 && host.match?(NAME) ? host : nil
        end

        def target_of(rest)
          target = escape(rest.start_with?("/") ? rest : "/#{rest}")
          target.match?(/[\x00-\x20\x7f]/) ? nil : target
        end

        # Bytes outside printable ASCII, percent-encoded, as browsers send them.
        def escape(text)
          return text if text.ascii_only?

          out = +""
          text.each_byte { |byte| out << (byte > 0x7e ? format("%%%02X", byte) : byte.chr) }
          out
        end
      end
    end
  end
end
