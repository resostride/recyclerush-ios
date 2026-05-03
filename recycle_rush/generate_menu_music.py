"""
generate_menu_music.py
======================
Generates a clean 30-second looping menu background track for Recycle Rush.

Style: Bright tropical steel-drum melody over warm ukulele-like chords
       and a light walking bass. Cheerful, airy, eco-friendly feel.
       No pads, no drones, no hum.

Output: assets/audio/music/menu_background.wav

Usage:
  python generate_menu_music.py
"""

import math
import os
import shutil
import struct
import subprocess
import wave

SAMPLE_RATE = 44100
DURATION    = 30.0
FADE_IN     = 0.6
FADE_OUT    = 1.0

OUT_PATH = "assets/audio/music/menu_background.wav"


# -- Waveforms -----------------------------------------------------------------

def sine(freq, t, amp=1.0):
    return amp * math.sin(2 * math.pi * freq * t)

def clamp(v):
    return int(max(-1.0, min(1.0, v)) * 32767)


# -- Steel drum timbre ---------------------------------------------------------
# Steel drum = strong fundamental + ring-modulated harmonics
# Key partials (relative to fundamental): 1, 2, 3.5, 5.44 (empirical)

def steel_drum(freq, t, amp=1.0):
    v  = sine(freq,        t, 0.55)
    v += sine(freq * 2,    t, 0.20)
    v += sine(freq * 3.5,  t, 0.10)
    v += sine(freq * 5.44, t, 0.05)
    return v * amp


# -- Ukulele-like chord strum --------------------------------------------------
# Short decay, bright, plucked feel

def ukulele_note(freq, t, amp=1.0):
    v  = sine(freq,     t, 0.50)
    v += sine(freq * 2, t, 0.30)
    v += sine(freq * 3, t, 0.12)
    v += sine(freq * 4, t, 0.05)
    return v * amp


# -- Walking bass (warm, mid-range) -------------------------------------------

def bass_note(freq, t, amp=1.0):
    # Use freq * 2 to keep it mid-range (avoid rumble)
    f = freq * 2
    v  = sine(f,     t, 0.60)
    v += sine(f * 2, t, 0.25)
    v += sine(f * 3, t, 0.08)
    return v * amp


# -- Bell chime accent ---------------------------------------------------------

def bell(freq, t, amp=1.0):
    v  = sine(freq,        t, 0.50)
    v += sine(freq * 2.76, t, 0.30)  # bell inharmonic partial
    v += sine(freq * 5.40, t, 0.15)
    v += sine(freq * 8.93, t, 0.05)
    return v * amp


# -- ADSR & envelopes ----------------------------------------------------------

def adsr(t, dur, attack, decay, sustain, release):
    rel_start = max(0.0, dur - release)
    if t < attack:
        return t / attack
    elif t < attack + decay:
        return 1.0 - (1.0 - sustain) * (t - attack) / decay
    elif t < rel_start:
        return sustain
    else:
        rem = dur - t
        return max(0.0, sustain * rem / release if release > 0 else 0.0)

def pluck_env(t, rate=9.0):
    """Exponential decay — plucked string."""
    return math.exp(-rate * t)

def bell_env(t, rate=3.5):
    """Slower decay — bell ring."""
    return math.exp(-rate * t)


# -- Scale / song definition ---------------------------------------------------
# A major pentatonic: A4, B4, C#5, E5, F#5, A5
# (bright, tropical, happy)

A4  = 440.00
B4  = 493.88
Cs5 = 554.37  # C#5
E5  = 659.25
Fs5 = 739.99  # F#5
A5  = 880.00
E4  = 329.63
Fs4 = 369.99  # F#4
A3  = 220.00  # for bass roots

REST = 0.0

BPM  = 95
BEAT = 60.0 / BPM   # ~0.632 s

