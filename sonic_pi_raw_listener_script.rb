# --- SONIC PI RAW TOUCHPAD LISTENER (state-sync slots) ---
# Pairs with raw_to_sonic_pi.rb. One message shape per slot:
#   /pad/slot/N  gate(0|1), x, y, size     (x/y in 0.0–1.0, origin bottom-left)
#
# Full freedom over the mapping. This example is kaossilator-style:
# X quantized to a pentatonic scale, Y opens the filter, size = amp.
# Slot loops are idempotent — dropped messages are repaired by the next
# frame, so rapid multitouch can't leak notes.
use_real_time
set_sched_ahead_time! 0.05

NOTES = (scale :e2, :minor_pentatonic, num_octaves: 4).to_a
# Swap in any of these for a different feel:
# NOTES = (scale :e2, :major_pentatonic, num_octaves: 4).to_a  # brighter, still no wrong notes
# NOTES = (scale :a2, :minor, num_octaves: 3).to_a             # full natural minor
# NOTES = (scale :c3, :major, num_octaves: 3).to_a             # plain major
# NOTES = (scale :d3, :dorian, num_octaves: 3).to_a            # jazzy minor
# NOTES = (scale :e2, :blues_minor, num_octaves: 3).to_a       # blues licks
# NOTES = (scale :c3, :hirajoshi, num_octaves: 3).to_a         # japanese pentatonic
# NOTES = (scale :c2, :harmonic_minor, num_octaves: 3).to_a    # dramatic
# NOTES = (chord :c3, :major7, num_octaves: 4).to_a            # arpeggio pad
# NOTES = (scale :c2, :chromatic, num_octaves: 2).to_a         # every semitone, theremin-ish

define :params_for do |x, y, size|
  {
    note: NOTES[(x * (NOTES.length - 1)).round],
    cutoff: 50 + y * 75,
    amp: [0.2 + size, 1.5].min
  }
end

10.times do |i|
  live_loop "pad_slot_#{i}".to_sym do
    use_real_time
    gate, x, y, size = sync "/osc*/pad/slot/#{i}"
    s = get("slot_#{i}")

    if gate == 1
      if s
        control s, **params_for(x, y, size)
      else
        s = synth :tb303, params_for(x, y, size).merge(
          sustain: 9999, release: 0.1,
          note_slide: 0.05, amp_slide: 0.05, cutoff_slide: 0.05
        )
        set "slot_#{i}", s
      end
    elsif s
      control s, amp: 0, amp_slide: 0.05
      in_thread do
        sleep 0.06
        kill s
      end
      set "slot_#{i}", nil
    end
  end
end
