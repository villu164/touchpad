#!/usr/bin/env ruby
#
# Theremin, state-sync edition: X = pitch (continuous), Y = volume,
# finger size = filter cutoff.
#
# Instead of note_on/note_off events, every frame streams each slot's full
# desired state, and releases are re-sent for 0.3s. Sonic Pi's sync drops
# messages that arrive while a loop body is busy (sonic-pi issue #1839),
# so any single message may be lost — but the next frame repairs it.
# Pair with sonic_pi_touchpad_listener_script.rb running in Sonic Pi.
#
# Protocol, one message shape per slot:
#   /pad/slot/N  gate(0|1), note, amp, size

require_relative "touchpad"

NOTE_LO = 48.0  # C3
NOTE_HI = 84.0  # C6

# Set to a scale to quantize pitch kaossilator-style, nil for pure theremin.
# e.g. SCALE = [0, 3, 5, 7, 10]  # minor pentatonic intervals
SCALE = nil

def note_for(finger)
  note = NOTE_LO + finger.x * (NOTE_HI - NOTE_LO)
  return note unless SCALE
  octave, degree = note.divmod(12)
  octave * 12.0 + SCALE.min_by { |s| (s - degree).abs }
end

def amp_for(finger)
  finger.y**1.5 # gentle curve: quiet at the bottom edge, full at the top
end

osc = Touchpad::OSC.new

# Safety net: hard-off every slot on exit
at_exit do
  3.times do
    Touchpad::Slots::SLOT_COUNT.times do |slot|
      osc.send_message("/pad/slot/#{slot}", 0, 0.0, 0.0, 0.0)
    end
    sleep 0.05
  end
end

puts "Theremin running — touch the pad. (Ctrl+C to stop)"

Touchpad.each_slot_state do |states|
  states.each do |slot, finger|
    if finger
      osc.send_message("/pad/slot/#{slot}", 1,
                       note_for(finger), amp_for(finger), finger.size)
    else
      osc.send_message("/pad/slot/#{slot}", 0, 0.0, 0.0, 0.0)
    end
  end
end
