# --- SONIC PI TRACKPAD SYNTH (state-sync slot listener) ---
# Pairs with theremin.rb. One message shape per slot:
#   /pad/slot/N  gate(0|1), note, amp, size
#
# Each slot loop is idempotent: it converges to the latest received state,
# so a dropped message (sync is lossy under bursts) is repaired by the
# next frame instead of leaking a note. Releases are re-sent for 0.3s by
# the Ruby side, so a missed "off" cannot stick.
use_real_time
set_sched_ahead_time! 0.05

define :cutoff_for do |size|
  [60 + size * 50, 130].min
end

10.times do |i|
  live_loop "pad_slot_#{i}".to_sym do
    use_real_time
    gate, note, amp, size = sync "/osc*/pad/slot/#{i}"
    s = get("slot_#{i}")

    if gate == 1
      if s
        control s, note: note, amp: amp, cutoff: cutoff_for(size)
      else
        s = synth :prophet, note: note, amp: amp, sustain: 9999, release: 0.1,
                  note_slide: 0.05, amp_slide: 0.05, cutoff_slide: 0.05,
                  cutoff: cutoff_for(size)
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
