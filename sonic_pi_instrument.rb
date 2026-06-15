# --- SONIC PI TRACKPAD SYNTH (Piano/Guitar with Sustain & Tracking) ---
use_real_time
set_sched_ahead_time! 0.05

define :cutoff_for do |size|
  [60 + size * 50, 130].min
end

10.times do |i|
  live_loop "pad_slot_#{i}".to_sym do
    use_real_time
    gate, note, amp, size = sync "/osc*/pad/slot/#{i}"
    
    last_key = get("slot_#{i}_key")
    active_synth = get("slot_#{i}_synth")
    
    if gate == 1
      # Round to nearest semitone so we get distinct piano keys
      # (Remove .round if you want the microtonal out-of-tune pianos!)
      current_key = note.round
      
      if last_key != current_key || active_synth.nil?
        # --- FINGER MOVED TO A NEW KEY OR JUST PRESSED ---
        
        # 1. Dampen the previous note (like releasing a piano key)
        if active_synth
          control active_synth, amp: 0, amp_slide: 0.1
          in_thread do
            sleep 0.15
            kill active_synth
          end
        end
        
        # 2. Strike the new note
        # sustain: 9999 keeps it ringing as long as you hold your finger down
        # Try changing :piano to :pluck for a Guitar!
        s = synth :pluck,
          note: current_key,
          amp: amp * 1.5,     # Pianos usually need a slight volume boost
          sustain: 9999,
          release: 0.1
        
        # 3. Save the new state
        set "slot_#{i}_synth", s
        set "slot_#{i}_key", current_key
        
      else
        # --- FINGER IS HOLDING THE SAME KEY ---
        # Update volume dynamically if you press harder/move inside the same key
        control active_synth, amp: amp * 1.5, amp_slide: 0.05 if active_synth
      end
      
    elsif active_synth
      # --- FINGER LIFTED ---
      # Dampen the note immediately
      control active_synth, amp: 0, amp_slide: 0.1
      in_thread do
        sleep 0.15
        kill active_synth
      end
      
      # Clear the state
      set "slot_#{i}_synth", nil
      set "slot_#{i}_key", nil
    end
  end
end
