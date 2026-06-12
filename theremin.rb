#!/usr/bin/env ruby
#
# Theremin: X = pitch (continuous), Y = volume, finger size = filter cutoff.
# Mapping happens here in Ruby; Sonic Pi just plays what it's told.
# Pair with sonic_pi_touchpad_listener_script.rb running in Sonic Pi.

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
  finger.y**1.5  # gentle curve: quiet at the bottom edge, full at the top
end

osc = Touchpad::OSC.new
active = {}

# Never leave notes hanging, even on Ctrl+C
at_exit do
  active.each_key { |id| osc.send_message("/trigger/note_off", id) }
end

puts "Theremin running — touch the pad. (Ctrl+C to stop)"

Touchpad.each_event do |event|
  f = event.finger
  case event.type
  when :down
    active[f.id] = true
    osc.send_message("/trigger/note_on", f.id, note_for(f), amp_for(f), f.size)
  when :move
    osc.send_message("/trigger/note_control", f.id, note_for(f), amp_for(f), f.size)
  when :up
    active.delete(f.id)
    osc.send_message("/trigger/note_off", f.id)
  end
end
