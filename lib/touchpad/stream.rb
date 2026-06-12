module Touchpad
  ROOT = File.expand_path("../..", __dir__)

  # One touch point as reported by the Swift streamer.
  # x/y are normalized 0.0–1.0, origin bottom-left.
  # size is the contact size (~0.0–2.0), a per-finger pressure proxy.
  # state: 1/2 hover, 3 touch start, 4 touching, 5 touch break, 6/7 leaving
  Finger = Struct.new(:id, :x, :y, :size, :state) do
    def touching?
      state == 3 || state == 4
    end

    def hovering?
      !touching?
    end
  end

  # Wraps the Swift binary and yields one Array of Fingers per hardware
  # frame (~120 Hz). An empty Array means "all fingers lifted".
  # Lines that don't match the expected format (e.g. the framework's
  # "*** Recognized ... ***" banner) are skipped.
  class Stream
    FINGER_LINE = /\A\d+:/

    def initialize(command: nil)
      @command = command || default_command
    end

    def each_frame
      IO.popen(@command) do |io|
        io.each_line do |line|
          line = line.strip
          if line.empty?
            yield []
          elsif line.match?(FINGER_LINE)
            yield parse(line)
          end
        end
      end
    end

    private

    # Prefer the compiled binary, fall back to running the source.
    def default_command
      binary = File.join(ROOT, "touchpad")
      if File.executable?(binary)
        [binary, "--stream"]
      else
        ["swift", File.join(ROOT, "touchpad.swift"), "--stream"]
      end
    end

    # "2:0.3412;0.7720;0.85;4|3:0.5120;0.7311;0.42;4"
    def parse(line)
      line.split("|").map do |token|
        id, rest = token.split(":", 2)
        x, y, size, state = rest.split(";")
        Finger.new(id.to_i, x.to_f, y.to_f, size.to_f, state.to_i)
      end
    end
  end
end
