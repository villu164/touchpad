#!/usr/bin/env ruby
#
# Theremin, state-sync edition: X = pitch (continuous), Y = volume,
# finger size = filter cutoff.
#
# Instead of note_on/note_off events, every frame streams each slot's full
# desired state, and releases are re-sent for 0.3s. Sonic Pi's sync drops
# messages that arrive while a loop body is busy (sonic-pi issue #1839),
# so any single message may be lost — but the next frame repairs it.
# Pair with sonic_pi_touchpad_listener_script.rb running in Sonic Pi.
#
# Protocol, one message shape per slot:
#   /pad/slot/N  gate(0|1), note, amp, size

require_relative "touchpad"

@note_lo = 60  # C1
@note_hi = 96  # C9

def massive_scale
  @note_lo, @note_hi = [24, 120]
end
# massive_scale

# Set to a scale to quantize pitch kaossilator-style, nil for pure theremin.
# e.g. @scale = [0, 3, 5, 7, 10]  # minor pentatonic intervals
# @scale = [0, 3, 5, 7, 10]

# Start with no scale (pure continuous theremin)
@scale = nil



# ==========================================
# 1. THE ESSENTIALS (Your Originals)
# ==========================================

def set_minor_pentatonic
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 3, 5, 7, 10]
end

def set_major_pentatonic
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 7, 9]
end

def set_minor
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3, 5, 7, 8, 10]
end

def set_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 5, 7, 9, 11]
end

def set_dorian
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3, 5, 7, 9, 10]
end

def set_blues_minor
  @note_lo, @note_hi = [24, 84]   # Lower range for gritty bass
  @scale = [0, 3, 5, 6, 7, 10]
end

def set_hirajoshi
  @note_lo, @note_hi = [48, 96]   # Higher range for koto/pluck sounds
  @scale = [0, 2, 3, 7, 8]
end

def set_harmonic_minor
  @note_lo, @note_hi = [24, 84]   # Dramatic, good for deep bass
  @scale = [0, 2, 3, 5, 7, 8, 11]
end

def set_major7_chord
  @note_lo, @note_hi = [24, 108]  # Massive range for pad sweeps
  @scale = [0, 4, 7, 11]
end

def set_chromatic
  @note_lo, @note_hi = [24, 120]  # Full spectrum theremin
  @scale = nil
end

# ==========================================
# 2. MODES OF THE MAJOR SCALE
# ==========================================

def set_phrygian
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 1, 3, 5, 7, 8, 10]
end

def set_lydian
  @note_lo, @note_hi = [48, 96]   # Dreamy, floating
  @scale = [0, 2, 4, 6, 7, 9, 11]
end

def set_mixolydian
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 5, 7, 9, 10]
end

def set_locrian
  @note_lo, @note_hi = [24, 72]   # Dark, unresolved
  @scale = [0, 1, 3, 5, 6, 8, 10]
end

# ==========================================
# 3. PENTATONICS & HEXATONICS
# ==========================================

def set_blues_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3, 4, 7, 9]
end

def set_egyptian
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 2, 5, 7, 10]
end

def set_insen
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 1, 5, 7, 10]
end

def set_iwato
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 5, 6, 10]
end

def set_kumoi
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 2, 3, 7, 9]
end

def set_pelog
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 1, 3, 7, 8]
end

def set_balinese
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 1, 5, 7, 8]
end

def set_chinese
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 4, 6, 7, 11]
end

def set_indian_pentatonic
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 4, 5, 7, 10]
end

def set_ritusen
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 5, 7, 9]
end

def set_miyako_bushi
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 1, 5, 7, 8]
end

def set_ryukyu
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 4, 5, 7, 11]
end

def set_whole_tone
  @note_lo, @note_hi = [36, 108]  # Dream sequence sweeps
  @scale = [0, 2, 4, 6, 8, 10]
end

def set_augmented_scale
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 3, 4, 7, 8, 11]
end

def set_prometheus
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 2, 4, 6, 9, 10]
end

# ==========================================
# 4. MELODIC MINOR & ITS MODES
# ==========================================

def set_melodic_minor
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3, 5, 7, 9, 11]
end

def set_dorian_b2
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 3, 5, 7, 9, 10]
end

