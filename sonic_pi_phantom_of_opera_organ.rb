# --- SONIC PI TRACKPAD SYNTH (Adjustable Timbre Organ) ---
use_real_time
set_sched_ahead_time! 0.05

# === THE TIMBRE KNOB ===
# 0.0 = Soft, breathy, distant (Wooden Flute pipes)
# 0.5 = Balanced, standard church organ
# 1.0 = Piercing, aggressive, bright (Metal Reed pipes - Phantom style!)
sharpness = 1
# Massive stone cathedral reverb
with_fx :reverb, room: 0.95, mix: 0.6, damp: 0.3 do
  
  10.times do |i|
    live_loop "pad_slot_#{i}".to_sym do
      use_real_time
      gate, note, amp, size = sync "/osc*/pad/slot/#{i}"
      
      last_key = get("slot_#{i}_key")
      active_synths = get("slot_#{i}_synths")
      
      if gate == 1
        current_key = note.round
        
        if last_key != current_key || active_synths.nil?
          
          # Dampen previous key
          if active_synths
            active_synths.each { |s| control s, amp: 0, amp_slide: 0.1 }
            in_thread do
              sleep 0.15
              active_synths.each { |s| kill s }
            end
          end
          
          # 1. The Chiff (Mechanical air valve opening)
          synth :bnoise, amp: amp * 0.6, attack: 0.01, release: 0.1, cutoff: 80
          
          # 2. The Foundation (Stacked octaves, providing the "body")
          s1 = synth :organ_tonewheel,
            note: current_key,
            amp: amp * 1.0,
            sustain: 9999, release: 0.2,
            bass: 1, quint: 0.8, fundamental: 1, oct: 1, nazard: 0.7, block: 0.8, tierce: 0, larigot: 0.6, glass: 0.5
          
          # 3. The Sub-Bass (Pure 32-foot acoustic rumble)
          s2 = synth :tri,
            note: current_key - 12,
            amp: amp * 0.8,
            sustain: 9999, release: 0.2
          
          # 4. THE METAL REED PIPE (The Sharpness!)
          # A perfectly tuned saw wave. The 'sharpness' variable controls
          # how loud this pipe is, and how wide its acoustic filter opens.
          s3 = synth :saw,
            note: current_key,
            amp: amp * (sharpness * 0.9),
            sustain: 9999, release: 0.2,
            cutoff: 70 + (sharpness * 60) # Opens up to 130 for maximum bite
          
          s4 = synth :saw,
            note: current_key + 12,
            amp: amp * (sharpness * 0.9),
            sustain: 9999, release: 0.2,
            cutoff: 70 + (sharpness * 60) # Opens up to 130 for maximum bite
          
          s5 = synth :saw,
            note: current_key + 24,
            amp: amp * (sharpness * 0.9),
            sustain: 9999, release: 0.2,
            cutoff: 70 + (sharpness * 60) # Opens up to 130 for maximum bite
          
          
          # Save the synths in an array
          set "slot_#{i}_synths", [s1, s2, s3, s4, s5]
          set "slot_#{i}_key", current_key
          
        else
          # Update volume proportionally if finger moves
          if active_synths
            control active_synths[0], amp: amp * 1.0, amp_slide: 0.05
            control active_synths[1], amp: amp * 0.8, amp_slide: 0.05
            control active_synths[2], amp: amp * (sharpness * 0.9), amp_slide: 0.05
          end
        end
        
      elsif active_synths
        # Finger lifted - close the air valve
        active_synths.each { |s| control s, amp: 0, amp_slide: 0.1 }
        in_thread do
          sleep 0.15
          active_synths.each { |s| kill s }
        end
        set "slot_#{i}_synths", nil
        set "slot_#{i}_key", nil
      end
    end
  end
end
