#!/usr/bin/env ruby
#
# Forwards raw finger state to Sonic Pi and lets it make all the musical
# decisions, using the lossy-proof state-sync protocol (see theremin.rb).
# One message shape per slot:
#   /pad/slot/N  gate(0|1), x, y, size      (x/y normalized, origin bottom-left)
# Pair with sonic_pi_raw_listener_script.rb running in Sonic Pi.

require_relative "touchpad"

osc = Touchpad::OSC.new

at_exit do
  3.times do
    Touchpad::Slots::SLOT_COUNT.times do |slot|
      osc.send_message("/pad/slot/#{slot}", 0, 0.0, 0.0, 0.0)
    end
    sleep 0.05
  end
end

puts "Streaming touchpad state to Sonic Pi... (Ctrl+C to stop)"

Touchpad.each_slot_state do |states|
  states.each do |slot, finger|
    if finger
      osc.send_message("/pad/slot/#{slot}", 1, finger.x, finger.y, finger.size)
    else
      osc.send_message("/pad/slot/#{slot}", 0, 0.0, 0.0, 0.0)
    end
  end
end
