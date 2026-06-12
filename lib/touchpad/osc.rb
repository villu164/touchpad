require "socket"

module Touchpad
  # Minimal OSC-over-UDP sender — just enough for Sonic Pi, no gems.
  # Supports Integer (i), Float (f) and String (s) arguments.
  class OSC
    def initialize(host: "127.0.0.1", port: 4560)
      @host = host
      @port = port
      @socket = UDPSocket.new
    end

    def send_message(address, *args)
      @socket.send(encode(address, args), 0, @host, @port)
    end

    private

    def encode(address, args)
      tags = ","
      data = "".b
      args.each do |arg|
        case arg
        when Integer then tags << "i"; data << [arg].pack("l>")
        when Float   then tags << "f"; data << [arg].pack("g")
        when String  then tags << "s"; data << pad(arg)
        else raise ArgumentError, "unsupported OSC type: #{arg.class}"
        end
      end
      pad(address) + pad(tags) + data
    end

    # OSC strings are null-terminated and padded to a multiple of 4 bytes.
    def pad(string)
      string.b + "\0" * (4 - string.bytesize % 4)
    end
  end
end
