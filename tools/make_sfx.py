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
