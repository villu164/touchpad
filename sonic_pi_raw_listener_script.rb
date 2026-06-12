# --- SONIC PI RAW TOUCHPAD LISTENER ---
# Pairs with raw_to_sonic_pi.rb. Receives raw normalized finger data
# (id, x, y, size — x/y in 0.0–1.0, origin bottom-left) and has full
# freedom over the mapping. This example is kaossilator-style:
# X is quantized to a pentatonic scale, Y opens the filter, size = amp.
use_real_time
set_sched_ahead_time! 0.05

NOTES = (scale :e2, :minor_pentatonic, num_octaves: 4).to_a

define :note_for do |x|
  NOTES[(x * (NOTES.length - 1)).round]
end

define :params_for do |x, y, size|
  {
    note: note_for(x),
    cutoff: 50 + y * 75,
    amp: [0.2 + size, 1.5].min
  }
end

live_loop :pad_down do
  use_real_time
  id, x, y, size = sync "/osc*/touchpad/down"

  s = synth :tb303, params_for(x, y, size).merge(
    sustain: 9999, release: 0.1,
    note_slide: 0.05, amp_slide: 0.05, cutoff_slide: 0.05
  )

  set "pad_finger_#{id}", s
end

live_loop :pad_move do
  use_real_time
  id, x, y, size = sync "/osc*/touchpad/move"

  s = get("pad_finger_#{id}")
  control s, **params_for(x, y, size) if s
end

live_loop :pad_up do
  use_real_time
  data = sync "/osc*/touchpad/up"
  id = data.is_a?(Array) ? data[0] : data

  s = get("pad_finger_#{id}")
  if s
    control s, amp: 0, amp_slide: 0.1
    in_thread do
      sleep 0.1
      kill s
    end
    set "pad_finger_#{id}", nil
  end
end
