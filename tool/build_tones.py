"""Synthesises the five built-in tones, so the app ships no third-party audio.

Usage: python3 tool/build_tones.py   (needs ffmpeg)
"""
import math
import os
import random
import struct
import subprocess
import tempfile
import wave

RATE = 44100
LENGTH = 24  # seconds, below the 30 second limit of iOS alerts


def note(buffer, start, freq, length, volume, partials, attack=0.005, decay=3.0):
    first = int(start * RATE)
    for n in range(int(length * RATE)):
        if first + n >= len(buffer):
            break
        t = n / RATE
        envelope = min(1.0, t / attack) * math.exp(-decay * t) * min(1.0, (length - t) / 0.05)
        sample = 0.0
        for ratio, level, damping in partials:
            sample += level * math.exp(-damping * t) * math.sin(2 * math.pi * freq * ratio * t)
        buffer[first + n] += sample * envelope * volume


BELL = [(1, 1, 0), (2.0, .6, 1), (2.76, .35, 2), (5.4, .2, 4)]
SOFT = [(1, 1, 0), (2, .25, 1), (3, .08, 2)]
PLUCK = [(1, 1, 0), (2, .5, 2), (3, .3, 3), (4, .18, 5), (5, .1, 6)]
D = 293.66


def step(semitones, base=D):
    return base * 2 ** (semitones / 12)


def dawn_bells(b):
    for i in range(12):
        for k, s in enumerate([0, 4, 7, 12]):
            note(b, i * 2 + k * .25, step(s + 12), 1.9, .20 + .012 * i, BELL, decay=2.2)


def nour(b):
    tune = [0, 2, 4, 7, 9, 7, 4, 2]
    for i in range(48):
        note(b, i * .5, step(tune[i % 8] + 12), 1.4, .26, SOFT, attack=.02, decay=2.6)
        if i % 8 == 0:
            note(b, i * .5, step(-12 + (0 if i % 16 == 0 else 5)), 3.8, .22, SOFT, attack=.3, decay=.5)


def oud_hijaz(b):
    tune = [0, 1, 4, 5, 7, 5, 4, 1, 0, 4, 5, 7, 8, 7, 5, 4]
    for i in range(64):
        note(b, i * .375, step(tune[i % 16]), 1.1, .34, PLUCK, decay=3.4)
        if i % 4 == 0:
            note(b, i * .375, step(-12), 1.4, .24, PLUCK, decay=2.4)


def birds(b):
    rnd = random.Random(7)
    t = 0.2
    while t < LENGTH - 1:
        base = rnd.uniform(2100, 3400)
        for k in range(rnd.randint(3, 7)):
            first = int((t + k * .13) * RATE)
            phase = 0.0
            size = int(.09 * RATE)
            for n in range(size):
                x = n / size
                phase += 2 * math.pi * (base + 900 * math.sin(math.pi * x)) / RATE
                if first + n < len(b):
                    b[first + n] += .26 * math.sin(phase) * math.sin(math.pi * x) ** 2
        t += rnd.uniform(.7, 1.3)
    for i in range(6):
        note(b, i * 4, step(0), 3.9, .16, SOFT, attack=1.2, decay=.3)
        note(b, i * 4, step(7), 3.9, .12, SOFT, attack=1.5, decay=.3)


def classic(b):
    for i in range(24):
        for k in range(4):
            note(b, i + k * .14, 988 if k % 2 == 0 else 1319, .13, .16 + .010 * i, SOFT, decay=3)


for name, build in [("tone_dawn_bells", dawn_bells), ("tone_nour", nour), ("tone_oud_hijaz", oud_hijaz),
                    ("tone_birds", birds), ("tone_classic", classic)]:
    buffer = [0.0] * (RATE * LENGTH)
    build(buffer)
    # A light echo gives the dry synth some room.
    for delay, level in [(.11, .28), (.23, .16)]:
        shift = int(delay * RATE)
        for n in range(len(buffer) - 1, shift, -1):
            buffer[n] += buffer[n - shift] * level
    peak = max(abs(s) for s in buffer)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s / peak * 30000)) for s in buffer))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-b:a", "128k",
                    f"assets/sounds/{name}.mp3"], check=True)
    os.remove(path)
    print(name)
