# --- SONIC PI TRACKPAD SYNTH (theremin listener) ---
# Pairs with theremin.rb, which sends:
#   /trigger/note_on      id, note, amp, size
#   /trigger/note_control id, note, amp, size
#   /trigger/note_off     id
use_real_time
set_sched_ahead_time! 0.05 # Extremely low latency

define :cutoff_for do |size|
  [60 + size * 50, 130].min
end

live_loop :trackpad_on do
  use_real_time
  id, note, amp, size = sync "/osc*/trigger/note_on"

  # Spawn a continuous synth per finger
  s = synth :prophet, note: note, amp: amp, sustain: 9999, release: 0.1,
            note_slide: 0.05, amp_slide: 0.05, cutoff_slide: 0.05,
            cutoff: cutoff_for(size)

  set "finger_#{id}", s
end

live_loop :trackpad_control do
  use_real_time
  id, note, amp, size = sync "/osc*/trigger/note_control"

  s = get("finger_#{id}")

  # Update the running synth node dynamically
  if s
    control s, note: note, amp: amp, cutoff: cutoff_for(size)
  end
end

live_loop :trackpad_off do
  use_real_time
  data = sync "/osc*/trigger/note_off"
  id = data.is_a?(Array) ? data[0] : data

  s = get("finger_#{id}")

  # Fade out and kill the synth when the finger is lifted
  if s
    control s, amp: 0, amp_slide: 0.1
    in_thread do
      sleep 0.1
      kill s
    end

    set "finger_#{id}", nil
  end
end