def set_lydian_augmented
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 2, 4, 6, 8, 9, 11]
end

def set_lydian_dominant
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 6, 7, 9, 10]
end

def set_mixolydian_b6
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 5, 7, 8, 10]
end

def set_locrian_natural_2
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 2, 3, 5, 6, 8, 10]
end

def set_altered_scale
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 3, 4, 6, 8, 10]
end

# ==========================================
# 5. HARMONIC MINOR/MAJOR MODES
# ==========================================

def set_locrian_natural_6
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 1, 3, 5, 6, 9, 10]
end

def set_ionian_augmented
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 2, 4, 5, 8, 9, 11]
end

def set_dorian_sharp_4
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3, 6, 7, 9, 10]
end

def set_phrygian_dominant
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 1, 4, 5, 7, 8, 10]
end

def set_lydian_sharp_2
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 3, 4, 6, 7, 9, 11]
end

def set_super_locrian_bb7
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 1, 3, 4, 6, 8, 9]
end

def set_harmonic_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 5, 7, 8, 11]
end

def set_double_harmonic_minor
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 1, 3, 5, 7, 8, 11]
end

# ==========================================
# 6. EXOTIC & WORLD SCALES
# ==========================================

def set_double_harmonic_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 4, 5, 7, 8, 11]
end

def set_hungarian_minor
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 2, 3, 6, 7, 8, 11]
end

def set_hungarian_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 3, 4, 6, 7, 9, 10]
end

def set_neapolitan_minor
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 1, 3, 5, 7, 8, 11]
end

def set_neapolitan_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 3, 5, 7, 9, 11]
end

def set_enigmatic
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 1, 4, 6, 8, 10, 11]
end

def set_persian
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 4, 5, 6, 8, 11]
end

def set_oriental
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 4, 5, 6, 9, 10]
end

def set_purvi_raga
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 4, 6, 7, 8, 11]
end

def set_todi_raga
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 3, 6, 7, 8, 11]
end

def set_marva_raga
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 4, 6, 7, 9, 11]
end

def set_ahir_bhairav
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 4, 5, 7, 9, 10]
end

# ==========================================
# 7. OCTATONIC & BEBOP SCALES
# ==========================================

def set_half_whole_diminished
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 1, 3, 4, 6, 7, 9, 10]
end

def set_whole_half_diminished
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 2, 3, 5, 6, 8, 9, 11]
end

def set_bebop_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 5, 7, 8, 9, 11]
end

def set_bebop_minor
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3, 5, 7, 8, 9, 10]
end

def set_bebop_dominant
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 5, 7, 9, 10, 11]
end

def set_bebop_dorian
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3, 4, 5, 7, 9, 10]
end

def set_eight_tone_spanish
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1, 3, 4, 5, 6, 8, 10]
end

def set_mixo_blues
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3, 4, 5, 7, 9, 10]
end

# ==========================================
# 8. TRIAD ARPEGGIOS (Instant Chords)
# ==========================================

def set_major_triad
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 4, 7]
end

def set_minor_triad
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 3, 7]
end

def set_diminished_triad
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 3, 6]
end

def set_augmented_triad
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 4, 8]
end

def set_sus2_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 2, 7]
end

def set_sus4_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 5, 7]
end

# ==========================================
# 9. 7TH CHORD ARPEGGIOS
# ==========================================

def set_minor7_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 3, 7, 10]
end

def set_dominant7_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 4, 7, 10]
end

def set_half_diminished7_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 3, 6, 10]
end

def set_diminished7_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 3, 6, 9]
end

def set_minor_major7_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 3, 7, 11]
end

def set_augmented_major7_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 4, 8, 11]
end

def set_dominant7_sus4_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 5, 7, 10]
end

# ==========================================
# 10. EXTENDED CHORD ARPEGGIOS
# ==========================================

def set_major9_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 2, 4, 7, 11]
end

def set_minor9_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 2, 3, 7, 10]
end

def set_dominant9_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 2, 4, 7, 10]
end

def set_major6_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 4, 7, 9]
end

def set_minor6_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 3, 7, 9]
end

def set_dominant7_sharp9_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 3, 4, 7, 10]
end

def set_dominant7_flat9_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 1, 4, 7, 10]
end

def set_dominant11_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 2, 4, 5, 7, 10]
end

