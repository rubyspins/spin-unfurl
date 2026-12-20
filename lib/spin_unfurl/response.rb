# frozen_string_literal: true

module SpinUnfurl
  # The status, headers and, for a page, the body of an HTTP response.
  class Response
    MAX_BYTES = 5 * 1024 * 1024
    MAX_HEAD = 32 * 1024
    MAX_CHUNK_HEADER = 1024

    # Reads the status line and headers from wire.
    def self.read(wire)
      lines = wire.read_until("\r\n\r\n", MAX_HEAD).split("\r\n")
      headers = {}
      lines.drop(1).each do |line|
        name, value = line.split(":", 2)
        headers[name.to_s.strip.downcase] = value.to_s.strip unless value.nil?
      end
      Response.new(lines.first.to_s.split[1].to_s.to_i, headers)
    end

    attr_reader :status, :headers, :body

    def initialize(status, headers)
      @status = status
      @headers = headers
      @body = ""
    end

    # The media type without its parameters, as Net::HTTP's content_type gives it.
    def type = @headers.fetch("content-type", "").split(";").first.to_s.strip.downcase
    def location = @headers.fetch("location", "")
    def redirect? = @status >= 300 && @status < 400 && !location.empty?
    def page? = @status == 200 && type == "text/html"

    # Reads the body, chunked or not. Raises Refused past MAX_BYTES.
    def read_body(wire)
      chunked = @headers.fetch("transfer-encoding", "").downcase.include?("chunked")
      @body = chunked ? read_chunks(wire) : read_plain(wire)
    end

    private

    def read_plain(wire)
      length = @headers.fetch("content-length", "")
      count = length.match?(/\A\d+\z/) ? length.to_i : -1
      raise Refused, "too large" if count > MAX_BYTES

      wire.read_to_close(count, MAX_BYTES)
    end

    def read_chunks(wire)
      body = "".b
      loop do
        size = chunk_size(wire)
        return body if size == 0
        raise Refused, "too large" if body.bytesize + size > MAX_BYTES

        body << wire.read(size + 2).byteslice(0, size).to_s
      end
    end

    def chunk_size(wire)
      size = wire.read_until("\r\n", MAX_CHUNK_HEADER).split(";").first.to_s.strip
      raise Refused, "bad chunk size" unless size.match?(/\A[0-9a-fA-F]+\z/)

      size.to_i(16)
    end
  end
end
