#!/usr/bin/env python3
"""
Mafioso — Calm, Warm, Pleasant Acoustic / Soft Noir Sound FX Synthesizer
Generates 8 balanced (-14dB peak) WAV files with soft ADSR attack/release,
warm low-pass filtering, gentle room ambience, and zero harsh transients.
"""

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 44100
OUTPUT_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "sounds")

# -14 dBFS linear amplitude (~0.20) for calm, pleasant, non-fatiguing mobile playback
TARGET_PEAK_DB = -14.0
TARGET_PEAK = 10.0 ** (TARGET_PEAK_DB / 20.0)


def clamp(x: float, lo: float = -1.0, hi: float = 1.0) -> float:
    return lo if x < lo else (hi if x > hi else x)


def smooth_adsr(
    t: float,
    attack: float,
    decay: float,
    sustain: float,
    release_start: float,
    duration: float,
) -> float:
    if t < 0.0 or t > duration:
        return 0.0
    if t < attack:
        # Cosine ease-in attack (zero click!)
        x = t / max(attack, 1e-6)
        return 0.5 * (1.0 - math.cos(math.pi * x))
    if t < attack + decay:
        x = (t - attack) / max(decay, 1e-6)
        return 1.0 - (1.0 - sustain) * x
    if t < release_start:
        return sustain
    rem = duration - release_start
    if rem <= 1e-6:
        return 0.0
    x = (t - release_start) / rem
    return sustain * (0.5 * (1.0 + math.cos(math.pi * x))) ** 1.3