def set_minor11_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 2, 3, 5, 7, 10]
end

def set_major6_9_chord
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 2, 4, 7, 9]
end

def set_quartal_arpeggio
  @note_lo, @note_hi = [24, 108]
  @scale = [0, 5, 10]
end

# ==========================================
# 11. SPECIAL / MINIMALIST
# ==========================================

def set_power_chord
  @note_lo, @note_hi = [24, 96]
  @scale = [0, 7]
end

def set_octaves_only
  @note_lo, @note_hi = [24, 108]
  @scale = [0]
end

def set_tritone_intervals
  @note_lo, @note_hi = [24, 96]
  @scale = [0, 6]
end

def set_fourth_intervals
  @note_lo, @note_hi = [24, 96]
  @scale = [0, 5]
end

def set_major_thirds
  @note_lo, @note_hi = [24, 96]
  @scale = [0, 4]
end

def set_minor_thirds
  @note_lo, @note_hi = [24, 96]
  @scale = [0, 3]
end

def set_scriabin_hexatonic
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 1, 4, 7, 9]
end

def set_prometheus_neapolitan
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 1, 4, 6, 9, 10]
end

def set_piongio
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 5, 7, 9, 10]
end

def set_minor_hexatonic
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 3, 5, 7, 8, 10]
end

def set_lydian_minor
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 6, 7, 8, 10]
end

def set_locrian_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 4, 5, 6, 8, 10]
end

# ==========================================
# 12. JUST INTONATION (Pure Physics)
# ==========================================

def set_ji_major
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2.04, 3.86, 4.98, 7.02, 8.84, 10.88]
end

def set_ji_minor
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2.04, 3.16, 4.98, 7.02, 8.14, 10.18]
end

def set_harmonic_series
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 2.04, 3.86, 5.51, 7.02, 8.41, 9.69, 10.88]
end

def set_subharmonic_series
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 1.12, 2.31, 3.59, 4.98, 6.49, 8.14, 9.96]
end

def set_barbershop_dominant
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 3.86, 7.02, 9.69]
end

# ==========================================
# 13. ARABIC MAQAMAT (Quarter-Tones)
# ==========================================

def set_maqam_rast
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2, 3.5, 5, 7, 9, 10.5]
end

def set_maqam_bayati
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.5, 3, 5, 7, 8, 10]
end

def set_maqam_saba
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.5, 3, 4.5, 7, 8, 10]
end

def set_maqam_sikah
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.5, 3.5, 5, 7, 8.5, 10.5]
end

def set_zalzal_lute
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2.04, 3.55, 4.98, 7.02, 8.84, 10.38]
end

# ==========================================
# 14. PERSIAN DASTGAH
# ==========================================

def set_dastgah_shur
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.4, 3, 5, 7, 8, 10]
end

def set_dastgah_segah
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.4, 3.4, 5, 7, 8.4, 10.4]
end

def set_dastgah_chahargah
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.4, 4, 5, 7, 8.4, 11]
end

# ==========================================
# 15. INDONESIAN GAMELAN
# ==========================================

def set_slendro_equidistant
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 2.4, 4.8, 7.2, 9.6]
end

def set_slendro_javanese
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 2.3, 4.7, 7.4, 9.5]
end

def set_pelog_heptatonic
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 1.2, 2.7, 5.4, 7.7, 8.5, 10.3]
end

def set_pelog_bem
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 1.2, 5.4, 7.7, 8.5]
end

# ==========================================
# 16. INDIAN SHRUTI
# ==========================================

def set_raga_darbari
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2.04, 2.85, 4.98, 7.02, 7.85, 10.88]
end

def set_raga_shree
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.12, 4.08, 6.10, 7.02, 8.14, 10.88]
end

def set_raga_todi_microtonal
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.12, 3.16, 6.10, 7.02, 8.14, 10.88]
end

# ==========================================
# 17. EQUIDISTANT & XENHARMONIC
# ==========================================

def set_7_tet_thai
  @note_lo, @note_hi = [48, 96]
  @scale = [0, 1.71, 3.43, 5.14, 6.86, 8.57, 10.29]
end

def set_9_tet
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 1.33, 2.67, 4.0, 5.33, 6.67, 8.0, 9.33, 10.67]
end