# Steel drum melody: (freq, beats)
# 30 s / 0.632 = ~47.5 beats. Use 48 beats.
MELODY = [
    # Bar 1
    (E5,  1), (Cs5, 1), (A4,  1), (B4,  1),
    # Bar 2
    (Cs5, 2), (E5,  2),
    # Bar 3
    (Fs5, 1), (E5,  1), (Cs5, 1), (A4,  1),
    # Bar 4
    (B4,  2), (A4,  2),
    # Bar 5
    (A5,  1), (Fs5, 1), (E5,  1), (Cs5, 1),
    # Bar 6
    (E5,  2), (Fs5, 2),
    # Bar 7
    (Cs5, 1), (B4,  1), (A4,  1), (B4,  1),
    # Bar 8
    (Cs5, 1), (E5,  1), (A4,  2),
    # Bar 9
    (E5,  1), (Fs5, 1), (E5,  1), (Cs5, 1),
    # Bar 10
    (B4,  2), (Cs5, 2),
    # Bar 11
    (A4,  1), (B4,  1), (Cs5, 1), (E5,  1),
    # Bar 12 — hold to loop
    (Fs5, 2), (A4,  2),
]

# Ukulele chord voicings (played as brief strum every 2 beats)
# (beat_start, [freqs])
# A major: A4, C#5, E5
# D major: D4=293.66, F#4, A4
# E major: E4, G#4=415.30, B4
# F#min:   F#4, A4, C#5
D4  = 293.66
Gs4 = 415.30  # G#4

CHORD_HITS = []
chord_cycle = [
    [A4, Cs5, E5],   # A major
    [A4, Cs5, E5],
    [D4, Fs4, A4],   # D major
    [D4, Fs4, A4],
    [E4, Gs4, B4],   # E major
    [E4, Gs4, B4],
    [Fs4, A4, Cs5],  # F#m
    [Fs4, A4, Cs5],
    [A4, Cs5, E5],
    [A4, Cs5, E5],
    [D4, Fs4, A4],
    [D4, Fs4, A4],
]
for idx in range(24):  # every 2 beats = 24 hits over 48 beats
    beat = idx * 2
    if beat * BEAT < DURATION:
        CHORD_HITS.append((beat, chord_cycle[idx % len(chord_cycle)]))

# Walking bass — one note per beat, alternates root and fifth
BASS_ROOT = [
    # beats 0-7: A
    220.00, 220.00, 220.00, 220.00, 220.00, 220.00, 220.00, 220.00,
    # beats 8-15: D
    146.83, 146.83, 146.83, 146.83, 146.83, 146.83, 146.83, 146.83,
    # beats 16-23: E
    164.81, 164.81, 164.81, 164.81, 164.81, 164.81, 164.81, 164.81,
    # beats 24-31: F#
    185.00, 185.00, 185.00, 185.00, 185.00, 185.00, 185.00, 185.00,
    # beats 32-39: A
    220.00, 220.00, 220.00, 220.00, 220.00, 220.00, 220.00, 220.00,
    # beats 40-47: D + A
    146.83, 146.83, 146.83, 146.83, 220.00, 220.00, 220.00, 220.00,
]

# Bell accents on beat 1 of each bar (every 4 beats)
BELL_HITS = [(b, E5) for b in range(0, 48, 4)]


# -- Event builders ------------------------------------------------------------

def build_melody_events():
    events = []
    t = 0.0
    for freq, beats in MELODY:
        dur = beats * BEAT
        if freq > 0:
            events.append((t, freq, dur * 0.82))
        t += dur
    return events

def build_chord_events():
    events = []
    for beat, freqs in CHORD_HITS:
        t = beat * BEAT
        if t < DURATION:
            events.append((t, freqs, BEAT * 0.60))
    return events

def build_bass_events():
    events = []
    for beat, freq in enumerate(BASS_ROOT):
        t = beat * BEAT
        if t < DURATION:
            events.append((t, freq, BEAT * 0.75))
    return events

def build_bell_events():
    events = []
    for beat, freq in BELL_HITS:
        t = beat * BEAT
        if t < DURATION:
            events.append((t, freq, BEAT * 1.5))
    return events


# -- Synthesis -----------------------------------------------------------------