def lowpass(samples: list[float], cutoff_hz: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / SAMPLE_RATE
    alpha = dt / (rc + dt)
    out = [0.0] * len(samples)
    y = 0.0
    for i, x in enumerate(samples):
        y = y + alpha * (x - y)
        out[i] = y
    return out


def highpass(samples: list[float], cutoff_hz: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / SAMPLE_RATE
    alpha = rc / (rc + dt)
    out = [0.0] * len(samples)
    y = 0.0
    prev_x = 0.0
    for i, x in enumerate(samples):
        y = alpha * (y + x - prev_x)
        prev_x = x
        out[i] = y
    return out


def soft_room_reverb(samples: list[float], wet: float = 0.22, decay: float = 0.36) -> list[float]:
    taps_ms = [24.0, 39.0, 58.0, 83.0]
    gains = [0.55, 0.44, 0.33, 0.22]
    tail = int(SAMPLE_RATE * 0.40)
    n = len(samples) + tail
    wet_buf = [0.0] * n
    for ms, g in zip(taps_ms, gains):
        delay = int(SAMPLE_RATE * ms / 1000.0)
        for i, s in enumerate(samples):
            idx = i + delay
            if idx < n:
                wet_buf[idx] += s * g
    fb = int(SAMPLE_RATE * 0.073)
    for i in range(fb, n):
        wet_buf[i] += wet_buf[i - fb] * decay
    wet_buf = lowpass(wet_buf, 2200.0)
    out = [0.0] * n
    for i in range(n):
        dry = samples[i] if i < len(samples) else 0.0
        out[i] = dry * (1.0 - wet * 0.35) + wet_buf[i] * wet
    return out


def save_wav(filename: str, samples: list[float], gain_mult: float = 1.0) -> None:
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = (TARGET_PEAK * gain_mult) / max(peak, 1e-6)
    # Apply gentle 5ms fade-in/out to guarantee zero pops
    fade = min(int(SAMPLE_RATE * 0.005), len(samples) // 4)
    path = os.path.join(OUTPUT_DIR, filename)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        buf = bytearray()
        for i, s in enumerate(samples):
            env = 1.0
            if i < fade:
                env = i / max(fade, 1)
            elif i >= len(samples) - fade:
                env = (len(samples) - 1 - i) / max(fade, 1)
            val = clamp(s * scale * env)
            buf.extend(struct.pack("<h", int(val * 32767)))
        wf.writeframes(buf)
    print(f"Generated {filename} ({len(samples)/SAMPLE_RATE:.2f}s)")


def synth_ui_tap() -> list[float]:
    """1) ui_tap.wav: Soft warm wooden marimba click."""
    dur = 0.09
    n = int(SAMPLE_RATE * dur)
    samples = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 48.0) * smooth_adsr(t, 0.003, 0.03, 0.1, 0.04, dur)
        # Warm marimba fundamental (520 Hz) + gentle octave overtone
        tone = (
            0.78 * math.sin(2.0 * math.pi * 520.0 * t)
            + 0.22 * math.sin(2.0 * math.pi * 1040.0 * t) * math.exp(-t * 70.0)
        )
        samples[i] = tone * env
    return lowpass(samples, 2400.0)


def synth_card_flip() -> list[float]:
    """2) card_flip.wav: Filtered soft breeze swish (gentle paper glide)."""
    rng = random.Random(202)
    dur = 0.32
    n = int(SAMPLE_RATE * dur)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    breeze = highpass(lowpass(noise, 1900.0), 420.0)
    samples = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-((t - 0.11) / 0.065) ** 2)
        soft_note = math.sin(2.0 * math.pi * (280.0 + 90.0 * t) * t) * math.exp(-((t - 0.14) / 0.05) ** 2) * 0.18
        samples[i] = breeze[i] * env * 0.65 + soft_note
    return soft_room_reverb(samples, wet=0.14, decay=0.20)


def synth_clue_reveal() -> list[float]:
    """3) clue_reveal.wav: Warm Minor-9th Electric Piano / Rhodes swell."""
    dur = 1.45
    n = int(SAMPLE_RATE * dur)
    samples = [0.0] * n
    # D minor 9th warm Rhodes voicing: D3, F3, A3, C4, E4
    chord = [
        (0.00, 146.83, 0.35),
        (0.04, 174.61, 0.30),
        (0.08, 220.00, 0.32),
        (0.12, 261.63, 0.28),
        (0.16, 329.63, 0.26),
    ]
    for i in range(n):
        t = i / SAMPLE_RATE
        val = 0.0
        for start, freq, amp in chord:
            if t >= start:
                lt = t - start
                env = smooth_adsr(lt, 0.06, 0.35, 0.42, 0.65, dur - start)
                # Rhodes bell-like sine + soft 2nd harmonic + gentle tremolo
                trem = 1.0 + 0.04 * math.sin(2.0 * math.pi * 4.2 * lt)
                rhodes = (
                    0.78 * math.sin(2.0 * math.pi * freq * lt)
                    + 0.16 * math.sin(2.0 * math.pi * freq * 2.0 * lt) * math.exp(-lt * 3.5)
                    + 0.06 * math.sin(2.0 * math.pi * freq * 3.0 * lt) * math.exp(-lt * 6.0)
                )
                val += rhodes * env * amp * trem
        samples[i] = val
    return soft_room_reverb(lowpass(samples, 2200.0), wet=0.28, decay=0.40)


def synth_timer_tick() -> list[float]:
    """4) timer_tick.wav: Very soft, muted mechanical watch escapement tick."""
    rng = random.Random(404)
    dur = 0.12
    n = int(SAMPLE_RATE * dur)
    noise = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 1400.0)
    samples = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        click = (
            math.sin(2.0 * math.pi * 780.0 * t) * 0.55
            + noise[i] * 0.30
        ) * math.exp(-t * 85.0) * smooth_adsr(t, 0.002, 0.02, 0.05, 0.03, dur)
        samples[i] = click
    return lowpass(samples, 1600.0)


def synth_vote_cast() -> list[float]:
    """5) vote_cast.wav: Low warm pop + soft thud."""
    dur = 0.24
    n = int(SAMPLE_RATE * dur)
    samples = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        # Warm downward pitch pop (220Hz -> 110Hz)
        f = 110.0 + 115.0 * math.exp(-t * 28.0)
        pop = math.sin(2.0 * math.pi * f * t) * math.exp(-t * 22.0) * smooth_adsr(t, 0.005, 0.06, 0.1, 0.10, dur)
        # Soft wood harmonic
        wood = math.sin(2.0 * math.pi * 330.0 * t) * math.exp(-t * 36.0) * 0.22
        samples[i] = pop + wood
    return soft_room_reverb(lowpass(samples, 1800.0), wet=0.14, decay=0.20)


def synth_jail_stamp() -> list[float]:
    """6) jail_stamp.wav: Soft deep authoritative ink stamp thump (zero harsh clang)."""
    rng = random.Random(606)
    dur = 0.45
    n = int(SAMPLE_RATE * dur)
    noise = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 750.0)
    samples = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        # Deep warm leather/rubber ink pad thump
        f_drop = 52.0 + 58.0 * math.exp(-t * 18.0)
        thump = math.sin(2.0 * math.pi * f_drop * t) * math.exp(-t * 11.5) * smooth_adsr(t, 0.006, 0.10, 0.25, 0.20, dur)
        pad = noise[i] * math.exp(-t * 32.0) * 0.35
        samples[i] = thump * 0.85 + pad
    return soft_room_reverb(lowpass(samples, 1100.0), wet=0.20, decay=0.28)


