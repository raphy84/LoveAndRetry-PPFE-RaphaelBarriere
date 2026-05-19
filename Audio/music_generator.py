import os
import wave
import struct
import random
import math

SAMPLE_RATE = 11025  # 11.025 kHz adds a crunchy retro texture and reduces memory by 75%

# MIDI note to frequency helper
def midi_to_freq(note):
    if note is None or note <= 0:
        return 0.0
    return 440.0 * (2.0 ** ((note - 69) / 12.0))

class ChiptuneSynth:
    def __init__(self):
        self.random_state = 42

    # Retro Waveforms
    def square(self, phase, duty=0.5):
        return 1.0 if (phase % (2.0 * math.pi)) < (2.0 * math.pi * duty) else -1.0

    def triangle(self, phase):
        val = (phase % (2.0 * math.pi)) / (2.0 * math.pi)
        if val < 0.25:
            return val * 4.0
        elif val < 0.75:
            return 2.0 - (val * 4.0)
        else:
            return (val * 4.0) - 4.0

    def noise(self):
        # Deterministic pseudo-random noise generator
        self.random_state = (1103515245 * self.random_state + 12345) & 0x7fffffff
        return ((self.random_state % 2000) / 1000.0) - 1.0

    def synthesize_track(self, filename, total_duration=240, bpm=120, bpm_scale=4, sections_sequence=[]):
        print(f"Synthesizing {filename} ({total_duration}s at {bpm} BPM)...")
        
        # Calculate sequence parameters
        steps_per_beat = bpm_scale
        beats_per_sec = bpm / 60.0
        steps_per_sec = beats_per_sec * steps_per_beat
        samples_per_step = int(SAMPLE_RATE / steps_per_sec)
        
        # Each section has 64 steps (4 bars of 4/4)
        steps_per_section = 64
        total_steps = len(sections_sequence) * steps_per_section
        total_samples = total_steps * samples_per_step

        audio_buffer = bytearray(total_samples * 2)

        # Synthesis phase variables
        lead_phase = 0.0
        arp_phase = 0.0
        bass_phase = 0.0

        for s in range(total_samples):
            current_step_global = s // samples_per_step
            step_offset = s % samples_per_step
            step_ratio = step_offset / samples_per_step

            section_index = (current_step_global // steps_per_section) % len(sections_sequence)
            section_name = sections_sequence[section_index]
            step_in_section = current_step_global % steps_per_section

            # Get composition data for this step
            section_data = self.get_section_data(section_name, step_in_section)

            # --- 2. Lead Synthesizer (Warm Hybrid Square/Triangle Blend) ---
            lead_note = section_data['lead']
            lead_freq = midi_to_freq(lead_note)
            lead_sample = 0.0
            if lead_freq > 0:
                # Add gentle vibrato (5Hz pitch wobble)
                vibrato = 1.0 + 0.010 * math.sin(2.0 * math.pi * 5.0 * (s / SAMPLE_RATE))
                # Add ADSR (smooth fade out over the step duration)
                env = math.exp(-3.0 * step_ratio)
                lead_phase += (2.0 * math.pi * lead_freq * vibrato) / SAMPLE_RATE
                
                # Hybrid soft warm sound synthesis
                sq = self.square(lead_phase, duty=0.5)
                tri = self.triangle(lead_phase)
                lead_sample = (sq * 0.4 + tri * 0.6) * env * 0.15

            # --- 3. Arpeggiator Synthesizer ---
            # Arpeggiates chords rapidly at classic retro speed (32nd notes)
            chord = section_data['chord']
            arp_sample = 0.0
            if chord and len(chord) > 0:
                arp_speed = 4  # 4 notes per step
                arp_substep = int(step_ratio * arp_speed) % len(chord)
                arp_note = chord[arp_substep]
                arp_freq = midi_to_freq(arp_note)
                if arp_freq > 0:
                    arp_phase += (2.0 * math.pi * arp_freq) / SAMPLE_RATE
                    # Pure warm triangle wave for the arpeggiator (very soft background texture)
                    arp_sample = self.triangle(arp_phase) * 0.045

            # --- 4. Triangle Bass Synthesizer ---
            bass_note = section_data['bass']
            bass_freq = midi_to_freq(bass_note)
            bass_sample = 0.0
            if bass_freq > 0:
                # Deep, rich triangle bass
                bass_phase += (2.0 * math.pi * bass_freq) / SAMPLE_RATE
                env = math.exp(-2.0 * step_ratio)
                bass_sample = self.triangle(bass_phase) * env * 0.22

            # --- 5. Percussion (Noise Drums) ---
            percussion_sample = 0.0
            drum_type = section_data['drum']
            if drum_type == 'K':  # Kick Drum (sine sweep)
                sweep_freq = 100.0 * math.exp(-25.0 * step_ratio)
                if sweep_freq > 20.0:
                    percussion_sample = math.sin(step_offset * 0.06) * math.exp(-10.0 * step_ratio) * 0.35
            elif drum_type == 'S':  # Snare Drum (white noise with decay)
                env = math.exp(-15.0 * step_ratio)
                percussion_sample = self.noise() * env * 0.20
            elif drum_type == 'H':  # Hi-Hat (short noise burst)
                env = math.exp(-40.0 * step_ratio)
                percussion_sample = self.noise() * env * 0.10

            # Mix all 4 channels
            mixed_sample = lead_sample + arp_sample + bass_sample + percussion_sample
            mixed_sample = max(-1.0, min(1.0, mixed_sample))  # Hard limiter

            # Pack as 16-bit integer
            val_int = int(mixed_sample * 32767)
            struct.pack_into("<h", audio_buffer, s * 2, val_int)

        # Write WAV file
        with wave.open(filename, "wb") as wav_file:
            wav_file.setnchannels(1)  # Mono
            wav_file.setsampwidth(2)  # 16-bit
            wav_file.setframerate(SAMPLE_RATE)
            wav_file.writeframes(audio_buffer)
        print(f"Finished writing {filename} successfully.")

    # Composers logic: returns note data for any step
    def get_section_data(self, section, step):
        # Chords defined in a comfortable mid-range octave
        chords_dict = {
            'Am':   [57, 60, 64, 69],  # Comfortable warm octaves
            'F':    [53, 57, 60, 65],
            'C':    [48, 52, 55, 60],
            'G':    [55, 59, 62, 67],
            'Em':   [52, 55, 59, 64],
            'Dm':   [50, 53, 57, 62],
            'E7':   [52, 56, 59, 62],
            'Fdim': [53, 56, 59, 65],
        }

        # ----------------------------------------------------
        # MENU MUSIC: Stop-and-Go Suspense Intro + Upbeat Drop
        # ----------------------------------------------------
        if section.startswith('MENU_'):
            part = section.split('_')[1]
            
            if part == 'INTRO1':
                # CINEMATIC SUSPENSE INTRO: Buildup -> Pause -> Buildup -> Pause!
                if step < 16:
                    # Phase 1: Eerie Pulsing Bass
                    chord_name = 'Am'
                    bass_note = 45 if step == 0 or step == 8 else 0
                    lead_note = 0
                    drum = ''
                    play_arp = False
                elif step < 24:
                    # Phase 2: First Climactic Rise (fast 8 steps)
                    chord_name = 'Fdim'
                    bass_note = 41
                    lead_note = 57 + (step - 16) # Fast chromatic climb
                    drum = 'H' if step % 2 == 0 else ''
                    play_arp = False
                elif step < 32:
                    # Phase 3: SUDDEN SILENCE PAUSE! Complete suspension of all sound.
                    chord_name = 'Am'
                    bass_note = 0
                    lead_note = 0
                    drum = ''
                    play_arp = False
                elif step < 40:
                    # Phase 4: Second Climactic Rise (higher)
                    chord_name = 'E7'
                    bass_note = 40
                    lead_note = 62 + (step - 32) # Higher chromatic climb
                    drum = 'H' if step % 2 == 0 else ''
                    play_arp = False
                elif step < 48:
                    # Phase 5: HEARTBEAT PAUSE! Complete synth pause except slow heartbeat kick
                    chord_name = 'Am'
                    bass_note = 0
                    lead_note = 0
                    drum = 'K' if step == 40 or step == 44 else ''
                    play_arp = False
                else:
                    # Phase 6: Dark chords swelling back in
                    chord_name = 'E7'
                    bass_note = 40
                    lead_note = 0
                    drum = 'H' if step % 4 == 0 else ''
                    play_arp = True
                
            elif part == 'INTRO2':
                # INTRO 2: Final build-up climb toward the drop!
                if step < 16:
                    chord_name = 'Am'
                    bass_note = 45
                    lead_note = 57 + (step // 2)
                    drum = 'K' if step % 8 == 0 else ''
                    play_arp = True
                elif step < 32:
                    chord_name = 'Fdim'
                    bass_note = 41
                    lead_note = 65 + (step // 2)
                    drum = 'K' if step % 4 == 0 else ''
                    play_arp = True
                elif step < 48:
                    # Final chromatic climb
                    chord_name = 'E7'
                    bass_note = 40
                    lead_note = 69 + (step - 32)
                    drum = 'K' if step % 4 == 0 or step % 4 == 2 else ''
                    play_arp = True
                else:
                    # THE PRE-DROP SILENCE GAP!
                    # Steps 48-55: Final high climb
                    # Steps 56-62: COMPLETE SUSPENSE SILENCE (the drop pre-roll!)
                    # Step 63: Snare roll hit!
                    if step < 56:
                        chord_name = 'E7'
                        bass_note = 40
                        lead_note = 76 # Hold peak note
                        drum = 'K'
                        play_arp = True
                    elif step < 63:
                        chord_name = 'Am'
                        bass_note = 0
                        lead_note = 0
                        drum = ''
                        play_arp = False
                    else: # step == 63
                        chord_name = 'Am'
                        bass_note = 0
                        lead_note = 0
                        drum = 'S' # Snap!
                        play_arp = False
                
            elif part == 'MAIN_A':
                # THE HARMONIC DROP! Fast, driving, beautiful chiptune music kicks in!
                chord_name = ['Am', 'F', 'C', 'G'][step // 16]
                bass_note = [45, 41, 48, 43][step // 16]
                
                # Upbeat melody in A-minor (completely harmonic, comfortable mid-pitch)
                lead_pattern = [57, 60, 64, 69, 67, 64, 60, 57, 60, 64, 67, 72, 71, 67, 62, 59]
                lead_note = lead_pattern[step % 16]
                
                # Fast upbeat drum beat
                drum_pattern = ['K', 'H', 'S', 'H', 'K', 'H', 'S', 'H']
                drum = drum_pattern[step % 8]
                play_arp = True
                
            elif part == 'MAIN_B':
                # Quick melodic runs and harmonic sweeps
                chord_name = ['F', 'G', 'Am', 'Em'][step // 16]
                bass_note = [41, 43, 45, 40][step // 16]
                
                lead_pattern = [65, 69, 72, 77, 74, 71, 67, 62, 69, 72, 76, 81, 79, 76, 71, 67]
                lead_note = lead_pattern[step % 16]
                if lead_note > 76:
                    lead_note -= 12
                
                drum_pattern = ['K', 'H', 'S', 'H', 'K', 'K', 'S', 'H']
                drum = drum_pattern[step % 8]
                play_arp = True
                
            else: # MENU_BRIDGE
                # Relaxed, highly emotional bridge resolving intro/main tension
                chord_name = ['Am', 'Em', 'F', 'C'][step // 16]
                bass_note = [45, 40, 41, 48][step // 16]
                
                lead_pattern = [69, 0, 0, 0, 67, 0, 0, 0, 65, 0, 64, 0, 60, 0, 62, 0]
                lead_note = lead_pattern[step % 16]
                
                drum = 'H' if step % 4 == 0 else ''
                play_arp = False # Breath of air - no arp bubbling!

            return {
                'lead': lead_note,
                'chord': chords_dict[chord_name] if play_arp else [],
                'bass': bass_note,
                'drum': drum
            }

        # ----------------------------------------------------
        # GAME MUSIC: High-Energy, Harmonic Combat Theme
        # ----------------------------------------------------
        else: # GAME_
            part = section.split('_')[1]
            
            # Arpeggiator is strictly varied to avoid constant background bubbling
            if part == 'A':  # Intro / Energizing riff
                chord_name = 'Am'
                bass_note = 45
                lead_pattern = [57, 60, 62, 64, 57, 60, 62, 64, 60, 62, 64, 67, 64, 67, 69, 72]
                lead_note = lead_pattern[step % 16]
                play_arp = False # Clean intro - NO arpeggiator bubbling!
            elif part == 'B':  # Intense verse (walking harmonies)
                chord_name = ['Am', 'G', 'F', 'E7'][step // 16]
                bass_note = [45, 43, 41, 40][step // 16]
                lead_pattern = [69, 0, 69, 67, 64, 0, 64, 60, 62, 0, 62, 64, 67, 69, 71, 72]
                lead_note = lead_pattern[step % 16]
                play_arp = False # Pure verse - NO arpeggiator bubbling!
            elif part == 'C':  # Epic Heroic Chorus (rises and falls)
                chord_name = ['F', 'G', 'Am', 'C'][step // 16]
                bass_note = [41, 43, 45, 48][step // 16]
                lead_pattern = [77, 76, 77, 79, 76, 74, 76, 77, 74, 72, 74, 76, 79, 0, 81, 0]
                lead_note = lead_pattern[step % 16]
                if lead_note > 76:
                    lead_note -= 12
                play_arp = True # Chorus - Arpeggiator kicks in for huge energy!
            elif part == 'D':  # Combat Bridge
                chord_name = ['Dm', 'Am', 'F', 'G'][step // 16]
                bass_note = [50, 45, 41, 43][step // 16]
                lead_pattern = [62, 62, 64, 65, 64, 64, 65, 67, 65, 65, 67, 69, 71, 72, 74, 76]
                lead_note = lead_pattern[step % 16]
                play_arp = False # NO arpeggiator bubbling!
            elif part == 'E':  # Dramatic Dynamic Buildup
                chord_name = ['Am', 'F', 'C', 'G'][step // 16]
                bass_note = [45, 41, 48, 43][step // 16]
                lead_pattern = [69, 69, 69, 69, 71, 71, 71, 71, 72, 72, 72, 72, 74, 74, 76, 76]
                lead_note = lead_pattern[step % 16]
                # Arpeggiator slowly builds up: only starts on step 32
                play_arp = True if step >= 32 else False
            elif part == 'F':  # Heroic Melody
                chord_name = ['Am', 'Em', 'F', 'C'][step // 16]
                bass_note = [45, 40, 41, 48][step // 16]
                lead_pattern = [81, 81, 79, 77, 79, 79, 77, 76, 77, 77, 76, 74, 76, 0, 0, 0]
                lead_note = lead_pattern[step % 16] - 12
                play_arp = True # Arpeggiator active
            elif part == 'G':  # Dynamic Breakdown
                chord_name = ['F', 'G', 'Em', 'Am'][step // 16]
                bass_note = [41, 43, 40, 45][step // 16]
                lead_pattern = [65, 0, 65, 0, 67, 0, 67, 0, 69, 0, 69, 0, 71, 72, 74, 76]
                lead_note = lead_pattern[step % 16]
                play_arp = False # NO arpeggiator bubbling!
            else:  # GAME_H (Outro section)
                chord_name = ['Dm', 'G', 'C', 'E7'][step // 16]
                bass_note = [50, 43, 48, 40][step // 16]
                lead_pattern = [74, 72, 74, 76, 77, 76, 77, 79, 81, 79, 81, 83, 84, 84, 84, 0]
                lead_note = lead_pattern[step % 16]
                if lead_note > 76:
                    lead_note -= 12
                play_arp = True # Arpeggiator active

            # High-intensity, driving rock chiptune drum beat for combat
            drum_pattern = ['K', 'H', 'S', 'H', 'K', 'H', 'S', 'H', 'K', 'K', 'S', 'H', 'K', 'H', 'S', 'H']
            drum = drum_pattern[step % 16]

            return {
                'lead': lead_note,
                'chord': chords_dict[chord_name] if play_arp else [],
                'bass': bass_note,
                'drum': drum
            }

if __name__ == '__main__':
    os.makedirs('d:/PROJECTS/Godot/LoveAndRetry/Projects/Github/LoveAndRetry/Audio', exist_ok=True)
    synth = ChiptuneSynth()
    
    # 1. Synthesize Menu Theme (~4 minutes)
    menu_sections = [
        'MENU_INTRO1', 'MENU_INTRO2', 'MENU_MAIN_A', 'MENU_MAIN_B',
        'MENU_MAIN_A', 'MENU_MAIN_B', 'MENU_BRIDGE', 'MENU_INTRO2',
        'MENU_MAIN_A', 'MENU_MAIN_B', 'MENU_MAIN_A', 'MENU_MAIN_B',
        'MENU_BRIDGE', 'MENU_INTRO1', 'MENU_INTRO2', 'MENU_MAIN_A',
        'MENU_MAIN_B', 'MENU_MAIN_A', 'MENU_MAIN_B', 'MENU_BRIDGE',
        'MENU_INTRO2', 'MENU_MAIN_A', 'MENU_MAIN_B', 'MENU_MAIN_A',
        'MENU_MAIN_B', 'MENU_BRIDGE', 'MENU_INTRO1', 'MENU_INTRO2',
        'MENU_MAIN_A', 'MENU_MAIN_B'
    ]
    synth.synthesize_track(
        'd:/PROJECTS/Godot/LoveAndRetry/Projects/Github/LoveAndRetry/Audio/menu_theme.wav',
        total_duration=240,
        bpm=120,
        bpm_scale=4,
        sections_sequence=menu_sections
    )

    # 2. Synthesize Game Theme (~8 minutes)
    game_sections = [
        'GAME_A', 'GAME_B', 'GAME_A', 'GAME_B',
        'GAME_C', 'GAME_D', 'GAME_C', 'GAME_D',
        'GAME_E', 'GAME_F', 'GAME_E', 'GAME_F',
        'GAME_G', 'GAME_H', 'GAME_G', 'GAME_H',
        'GAME_A', 'GAME_B', 'GAME_C', 'GAME_D',
        'GAME_E', 'GAME_F', 'GAME_G', 'GAME_H',
        'GAME_A', 'GAME_B', 'GAME_E', 'GAME_F',
        'GAME_C', 'GAME_D', 'GAME_G', 'GAME_H',
        'GAME_A', 'GAME_B', 'GAME_A', 'GAME_B'
    ]
    synth.synthesize_track(
        'd:/PROJECTS/Godot/LoveAndRetry/Projects/Github/LoveAndRetry/Audio/game_theme.wav',
        total_duration=480,
        bpm=140,
        bpm_scale=4,
        sections_sequence=game_sections
    )