def set_19_tet_minor
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.89, 3.16, 5.05, 6.95, 8.21, 10.11]
end

def set_31_tet_meantone
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 1.94, 3.87, 5.03, 6.97, 8.90, 10.84]
end

def set_wendy_carlos_gamma
  @note_lo, @note_hi = [36, 96]
  @scale = [0, 0.35, 0.70, 1.05, 1.40, 1.75, 2.11, 2.46, 2.81, 3.16, 3.51, 3.86, 4.21, 4.56, 4.91, 5.27, 5.62, 5.97, 6.32, 6.67, 7.02, 7.37, 7.72, 8.07, 8.42, 8.78, 9.13, 9.48, 9.83, 10.18, 10.53, 10.88, 11.23, 11.58, 11.93]
end

# ==========================================
# 18. ANCIENT & TRUE BLUES
# ==========================================

def set_ancient_greek_enharmonic
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 0.5, 1.0, 5.0, 7.0, 7.5, 8.0]
end

def set_ancient_greek_chromatic
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 0.5, 1.5, 5.0, 7.0, 7.5, 8.5]
end

def set_ptolemy_intense_chromatic
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 0.71, 1.84, 4.98, 7.02, 7.73, 8.86]
end

def set_true_microtonal_blues
  @note_lo, @note_hi = [24, 84]
  @scale = [0, 2.67, 4.98, 5.83, 7.02, 9.69]
end

def set_neutral_pentatonic
  @note_lo, @note_hi = [36, 84]
  @scale = [0, 2.5, 5.0, 7.0, 9.5]
end

# ==========================================
# 19. NON-OCTAVE REPEATING SCALES
# (Requires the updated note_for method)
# ==========================================

def set_bohlen_pierce
  @note_lo, @note_hi = [36, 112]  # Wider range needed for Tritave
  @period = 19.02 
  @scale = [0, 1.46, 2.93, 4.39, 5.85, 7.32, 8.78, 10.24, 11.71, 13.17, 14.63, 16.10, 17.56]
end

def set_wendy_carlos_alpha
  @note_lo, @note_hi = [36, 96]
  @period = 9.36
  @scale = [0, 0.78, 1.56, 2.34, 3.12, 3.90, 4.68, 5.46, 6.24, 7.02, 7.80, 8.58]
end

def set_wendy_carlos_beta
  @note_lo, @note_hi = [36, 96]
  @period = 10.65
  @scale = [0, 0.64, 1.28, 1.92, 2.56, 3.20, 3.84, 4.48, 5.12, 5.76, 6.40, 7.04, 7.68, 8.32, 8.96, 9.60, 10.24]
end

def set_stockhausen_studie_ii
  @note_lo, @note_hi = [24, 108]
  @period = 15.86
  @scale = [0, 0.63, 1.27, 1.90, 2.54, 3.17, 3.81, 4.44, 5.08, 5.71, 6.35, 6.98, 7.62, 8.25, 8.89, 9.52, 10.16, 10.79, 11.43, 12.06, 12.70, 13.33, 13.97, 14.60, 15.23]
end

# ==========================================
# OUT-OF-TUNE / BROKEN PIANOS
# ==========================================

def set_abandoned_piano
  # Creepy, melancholic minor scale. 
  # The octave is stretched too wide (12.08), so the higher you slide, 
  # the more painfully sharp and ghostly it becomes.
  @note_lo, @note_hi = [36, 84]
  @period = 12.08 
  
  # Natural minor, but every note is drifting randomly by 10-25 cents
  @scale = [0, 2.15, 2.85, 5.12, 6.90, 8.15, 9.85]
end

def set_honky_tonk_piano
  # Saloon / Western piano. 
  # The octave is slightly compressed/flat (11.95) simulating old, sagging strings.
  @note_lo, @note_hi = [36, 84]
  @period = 11.95 
  
  # Mixolydian (bluesy major) with bright, jarringly sharp 3rds and flat 7ths
  @scale = [0, 1.85, 4.15, 5.10, 6.85, 9.15, 9.85]
end

