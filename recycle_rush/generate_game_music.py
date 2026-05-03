"""
generate_game_music.py
======================
Generates a clean 30-second looping in-game background track for Recycle Rush.

Style: Eco/nature upbeat ambient -- bouncy pentatonic melody over a rhythmic
       plucked bass, light staccato chords, subtle percussion feel.
       More energy than the menu track, still calm enough for gameplay focus.

Output: assets/audio/music/background.wav

Usage:
  python generate_game_music.py
"""

import math
import os
import shutil
import struct
import subprocess
import wave

SAMPLE_RATE = 44100
DURATION    = 30.0
FADE_IN     = 0.8
FADE_OUT    = 1.2

OUT_PATH    = "assets/audio/music/background.wav"


# -- Primitive waveforms -------------------------------------------------------

def sine(freq, t, amp=1.0):
    return amp * math.sin(2 * math.pi * freq * t)

def triangle(freq, t, amp=1.0):
    p = (t * freq) % 1.0
    return amp * (4 * abs(p - 0.5) - 1.0)

def square_soft(freq, t, amp=1.0, duty=0.5):
    """Soft square via summed harmonics (no aliasing)."""
    v = 0.0
    for k in range(1, 6):
        v += math.sin(2 * math.pi * freq * k * t) / k
    return amp * v * 0.6

def clamp(v):
    return int(max(-1.0, min(1.0, v)) * 32767)


# -- Scale definition ----------------------------------------------------------
# G major pentatonic: G4, A4, B4, D5, E5, G5 (brighter, more energetic)
PENTA = {
    'G3': 196.00,
    'D4': 293.66, 'E4': 329.63, 'G4': 392.00, 'A4': 440.00, 'B4': 493.88,
    'D5': 587.33, 'E5': 659.25, 'G5': 783.99, 'A5': 880.00,
    'R':  0.0,
}

# 100 BPM -- more energetic than menu (80 BPM)
BEAT = 60.0 / 100.0   # 0.60 s per beat

# 30s / 0.60 = 50 beats.  Melody fits in 48 beats + 2-beat hold.
MELODY = [
    # Phrase 1 (bars 1-2, 8 beats)
    ('G4', 1), ('A4', 1), ('B4', 1), ('A4', 1),
    ('G4', 1), ('E4', 1), ('D4', 2),
    # Phrase 2 (bars 3-4, 8 beats)
    ('E4', 1), ('G4', 1), ('A4', 1), ('G4', 1),
    ('B4', 2), ('A4', 2),
    # Phrase 3 (bars 5-6, 8 beats)
    ('D5', 1), ('B4', 1), ('A4', 1), ('G4', 1),
    ('A4', 1), ('B4', 1), ('G4', 2),
    # Phrase 4 (bars 7-8, 8 beats)
    ('A4', 1), ('G4', 1), ('E4', 1), ('G4', 1),
    ('A4', 2), ('G4', 2),
    # Phrase 5 (bars 9-10, 8 beats)
    ('B4', 1), ('A4', 1), ('G4', 1), ('E4', 1),
    ('D4', 1), ('E4', 1), ('G4', 2),
    # Phrase 6 (bars 11-12, 8 beats) -- builds up
    ('E5', 1), ('D5', 1), ('B4', 1), ('A4', 1),
    ('G4', 1), ('A4', 1), ('B4', 2),
    # Final hold (bar 13, 2 beats)
    ('G4', 2),
]

