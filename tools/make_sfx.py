#!/usr/bin/env python3
"""Generates Aetherhunt's sound effects as small WAV files (original work, no external assets).

Every sound is synthesized from scratch: sine/noise sources with envelopes, so the licence
register lists them as original. Run from the repo root:  python3 tools/make_sfx.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "audio"


def env(t, dur, attack=0.005, release=0.1):
    if t < attack:
        return t / attack
    if t > dur - release:
        return max(0.0, (dur - t) / release)
    return 1.0


def write(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    data = b"".join(struct.pack("<h", max(-32767, min(32767, int(s * 32767)))) for s in samples)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)
    print(f"{name}.wav  {len(samples) / RATE:.2f}s")


def tone(freq, dur, vol=0.5, decay=6.0, attack=0.005, slide=0.0):
    out = []
    phase = 0.0
    for i in range(int(RATE * dur)):
        t = i / RATE
        f = freq * (1.0 + slide * t)
        phase += 2 * math.pi * f / RATE
        v = math.sin(phase) * vol * env(t, dur, attack) * math.exp(-decay * t)
        out.append(v)
    return out


def noise(dur, vol=0.4, decay=18.0, lp=0.2, attack=0.002):
    out = []
    prev = 0.0
    rng = random.Random(hash(name_seed) & 0xFFFF)
    for i in range(int(RATE * dur)):
        t = i / RATE
        prev += lp * (rng.uniform(-1, 1) - prev)  # one-pole low pass: a whoosh, not hiss
        out.append(prev * vol * env(t, dur, attack) * math.exp(-decay * t))
    return out


def mix(*layers):
    n = max(len(l) for l in layers)
    return [sum(l[i] if i < len(l) else 0.0 for l in layers) for i in range(n)]


def concat(*clips):
    out = []
    for c in clips:
        out.extend(c)
    return out


name_seed = "swing"
write("swing", noise(0.18, vol=0.55, decay=9.0, lp=0.35))                      # sword whoosh
name_seed = "hit"
write("hit", mix(tone(150, 0.14, vol=0.7, decay=22.0, slide=-0.6), noise(0.05, vol=0.3, decay=40.0)))
name_seed = "break"
write("break", mix(noise(0.3, vol=0.6, decay=7.0, lp=0.5), tone(90, 0.3, vol=0.5, decay=9.0, slide=-0.4)))
name_seed = "perfect"
write("perfect", concat(tone(660, 0.09, vol=0.35, decay=8.0), tone(990, 0.14, vol=0.35, decay=8.0)))
name_seed = "hurt"
write("hurt", mix(tone(110, 0.22, vol=0.65, decay=12.0, slide=-0.5), noise(0.1, vol=0.25, decay=25.0)))
name_seed = "guard"
write("guard", mix(tone(320, 0.1, vol=0.4, decay=25.0), noise(0.06, vol=0.35, decay=45.0, lp=0.6)))
name_seed = "dodge"
write("dodge", noise(0.16, vol=0.4, decay=12.0, lp=0.5))
name_seed = "ult"
write("ult", mix(tone(70, 0.5, vol=0.8, decay=4.0, slide=-0.3), noise(0.35, vol=0.5, decay=6.0, lp=0.4),
                 tone(140, 0.4, vol=0.3, decay=8.0, slide=0.5)))
name_seed = "pickup"
write("pickup", concat(tone(520, 0.06, vol=0.3, decay=10.0), tone(780, 0.1, vol=0.3, decay=10.0)))
name_seed = "rare"
write("rare", concat(tone(523, 0.08, vol=0.32, decay=9.0), tone(659, 0.08, vol=0.32, decay=9.0),
                     tone(784, 0.08, vol=0.32, decay=9.0), tone(1047, 0.2, vol=0.34, decay=7.0)))
name_seed = "won"
write("won", concat(tone(392, 0.14, vol=0.4, decay=5.0), tone(523, 0.14, vol=0.4, decay=5.0),
                    tone(659, 0.16, vol=0.4, decay=5.0), tone(784, 0.4, vol=0.42, decay=4.0)))
name_seed = "lost"
write("lost", concat(tone(392, 0.2, vol=0.4, decay=5.0), tone(330, 0.2, vol=0.4, decay=5.0),
                     tone(262, 0.5, vol=0.42, decay=3.0)))
name_seed = "click"
write("click", noise(0.04, vol=0.35, decay=60.0, lp=0.8))
name_seed = "roar"
write("roar", mix(tone(85, 0.7, vol=0.75, decay=2.5, slide=-0.25), noise(0.55, vol=0.4, decay=4.0, lp=0.3)))


# --- ambience: a slow original forest loop (seamless: fade the ends into each other) ---

def ambience():
    rng = random.Random(41)
    dur = 16.0
    n = int(RATE * dur)
    out = [0.0] * n
    # wind: slow-filtered noise, swelling and fading
    prev = 0.0
    swell = 0.0
    for i in range(n):
        t = i / RATE
        prev += 0.02 * (rng.uniform(-1, 1) - prev)
        swell = 0.35 + 0.3 * math.sin(2 * math.pi * t / dur * 2 + 1.0)
        out[i] += prev * 0.16 * swell
    # birds: occasional short chirps at fixed, seeded times
    for start, f0, f1 in [(2.1, 2400, 2900), (6.4, 1900, 2500), (11.8, 2600, 3100), (14.2, 2100, 2600)]:
        for i in range(int(RATE * 0.22)):
            t = i / RATE
            idx = int(RATE * start) + i
            if idx >= n:
                break
            f = f0 + (f1 - f0) * (t / 0.22)
            out[idx] += math.sin(2 * math.pi * f * t) * 0.05 * math.sin(math.pi * t / 0.22)
    # crickets: a soft pulsing high tone bed
    for i in range(n):
        t = i / RATE
        pulse = 0.5 + 0.5 * math.sin(2 * math.pi * 5.0 * t)
        out[i] += math.sin(2 * math.pi * 4200 * t) * 0.012 * pulse
    # make it loop seamlessly: crossfade the last second into the first
    fade = int(RATE * 1.0)
    for i in range(fade):
        k = i / fade
        out[i] = out[i] * k + out[n - fade + i] * (1 - k)
    return out[: n - fade]


name_seed = "ambience"
write("ambience", ambience())


# --- music: a slow original pad loop (seamless), four chords, soft sine stack ---

def music():
    rng = random.Random(7)
    bpm = 60.0
    bar = 4.0  # seconds per chord
    chords = [(196.0, 246.9, 293.7), (174.6, 220.0, 261.6), (146.8, 220.0, 293.7), (164.8, 207.7, 246.9)]
    bars = 8
    n = int(RATE * bar * bars)
    out = [0.0] * n
    for b in range(bars):
        chord = chords[b % len(chords)]
        start = int(RATE * b * bar)
        for i in range(int(RATE * bar)):
            t = i / RATE
            k = i / (RATE * bar)
            swell = math.sin(math.pi * k)  # each chord breathes in and out
            v = 0.0
            for f in chord:
                v += math.sin(2 * math.pi * f * t) / 3.0
                v += math.sin(2 * math.pi * f * 2.001 * t) / 6.0  # a whisper of shimmer
            idx = start + i
            if idx < n:
                out[idx] += v * 0.09 * swell
    # make it loop seamlessly: crossfade the last second into the first
    fade = int(RATE * 1.0)
    for i in range(fade):
        k = i / fade
        out[i] = out[i] * k + out[n - fade + i] * (1 - k)
    return out[: n - fade]


name_seed = "music"
write("music", music())
