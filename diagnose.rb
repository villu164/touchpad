#!/usr/bin/env ruby
#
# Flight recorder + anomaly detector for the "rapid taps lose note-offs" bug.
# Run this (no sound needed), recreate the glitch, Ctrl+C for the summary.
#
# It records every frame to a session log (for later replay) and watches for
# the patterns that are known to break downstream consumers:
#
#   MULTI_UP    two+ fingers released in the same frame — Sonic Pi's
#               live_loop/sync drops messages that arrive while the loop
#               body is busy, so one of the note_offs can be lost
#   MULTI_DOWN  two+ fingers landing in the same frame — same risk for note_ons
#   ID_REUSE    a finger id reused within 150ms of its release — the delayed
#               cleanup of the old note can clobber the new one
#   FRAME_GAP   stream stalled >100ms while fingers were active
#   QUICK_TAP   touch shorter than 80ms (one-line note, no context dump)
#   NO_BREAK    finger vanished while still state 4, never reported state 5
#               (count only — common and harmless for the tracker's diffing)
#
# If downs == ups and nothing is left active at exit, the Ruby layer saw a
# clean story and the loss is downstream (OSC / Sonic Pi).

require_relative "touchpad"

QUICK_TAP_S = 0.080
ID_REUSE_S  = 0.150
FRAME_GAP_S = 0.100
CONTEXT     = 12

log_path = File.join(Touchpad::ROOT,
                     "session_#{Time.now.strftime('%Y%m%d_%H%M%S')}.log")
log = File.open(log_path, "w")
log.sync = true

ring       = [] # last frames: [t, fingers]
active     = {} # id => time of :down
last_state = {} # id => last seen state
last_up    = {} # id => time of :up
counts     = Hash.new(0)
prev_t     = nil
start      = nil

def fmt(finger)
  format("%d[st%d %.3f,%.3f sz%.2f]",
         finger.id, finger.state, finger.x, finger.y, finger.size)
end

report = lambda do |t, kind, message, dump_context|
  counts[kind] += 1
  puts format("\n[%8.3fs] %-10s %s", t, kind.to_s.upcase, message)
  if dump_context
    ring.last(CONTEXT).each do |frame_t, frame|
      line = frame.empty? ? "(empty frame)" : frame.map { |f| fmt(f) }.join("  ")
      puts format("    %8.3f  %s", frame_t, line)
    end
  end
end

puts "Recording to #{File.basename(log_path)} — recreate the glitch, Ctrl+C when done."

begin
  Touchpad.each_frame do |fingers|
    now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    start ||= now
    t = now - start

    # Replayable session log: "<t> <swift-format line>" (bare t = empty frame)
    serialized = fingers.map { |f|
      format("%d:%.4f;%.4f;%.2f;%d", f.id, f.x, f.y, f.size, f.state)
    }.join("|")
    log.puts format("%.4f %s", t, serialized).rstrip

    ring << [t, fingers]
    ring.shift if ring.size > 200
    counts[:frames] += 1

    if prev_t && t - prev_t > FRAME_GAP_S && (active.any? || fingers.any?)
      report.call(t, :frame_gap,
                  format("%.0fms without frames", (t - prev_t) * 1000), true)
    end
    prev_t = t

    touching = {}
    fingers.each { |f| touching[f.id] = f if f.touching? }
    downs = touching.keys - active.keys
    ups   = active.keys - touching.keys

    if downs.size >= 2
      report.call(t, :multi_down, "ids #{downs.join(',')} landed in the same frame", true)
    end
    if ups.size >= 2
      report.call(t, :multi_up, "ids #{ups.join(',')} released in the same frame", true)
    end

    downs.each do |id|
      if last_up[id] && t - last_up[id] < ID_REUSE_S
        report.call(t, :id_reuse,
                    format("id %d reused %.0fms after its release",
                           id, (t - last_up[id]) * 1000), true)
      end
      active[id] = t
      counts[:downs] += 1
    end

    ups.each do |id|
      duration = t - active.delete(id)
      counts[:ups] += 1
      if duration < QUICK_TAP_S
        report.call(t, :quick_tap,
                    format("id %d down for only %.0fms", id, duration * 1000), false)
      end
      counts[:no_break] += 1 if last_state[id] == 4
      last_up[id] = t
    end

    fingers.each { |f| last_state[f.id] = f.state }
  end
rescue Interrupt
end

log.close

puts "\n--- SUMMARY " + "-" * 50
puts format("frames: %d   downs: %d   ups: %d", counts[:frames], counts[:downs], counts[:ups])
[:multi_up, :multi_down, :id_reuse, :quick_tap, :frame_gap, :no_break].each do |kind|
  puts format("%-10s %d", kind, counts[kind])
end
if active.any?
  puts "STILL ACTIVE AT EXIT (downs without ups!): ids #{active.keys.join(', ')}"
else
  puts "every down got an up — Ruby layer is clean, suspect OSC/Sonic Pi"
end
puts "session log: #{log_path}"