def synthesize():
    n      = int(SAMPLE_RATE * DURATION)
    buffer = [0.0] * n

    melody_events = build_melody_events()
    chord_events  = build_chord_events()
    bass_events   = build_bass_events()
    bell_events   = build_bell_events()

    print("  Synthesizing steel drum melody...")
    for start, freq, dur in melody_events:
        i_start = int(start * SAMPLE_RATE)
        i_end   = min(n, i_start + int(dur * SAMPLE_RATE))
        for i in range(i_start, i_end):
            t   = (i - i_start) / SAMPLE_RATE
            env = pluck_env(t, rate=5.0) * adsr(t, dur,
                  attack=0.008, decay=0.15, sustain=0.50, release=0.18)
            buffer[i] += steel_drum(freq, t, 0.42) * env

    print("  Synthesizing ukulele chords...")
    for start, freqs, dur in chord_events:
        i_start = int(start * SAMPLE_RATE)
        i_end   = min(n, i_start + int(dur * SAMPLE_RATE))
        for i in range(i_start, i_end):
            t   = (i - i_start) / SAMPLE_RATE
            env = pluck_env(t, rate=7.0)
            for fi, freq in enumerate(freqs):
                # Slight strum delay per string (2 ms each)
                strum_t = max(0.0, t - fi * 0.002)
                strum_env = pluck_env(strum_t, rate=7.0)
                buffer[i] += ukulele_note(freq, strum_t, 0.10) * strum_env

    print("  Synthesizing walking bass...")
    for start, freq, dur in bass_events:
        i_start = int(start * SAMPLE_RATE)
        i_end   = min(n, i_start + int(dur * SAMPLE_RATE))
        for i in range(i_start, i_end):
            t   = (i - i_start) / SAMPLE_RATE
            env = pluck_env(t, rate=6.0)
            buffer[i] += bass_note(freq, t, 0.18) * env

    print("  Synthesizing bell accents...")
    for start, freq, dur in bell_events:
        i_start = int(start * SAMPLE_RATE)
        i_end   = min(n, i_start + int(dur * SAMPLE_RATE))
        for i in range(i_start, i_end):
            t   = (i - i_start) / SAMPLE_RATE
            env = bell_env(t, rate=3.0)
            buffer[i] += bell(freq, t, 0.12) * env

    # High-pass filter — removes any DC / sub-bass below 150 Hz
    print("  Applying high-pass filter...")
    cutoff = 150.0
    rc     = 1.0 / (2 * math.pi * cutoff)
    dt_s   = 1.0 / SAMPLE_RATE
    alpha  = rc / (rc + dt_s)
    out    = [0.0] * n
    prev_x = buffer[0]
    prev_y = 0.0
    for i in range(n):
        y       = alpha * (prev_y + buffer[i] - prev_x)
        prev_x  = buffer[i]
        prev_y  = y
        out[i]  = y
    buffer = out

    # Fade in / out for seamless loop
    print("  Applying fade in/out...")
    fi = int(FADE_IN  * SAMPLE_RATE)
    fo = int(FADE_OUT * SAMPLE_RATE)
    for i in range(fi):
        buffer[i] *= i / fi
    for i in range(fo):
        buffer[n - fo + i] *= 1.0 - i / fo

    # Normalize to 82% headroom
    peak = max(abs(v) for v in buffer)
    if peak > 0:
        scale  = 0.82 / peak
        buffer = [v * scale for v in buffer]

    return [clamp(v) for v in buffer]


# -- File output ---------------------------------------------------------------

def write_wav(samples):
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    print(f"  Writing: {OUT_PATH}")
    with wave.open(OUT_PATH, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(struct.pack(f"<{len(samples)}h", *samples))

    if shutil.which("ffmpeg"):
        ogg = OUT_PATH.replace(".wav", ".ogg")
        print("  Converting to OGG via ffmpeg...")
        r = subprocess.run(
            ["ffmpeg", "-y", "-i", OUT_PATH, "-c:a", "libvorbis", "-q:a", "5", ogg],
            capture_output=True, text=True,
        )
        if r.returncode == 0:
            os.remove(OUT_PATH)
            print(f"  OK: {ogg}")
        else:
            print(f"  ffmpeg failed, keeping WAV.")
    else:
        print("  NOTE: ffmpeg not found -- WAV output is fine for flame_audio.")


if __name__ == "__main__":
    print("Generating menu background (steel drum + ukulele + bass + bells)...\n")
    samples = synthesize()
    write_wav(samples)
    print("\nDone!")