def set_broken_chromatic
  # Every single semitone, but completely ruined.
  # Great for chaotic, dissonant glissando sweeps.
  @note_lo, @note_hi = [24, 96]
  @period = 12.12 # Severely warped frame
  
  @scale = [
    0, 
    0.85,  # Flat minor 2nd
    2.15,  # Sharp major 2nd
    2.85,  # Flat minor 3rd
    4.15,  # Sharp major 3rd
    4.90,  # Flat perfect 4th
    6.15,  # Sharp tritone
    7.05,  # Slightly sharp 5th
    7.85,  # Flat minor 6th
    9.15,  # Sharp major 6th
    9.85,  # Flat minor 7th
    11.20  # Sharp major 7th
  ]
end

def set_toccata_and_fugue
  # D1 to D5 (Massive 4-octave range for dramatic sweeps)
  # Note: 38 is MIDI for D2. 
  @note_lo, @note_hi = [38, 86] 
  
  # This is the Harmonic Minor scale (The exact scale Bach used for the piece)
  @scale = [0, 2, 3, 5, 7, 8, 11] 
end

def set_phantom_intro
  @scale = (0..11).to_a
  @note_lo, @note_hi = [n('G#1'), n('D4')]
  # D2*16         F3 A3 D4 (sust)
  # 
end

def all_notes
  @scale = (0..11).to_a
end

def set_chromatic
  @scale = nil                   # Every semitone, continuous theremin-ish
end


def note_number(note_str)
  # Regex to parse: Letter (A-G), optional accidental (# or b), and octave (integer)
  match = note_str.to_s.match(/^([A-G])([#b]?)(-?\d+)$/i)
  return nil unless match # Return nil if the string format is invalid
  
  letter = match[1].upcase
  accidental = match[2]
  octave = match[3].to_i
  
  # Map standard note letters to their semitone offsets from C
  letter_map = { 'C' => 0, 'D' => 2, 'E' => 4, 'F' => 5, 'G' => 7, 'A' => 9, 'B' => 11 }
  base_val = letter_map[letter]
  
  # Adjust for sharps or flats
  acc_val = case accidental
            when '#' then 1
            when 'b' then -1
            else 0
            end
            
  # Standard MIDI formula: base + accidental + (octave + 1) * 12
  base_val + acc_val + (octave + 1) * 12
end

def note_name(note)
  # Ensure we are working with a float
  note_val = note.to_f
  
  # Standard MIDI note names starting from C (index 0)
  note_names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
  
  # Find the closest standard integer MIDI note
  closest_note = note_val.round
  
  # Calculate the difference (1.0 semitone = 100%)
  diff = note_val - closest_note
  pct = (diff * 100).round
  
  # Calculate the note name and octave (MIDI 60 is C4)
  note_index = closest_note % 12
  octave = (closest_note / 12).floor - 1
  name = "#{note_names[note_index]}#{octave}"
  
  out = if pct == 0
    name
  else
    # sprintf('%+d', pct) automatically adds a '+' or '-' sign
    "#{name}(#{sprintf('%+d', pct)}%)"
  end
  "#{out} [#{note}]".ljust(20)
end

def n(note)
  note_number(note)
end

def note_for(finger)
  note = @note_lo + finger.x * (@note_hi - @note_lo)
  return note unless @scale
  octave, degree = note.divmod(12)

  # Default to a standard 12-semitone octave if @period isn't set
  period = @period || 12.0 

  out = octave * period + @scale.min_by { |s| (s - degree).abs }
  print note_name(out)
  out
end

set_phantom_intro

def amp_for(finger)
  finger.y**1.5 # gentle curve: quiet at the bottom edge, full at the top
end

osc = Touchpad::OSC.new

# Safety net: hard-off every slot on exit
at_exit do
  3.times do
    Touchpad::Slots::SLOT_COUNT.times do |slot|
      osc.send_message("/pad/slot/#{slot}", 0, 0.0, 0.0, 0.0)
    end
    sleep 0.05
  end
end

puts "Theremin running — touch the pad. (Ctrl+C to stop)"

Touchpad.each_slot_state do |states|
  puts
  states.each do |slot, finger|
    if finger
      osc.send_message("/pad/slot/#{slot}", 1,
                       note_for(finger), amp_for(finger), finger.size)
    else
      osc.send_message("/pad/slot/#{slot}", 0, 0.0, 0.0, 0.0)
    end
  end
end
