#!/usr/bin/env ruby
#
# Drumpad: divides the touchpad into a COLS x ROWS grid of one-shot pads —
# overlay the touchpad with a paper grid and drum on it. Pad numbers read
# left-to-right, top-to-bottom, and the layout is printed at startup so
# you can draw a matching overlay.
#
# Sends one OSC address per pad (so simultaneous hits on different pads
# land in different Sonic Pi loops and nothing gets dropped):
#   /drum/pad/N  velocity
# Pair with sonic_pi_drumpad_listener_script.rb running in Sonic Pi.

require_relative "touchpad"

COLS = 4
ROWS = 2

# Hit a pad again when a held finger slides into it (false = taps only,
# which is what you want when drumming on a paper overlay)
RETRIGGER_ON_SLIDE = false

def pad_for(finger)
  col = [(finger.x * COLS).floor, COLS - 1].min
  row = [((1.0 - finger.y) * ROWS).floor, ROWS - 1].min # row 0 = top, like paper
  row * COLS + col
end

def velocity_for(finger)
  [0.4 + finger.size, 1.5].min
end

osc = Touchpad::OSC.new
current_pad = {} # finger id => pad it's resting on

puts "Drumpad running — #{COLS}x#{ROWS} grid. (Ctrl+C to stop)"
cell = "─" * 7
puts "┌" + ([cell] * COLS).join("┬") + "┐"
ROWS.times do |row|
  puts "│" + COLS.times.map { |col| format("  %2d   ", row * COLS + col) }.join("│") + "│"
  puts "├" + ([cell] * COLS).join("┼") + "┤" unless row == ROWS - 1
end
puts "└" + ([cell] * COLS).join("┴") + "┘"

Touchpad.each_event do |event|
  finger = event.finger
  case event.type
  when :down
    pad = pad_for(finger)
    current_pad[finger.id] = pad
    osc.send_message("/drum/pad/#{pad}", velocity_for(finger))
  when :move
    next unless RETRIGGER_ON_SLIDE
    pad = pad_for(finger)
    if pad != current_pad[finger.id]
      current_pad[finger.id] = pad
      osc.send_message("/drum/pad/#{pad}", velocity_for(finger))
    end
  when :up
    current_pad.delete(finger.id)
  end
end
