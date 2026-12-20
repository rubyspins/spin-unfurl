# frozen_string_literal: true

module SpinUnfurl
  # A page that broke a limit: too slow, too large, or not HTTP.
  class Refused < StandardError; end

  # One time limit for every wait of a preview.
  class Deadline
    def initialize(seconds)
      @at = clock + seconds
    end

    # The seconds left. Raises Refused when there are none.
    def left
      left = @at - clock
      raise Refused, "out of time" if left <= 0

      left
    end

    private

    def clock = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