def synth_innocents_win() -> list[float]:
    """7) innocents_win.wav: Warm Ascending Jazz/Brass Major-7th Resolution."""
    dur = 2.40
    n = int(SAMPLE_RATE * dur)
    samples = [0.0] * n
    # Warm ascending Fmaj7 -> G6 -> Cmaj7/9 resolution
    notes = [
        (0.00, 0.55, 261.63, 0.30),  # C4
        (0.16, 0.55, 329.63, 0.32),  # E4
        (0.32, 0.60, 392.00, 0.34),  # G4
        (0.48, 1.75, 493.88, 0.36),  # B4 (lush Major 7th!)
        (0.48, 1.75, 523.25, 0.34),  # C5
        (0.48, 1.75, 329.63, 0.28),  # E4
        (0.48, 1.75, 130.81, 0.42),  # C3 warm bass
    ]
    for i in range(n):
        t = i / SAMPLE_RATE
        val = 0.0
        for start, ndur, freq, amp in notes:
            if start <= t <= start + ndur:
                lt = t - start
                env = smooth_adsr(lt, 0.05, 0.25, 0.58, ndur * 0.52, ndur)
                tone = (
                    0.72 * math.sin(2.0 * math.pi * freq * lt)
                    + 0.20 * math.sin(2.0 * math.pi * freq * 2.0 * lt)
                    + 0.08 * math.sin(2.0 * math.pi * freq * 3.0 * lt) * math.exp(-lt * 2.5)
                )
                val += tone * env * amp
        samples[i] = val
    return soft_room_reverb(lowpass(samples, 2400.0), wet=0.30, decay=0.42)


def synth_mafioso_win() -> list[float]:
    """8) mafioso_win.wav: Warm Low Cello/Bass Pizzicato Descending Motif."""
    dur = 2.35
    n = int(SAMPLE_RATE * dur)
    samples = [0.0] * n
    # Cunning, warm descending pizzicato bass: G3 -> F#3 -> Eb3 -> D3 + warm D2 cello sustain
    plucks = [
        (0.00, 0.48, 196.00, 0.42),  # G3
        (0.34, 0.48, 185.00, 0.42),  # F#3
        (0.68, 0.52, 155.56, 0.45),  # Eb3
        (1.04, 1.15, 146.83, 0.50),  # D3
        (1.04, 1.15, 73.42, 0.46),   # D2 warm bass anchor
    ]
    for i in range(n):
        t = i / SAMPLE_RATE
        val = 0.0
        for start, ndur, freq, amp in plucks:
            if start <= t <= start + ndur:
                lt = t - start
                env = smooth_adsr(lt, 0.018, 0.22, 0.35, ndur * 0.45, ndur) * math.exp(-lt * 2.2)
                tone = (
                    0.74 * math.sin(2.0 * math.pi * freq * lt)
                    + 0.20 * math.sin(2.0 * math.pi * freq * 2.0 * lt) * math.exp(-lt * 4.0)
                    + 0.06 * math.sin(2.0 * math.pi * freq * 3.0 * lt) * math.exp(-lt * 6.0)
                )
                val += tone * env * amp
        samples[i] = val
    return soft_room_reverb(lowpass(samples, 1300.0), wet=0.28, decay=0.40)


def main() -> None:
    save_wav("ui_tap.wav", synth_ui_tap(), gain_mult=0.75)
    save_wav("card_flip.wav", synth_card_flip(), gain_mult=0.85)
    save_wav("clue_reveal.wav", synth_clue_reveal(), gain_mult=1.0)
    save_wav("timer_tick.wav", synth_timer_tick(), gain_mult=0.65)
    save_wav("vote_cast.wav", synth_vote_cast(), gain_mult=0.90)
    save_wav("jail_stamp.wav", synth_jail_stamp(), gain_mult=1.0)
    save_wav("innocents_win.wav", synth_innocents_win(), gain_mult=1.05)
    save_wav("mafioso_win.wav", synth_mafioso_win(), gain_mult=1.05)
    print("All 8 calm Mafioso sounds generated at -14dB!")


if __name__ == "__main__":
    main()
