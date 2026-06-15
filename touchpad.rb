#!/usr/bin/env ruby
#
# Library entry point. Consumers do:
#
#   require_relative "touchpad"
#
#   Touchpad.each_event do |event|     # tracked :down/:move/:up events
#     ...
#   end
#
#   Touchpad.each_frame do |fingers|   # raw frames, includes hovering fingers
#     ...
#   end

require_relative "lib/touchpad/stream"
require_relative "lib/touchpad/tracker"
require_relative "lib/touchpad/slots"
require_relative "lib/touchpad/osc"

module Touchpad
  def self.each_frame(&block)
    Stream.new.each_frame(&block)
  end

  def self.each_event(&block)
    Tracker.new(Stream.new).each_event(&block)
  end

  def self.each_slot_state(&block)
    Slots.new(Stream.new).each_state(&block)
  end
end

# Run directly for a quick event dump
if __FILE__ == $PROGRAM_NAME
  puts "Listening to touchpad... (Ctrl+C to stop)"
  Touchpad.each_event do |event|
    f = event.finger
    printf("%-5s id=%-3d x=%.4f y=%.4f size=%.2f  (%d down)\n",
           event.type, f.id, f.x, f.y, f.size, event.fingers.size)
  end
end
