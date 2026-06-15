# --- SONIC PI DRUMPAD LISTENER ---
# Pairs with drumpad.rb (4x2 grid). One address per pad:
#   /drum/pad/N  velocity
# One live_loop per pad, so simultaneous hits on different pads can't be
# dropped by sync's one-message-per-iteration behavior.
use_real_time
set_sched_ahead_time! 0.05

# Pad layout (matches the grid drumpad.rb prints):
#   0: kick         1: snare        2: closed hat   3: open hat
#   4: tom low      5: tom hi       6: clap         7: crash
PADS = [
  :drum_heavy_kick,
  :drum_snare_hard,
  :drum_cymbal_closed,
  :drum_cymbal_open,
  :drum_tom_lo_hard,
  :drum_tom_hi_hard,
  :perc_snap,
  :drum_splash_hard
]
# Other kits to try:
# PADS = [:bd_haus, :sn_dolf, :drum_cymbal_closed, :drum_cymbal_open, :bd_tek, :sn_dub, :elec_flip, :elec_cymbal] # electronic
# PADS = [:bd_808, :sn_zome, :elec_tick, :elec_blip2, :bd_zome, :sn_dub, :elec_pop, :elec_bell] # 808-ish
# PADS = [:tabla_ghe1, :tabla_na_o, :tabla_tun1, :tabla_ke2, :tabla_dhec, :tabla_te1, :tabla_re, :tabla_tas1] # tabla

PADS.each_with_index do |smp, i|
  live_loop "drum_pad_#{i}".to_sym do
    use_real_time
    data = sync "/osc*/drum/pad/#{i}"
    vel = data.is_a?(Array) ? data[0] : data
    sample smp, amp: vel
  end
end
