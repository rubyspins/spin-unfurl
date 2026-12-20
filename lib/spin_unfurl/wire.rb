# frozen_string_literal: true

require "openssl"
require "socket"
require_relative "deadline"

module SpinUnfurl
  # A connection with one deadline for every wait on it, and a buffer of what has arrived.
  class Wire
    def initialize(route, deadline)
      @deadline = deadline
      @socket = TCPSocket.new(route.ip, route.port, connect_timeout: deadline.left)
      @tls = nil
      @buffer = "".b
    end

    # TLS, with the certificate checked against host.
    def secure(host)
      context = OpenSSL::SSL::SSLContext.new
      context.set_params(verify_mode: OpenSSL::SSL::VERIFY_PEER)
      tls = OpenSSL::SSL::SSLSocket.new(@socket, context)
      tls.hostname = host
      tls.sync_close = true
      @tls = tls
      handshake(tls)
    end

    def write(data)
      until data.empty?
        sent = io.write_nonblock(data, exception: false)
        if sent.is_a?(Integer)
          data = data.byteslice(sent, data.bytesize - sent).to_s
        else
          raise IOError, "closed" if sent.nil?

          wait(sent == :wait_writable)
        end
      end
    end

    # The text up to separator, which is dropped. Raises Refused past limit bytes.
    def read_until(separator, limit)
      until (ends = @buffer.index(separator))
        raise Refused, "too large" if @buffer.bytesize > limit

        more!
      end
      take(ends + separator.bytesize).byteslice(0, ends).to_s
    end

    # Exactly count bytes.
    def read(count)
      more! while @buffer.bytesize < count
      take(count)
    end

    # Up to count bytes, or all there is when count is negative, until the server closes.
    # Raises Refused past limit bytes.
    def read_to_close(count, limit)
      while count < 0 || @buffer.bytesize < count
        raise Refused, "too large" if @buffer.bytesize > limit
        break unless more
      end
      count < 0 ? @buffer : @buffer.byteslice(0, count).to_s
    end

    def close
      io.close
    rescue IOError, SystemCallError, OpenSSL::SSL::SSLError
      nil
    end

    private

    def io = @tls || @socket

    def more!
      raise Refused, "cut short" unless more
    end

    def take(count)
      taken = @buffer.byteslice(0, count).to_s
      @buffer = @buffer.byteslice(count, @buffer.bytesize - count).to_s
      taken
    end

    def handshake(tls)
      loop do
        state = tls.connect_nonblock(exception: false)
        break unless state == :wait_readable || state == :wait_writable

        wait(state == :wait_writable)
      end
    end

    # Reads what has arrived into the buffer. False when the server has closed. A server
    # that never stops sending is held to the deadline too.
    def more
      @deadline.left
      loop do
        data = io.read_nonblock(16_384, exception: false)
        return false if data.nil?

        if data.is_a?(String)
          @buffer << data
          return true
        end
        wait(data == :wait_writable)
      end
    end

    def wait(writing)
      left = @deadline.left
      ready = writing ? IO.select(nil, [@socket], nil, left) : IO.select([@socket], nil, nil, left)
      raise Refused, "out of time" if ready.nil?
    end
  end
end
