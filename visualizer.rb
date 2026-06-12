#!/usr/bin/env ruby
#
# Terminal visualizer for debugging. Shows each finger as a colored blob
# sized by contact size, labeled with its id. Touching fingers are solid,
# hovering fingers are drawn hollow — those are the note-linger culprits.
# Consumes raw frames so hover states stay visible.

require_relative "touchpad"

W = 76
H = 22
FPS = 30

# 20 distinct ANSI-256 colors, looped by finger id
PALETTE = [196, 202, 208, 214, 220, 190, 118, 46, 49, 51,
           39, 27, 21, 93, 129, 165, 201, 198, 124, 244].freeze

def color(id)
  PALETTE[id % PALETTE.size]
end

print "\e[?25l\e[2J" # hide cursor, clear screen
at_exit { print "\e[?25h\e[0m\n" }

last_draw = 0.0

Touchpad.each_frame do |fingers|
  now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  # Throttle redraws, but always draw empty frames so releases clear instantly
  next if fingers.any? && now - last_draw < 1.0 / FPS
  last_draw = now

  grid = Array.new(H) { Array.new(W, " ") }

  fingers.each do |f|
    cx = (f.x * (W - 1)).round
    cy = ((1.0 - f.y) * (H - 1)).round
    r = 1.0 + f.size * 2.5
    glyph = f.touching? ? "█" : "░"

    (-r.ceil..r.ceil).each do |dy|
      ((-r * 2).ceil..(r * 2).ceil).each do |dx|
        # Terminal cells are ~2x taller than wide, so stretch x
        next if (dx / (r * 2))**2 + (dy / r)**2 > 1.0
        x = cx + dx
        y = cy + dy
        next if x.negative? || x >= W || y.negative? || y >= H
        grid[y][x] = "\e[38;5;#{color(f.id)}m#{glyph}\e[0m"
      end
    end

    # Finger id on top of the blob
    f.id.to_s.each_char.with_index do |ch, i|
      x = cx + i
      grid[cy][x] = "\e[1;97m#{ch}\e[0m" if x >= 0 && x < W && cy >= 0 && cy < H
    end
  end

  out = +"\e[H"
  out << "┌" << "─" * W << "┐\e[K\n"
  grid.each { |row| out << "│" << row.join << "│\e[K\n" }
  out << "└" << "─" * W << "┘\e[K\n"

  fingers.sort_by(&:id).each do |f|
    out << format("\e[38;5;%dm●\e[0m %2d  x=%.3f y=%.3f size=%.2f state=%d %s\e[K\n",
                  color(f.id), f.id, f.x, f.y, f.size, f.state,
                  f.touching? ? "touch" : "hover")
  end
  out << "\e[J" # clear leftover info lines from previous frame

  print out
  $stdout.flush
end
