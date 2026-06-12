#!/usr/bin/env ruby
#
# Forwards raw finger events to Sonic Pi and lets it make all the musical
# decisions. Sends:
#   /touchpad/down id, x, y, size
#   /touchpad/move id, x, y, size
#   /touchpad/up   id
# Pair with sonic_pi_raw_listener_script.rb running in Sonic Pi.

require_relative "touchpad"

osc = Touchpad::OSC.new
active = {}

at_exit do
  active.each_key { |id| osc.send_message("/touchpad/up", id) }
end

puts "Forwarding touchpad events to Sonic Pi... (Ctrl+C to stop)"

Touchpad.each_event do |event|
  f = event.finger
  case event.type
  when :down
    active[f.id] = true
    osc.send_message("/touchpad/down", f.id, f.x, f.y, f.size)
  when :move
    osc.send_message("/touchpad/move", f.id, f.x, f.y, f.size)
  when :up
    active.delete(f.id)
    osc.send_message("/touchpad/up", f.id)
  end
end
