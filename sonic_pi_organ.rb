# --- SONIC PI TRACKPAD SYNTH (True Acoustic Church Organ) ---
use_real_time
set_sched_ahead_time! 0.05

# Massive stone cathedral reverb (high room size, but clean)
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
          
          # 1. The "Chiff" (The acoustic sound of wind hitting the pipe lip)
          # This is the #1 secret to making it sound like a physical instrument.
          synth :bnoise, amp: amp * 0.6, attack: 0.01, release: 0.1, cutoff: 80
          
          # 2. The Mixture Stops (Stacked octaves and fifths)
          s1 = synth :organ_tonewheel, 
                    note: current_key, 
                    amp: amp * 1.2,
                    sustain: 9999, release: 0.2,
                    bass: 1, quint: 0.8, fundamental: 1, oct: 1, nazard: 0.7, block: 0.8, tierce: 0, larigot: 0.6, glass: 0.5
                    
          # 3. The 32-Foot Sub-Bass Pipe (Pure acoustic rumble, no synth buzz)
          s2 = synth :tri,
                    note: current_key - 12,
                    amp: amp * 0.8,
                    sustain: 9999, release: 0.2
                    
          # 4. The Wooden Flute Pipe (Breathy, acoustic resonance)
          s3 = synth :hollow,
                    note: current_key,
                    amp: amp * 1.5,
                    sustain: 9999, release: 0.2
                    
          # Save the synths in an array so we can control them together
          set "slot_#{i}_synths", [s1, s2, s3]
          set "slot_#{i}_key", current_key
          
        else
          # Update volume proportionally if finger moves (preserving the mix)
          if active_synths
            control active_synths[0], amp: amp * 1.2, amp_slide: 0.05
            control active_synths[1], amp: amp * 0.8, amp_slide: 0.05
            control active_synths[2], amp: amp * 1.5, amp_slide: 0.05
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