# Staccato chord stabs every 2 beats -- light mallet feel
# (beat_start, [chord_freqs])
CHORD_HITS = []
for b in range(0, 50, 2):
    # Alternate G major / D major / E minor / A major shapes
    cycle = (b // 2) % 4
    if cycle == 0:
        CHORD_HITS.append((b, [196.00, 246.94, 293.66, 392.00]))  # G2 chord
    elif cycle == 1:
        CHORD_HITS.append((b, [146.83, 220.00, 293.66, 369.99]))  # D2 chord
    elif cycle == 2:
        CHORD_HITS.append((b, [164.81, 196.00, 246.94, 329.63]))  # E2 min
    else:
        CHORD_HITS.append((b, [110.00, 164.81, 220.00, 293.66]))  # A1 chord

# Rhythmic plucked bass -- one hit per beat, alternating root/fifth
BASS_PATTERN = []
bass_roots = [
    196.00,  # G2  (beats 0-7)
    146.83,  # D2  (beats 8-15)
    164.81,  # E2  (beats 16-23)
    110.00,  # A1  (beats 24-31)
    196.00,  # G2  (beats 32-39)
    146.83,  # D2  (beats 40-47)
    196.00,  # G2  (beats 48-49)
]
for idx, b in enumerate(range(0, 50)):
    section = b // 8
    if section >= len(bass_roots):
        section = len(bass_roots) - 1
    root = bass_roots[section]
    fifth = root * 1.5
    freq = root if (b % 2 == 0) else fifth
    BASS_PATTERN.append((b, freq))


# -- ADSR envelope -------------------------------------------------------------

def adsr(t, dur, attack=0.04, decay=0.12, sustain=0.65, release=0.25):
    rel_start = max(0, dur - release)
    if t < attack:
        return t / attack
    elif t < attack + decay:
        return 1.0 - (1.0 - sustain) * (t - attack) / decay
    elif t < rel_start:
        return sustain
    else:
        rem = dur - t
        return max(0.0, sustain * rem / release if release > 0 else 0.0)


def pluck_env(t, dur):
    """Fast attack, exponential decay -- plucked string feel."""
    attack = 0.008
    if t < attack:
        return t / attack
    else:
        decay_rate = 6.0
        return math.exp(-decay_rate * (t - attack))


# -- Build event lists ---------------------------------------------------------

def build_melody_events():
    events = []
    t = 0.0
    for note, beats in MELODY:
        dur = beats * BEAT
        freq = PENTA.get(note, 0.0)
        if freq > 0:
            events.append((t, freq, dur * 0.78))  # 78% gate -- slightly staccato
        t += dur
    return events


def build_chord_events():
    events = []
    for beat, freqs in CHORD_HITS:
        t = beat * BEAT
        dur = BEAT * 0.55  # Short stab
        if t < DURATION:
            events.append((t, freqs, dur))
    return events


def build_bass_events():
    events = []
    for beat, freq in BASS_PATTERN:
        t = beat * BEAT
        dur = BEAT * 0.70
        if t < DURATION:
            events.append((t, freq, dur))
    return events


# -- Main synthesis ------------------------------------------------------------

def synthesize():
    n = int(SAMPLE_RATE * DURATION)
    buffer = [0.0] * n

    melody_events = build_melody_events()
    chord_events  = build_chord_events()
    bass_events   = build_bass_events()

    print("  Synthesizing melody (xylophone/marimba feel)...")
    for start, freq, dur in melody_events:
        i_start = int(start * SAMPLE_RATE)
        i_end   = min(n, i_start + int(dur * SAMPLE_RATE))
        for i in range(i_start, i_end):
            t   = (i - i_start) / SAMPLE_RATE
            env = adsr(t, dur, attack=0.01, decay=0.10, sustain=0.55, release=0.18)
            # Marimba-like: fundamental + 4th harmonic softly
            v = (sine(freq, t, 0.45)
                 + sine(freq * 2, t, 0.08)
                 + sine(freq * 4, t, 0.03)
                 + triangle(freq, t, 0.06)) * env
            buffer[i] += v

    print("  Synthesizing chord stabs (mallet pad)...")
    for start, freqs, dur in chord_events:
        i_start = int(start * SAMPLE_RATE)
        i_end   = min(n, i_start + int(dur * SAMPLE_RATE))
        for i in range(i_start, i_end):
            t   = (i - i_start) / SAMPLE_RATE
            env = adsr(t, dur, attack=0.03, decay=0.15, sustain=0.30, release=0.25)
            # Gentle pad chords -- sine only, very soft
            v = sum(sine(f, t, 0.038) for f in freqs) * env
            buffer[i] += v

    print("  Synthesizing plucked bass...")
    for start, freq, dur in bass_events:
        i_start = int(start * SAMPLE_RATE)
        i_end   = min(n, i_start + int(dur * SAMPLE_RATE))
        for i in range(i_start, i_end):
            t   = (i - i_start) / SAMPLE_RATE
            env = pluck_env(t, dur)
            # Plucked: triangle fundamental raised two octaves to avoid low hum
            v = (triangle(freq * 2, t, 0.12) + sine(freq * 2, t, 0.07)) * env
            buffer[i] += v

    # Subtle rhythmic shimmer -- high-frequency sine pings on every beat
    print("  Adding rhythmic shimmer (hi-hat feel)...")
    for b in range(0, 50):
        t_start = b * BEAT
        i_start = int(t_start * SAMPLE_RATE)
        dur = 0.04  # Very short click
        i_end = min(n, i_start + int(dur * SAMPLE_RATE))
        for i in range(i_start, i_end):
            t = (i - i_start) / SAMPLE_RATE
            env = math.exp(-80 * t)  # Ultra-fast decay
            v = sine(3200 + (b % 3) * 400, t, 0.04) * env  # Slight pitch variation
            buffer[i] += v

    # Fade in / fade out for seamless loop
    print("  Applying fade in/out for loop...")
    fade_in_samples  = int(FADE_IN  * SAMPLE_RATE)
    fade_out_samples = int(FADE_OUT * SAMPLE_RATE)
    for i in range(fade_in_samples):
        buffer[i] *= i / fade_in_samples
    for i in range(fade_out_samples):
        idx = n - fade_out_samples + i
        buffer[idx] *= 1.0 - i / fade_out_samples

    # Normalize to 80% headroom
    peak = max(abs(v) for v in buffer)
    if peak > 0:
        scale = 0.80 / peak
        buffer = [v * scale for v in buffer]

    return [clamp(v) for v in buffer]


# -- File output ---------------------------------------------------------------

def write_and_convert(samples):
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    wav_path = OUT_PATH  # Output directly as WAV

    print(f"  Writing WAV: {wav_path}")
    with wave.open(wav_path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(struct.pack(f"<{len(samples)}h", *samples))

    if shutil.which("ffmpeg"):
        ogg_path = wav_path.replace(".wav", ".ogg")
        print("  Converting to OGG...")
        result = subprocess.run(
            ["ffmpeg", "-y", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "5", ogg_path],
            capture_output=True, text=True,
        )
        if result.returncode == 0:
            os.remove(wav_path)
            print(f"  OK: {ogg_path}")
        else:
            print(f"  WARNING: ffmpeg failed, keeping WAV: {wav_path}")
    else:
        print(f"  NOTE: ffmpeg not found -- output is WAV: {wav_path}")
        print("        WAV works fine with flame_audio.")


if __name__ == "__main__":
    print("Generating 30-second in-game background loop...\n")
    samples = synthesize()
    write_and_convert(samples)
    print("\nDone! Drop assets/audio/music/background.wav into your Flutter project.")
