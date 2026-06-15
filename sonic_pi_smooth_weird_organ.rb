# --- SONIC PI TRACKPAD SYNTH (Cathedral Pipe Organ) ---
use_real_time
set_sched_ahead_time! 0.05

# 1. Wrap the whole instrument in a massive, long-decay stone reverb
with_fx :reverb, room: 0.99, mix: 0.85, damp: 0.5 do
  
  10.times do |i|
    live_loop "pad_slot_#{i}".to_sym do
      use_real_time
      gate, note, amp, size = sync "/osc*/pad/slot/#{i}"
      
      last_key = get("slot_#{i}_key")
      active_synth = get("slot_#{i}_synth")
      
      if gate == 1
        current_key = note.round 
        
        if last_key != current_key || active_synth.nil?
          
          # Dampen previous key
          if active_synth
            control active_synth, amp: 0, amp_slide: 0.1
            in_thread do
              sleep 0.15
              kill active_synth
            end
          end
          
          # 2. The "Tutti" (All Stops Out) Pipe Organ
          s = synth :organ_tonewheel, 
                    note: current_key, 
                    amp: amp * 1.2,
                    sustain: 9999, 
                    release: 0.4,
                    # --- THE PIPE ORGAN DRAWBARS ---
                    bass: 1,          # Sub octave (-12)
                    quint: 0.8,       # Fifth (+7)
                    fundamental: 1,   # Main note (0)
                    oct: 1,           # Octave (+12)
                    nazard: 0.7,      # Octave + Fifth (+19)
                    block: 0.8,       # Two Octaves (+24)
                    tierce: 0,        # MUTED: Major 3rd (Would clash with minor chords!)
                    larigot: 0.5,     # Two Octaves + Fifth (+31)
                    glass: 0.4        # Three Octaves (+36)
                    
          set "slot_#{i}_synth", s
          set "slot_#{i}_key", current_key
          
        else
          # Update volume if finger moves
          control active_synth, amp: amp * 1.2, amp_slide: 0.05 if active_synth
        end
        
      elsif active_synth
        # Finger lifted
        control active_synth, amp: 0, amp_slide: 0.1
        in_thread do
          sleep 0.15
          kill active_synth
        end
        set "slot_#{i}_synth", nil
        set "slot_#{i}_key", nil
      end
    end
  end
end
