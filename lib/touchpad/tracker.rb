module Touchpad
  # Turns raw frames into finger lifecycle events.
  #
  # The framework already assigns a persistent id to each finger for the
  # life of a touch, so tracking here is just diffing the current frame
  # against the previous one. Hovering fingers (finger near but not on
  # the pad) are filtered out — they were the source of lingering notes.
  #
  #   Tracker.new(Stream.new).each_event do |event|
  #     event.type    # :down, :move or :up
  #     event.finger  # the Finger this event is about
  #     event.fingers # all fingers currently down (after this event)
  #   end
  #
  # The source only needs to respond to each_frame, so a recorded session
  # can be replayed through the tracker without touching the pad.
  class Tracker
    Event = Struct.new(:type, :finger, :fingers)

    def initialize(source)
      @source = source
    end

    def each_event
      active = {}

      @source.each_frame do |frame|
        touching = {}
        frame.each { |f| touching[f.id] = f if f.touching? }

        # Fingers that vanished or stopped touching
        (active.keys - touching.keys).each do |id|
          gone = active.delete(id)
          yield Event.new(:up, gone, active.values)
        end

        touching.each do |id, finger|
          type = active.key?(id) ? :move : :down
          active[id] = finger
          yield Event.new(type, finger, active.values)
        end
      end

      # Stream ended (binary died / pad gone) — release whatever was down
      # so consumers never leave notes hanging.
      active.each_value do |finger|
        yield Event.new(:up, finger, [])
      end
    end
  end
end
