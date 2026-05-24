#!/usr/bin/env python3
"""Generate placeholder .wav SFX for the game (run once: py tools/generate_sfx.py)."""
from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 22050
OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx"


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(frames)


def envelope(t: float, duration: float, attack: float = 0.01, release: float = 0.04) -> float:
    a = min(1.0, t / attack) if attack > 0 else 1.0
    r = min(1.0, (duration - t) / release) if release > 0 else 1.0
    return max(0.0, min(a, r))


def sine_tone(freq: float, t: float) -> float:
    return math.sin(2.0 * math.pi * freq * t)


def noise(t: int) -> float:
    # Deterministic cheap noise from time index.
    x = math.sin(t * 12.9898) * 43758.5453
    return (x - math.floor(x)) * 2.0 - 1.0


def gen_cast_bolt() -> list[float]:
    duration = 0.09
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = envelope(t, duration, 0.004, 0.03)
        f = 620.0 + 280.0 * (t / duration)
        s = sine_tone(f, t) * 0.55 + sine_tone(f * 2.0, t) * 0.15
        out.append(s * env * 0.45)
    return out


def gen_cast_burst() -> list[float]:
    duration = 0.11
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = envelope(t, duration, 0.002, 0.05)
        f = 180.0 + 420.0 * (t / duration)
        s = sine_tone(f, t) * 0.5 + noise(i) * 0.25
        out.append(s * env * 0.5)
    return out


def gen_cast_well() -> list[float]:
    duration = 0.14
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = envelope(t, duration, 0.02, 0.06)
        f = 420.0 - 180.0 * (t / duration)
        s = sine_tone(f, t) * 0.45 + sine_tone(f * 0.5, t) * 0.25
        out.append(s * env * 0.42)
    return out


def gen_hit() -> list[float]:
    duration = 0.07
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = envelope(t, duration, 0.001, 0.025)
        f = 900.0 - 500.0 * (t / duration)
        s = sine_tone(f, t) * 0.35 + noise(i) * 0.4
        out.append(s * env * 0.55)
    return out


def gen_crit() -> list[float]:
    duration = 0.14
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = envelope(t, duration, 0.002, 0.05)
        f = 520.0 + 380.0 * (t / duration)
        s = sine_tone(f, t) * 0.4 + sine_tone(f * 1.5, t) * 0.25 + noise(i) * 0.2
        out.append(s * env * 0.55)
    return out


def gen_enemy_death() -> list[float]:
    duration = 0.22
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = envelope(t, duration, 0.005, 0.12)
        f = 220.0 - 140.0 * (t / duration)
        s = sine_tone(f, t) * 0.55 + noise(i) * 0.15
        out.append(s * env * 0.5)
    return out


def gen_room_clear() -> list[float]:
    notes = [440.0, 554.37, 659.25]
    gap = 0.09
    note_len = 0.11
    total = gap * (len(notes) - 1) + note_len
    n = int(SAMPLE_RATE * total)
    out = [0.0] * n
    for idx, freq in enumerate(notes):
        start = int(SAMPLE_RATE * gap * idx)
        length = int(SAMPLE_RATE * note_len)
        for j in range(length):
            i = start + j
            if i >= n:
                break
            t = j / SAMPLE_RATE
            env = envelope(t, note_len, 0.005, 0.04)
            out[i] += sine_tone(freq, t) * env * 0.38
    return out


def gen_reward_pick() -> list[float]:
    duration = 0.16
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = envelope(t, duration, 0.005, 0.05)
        f = 392.0 + 200.0 * (t / duration)
        s = sine_tone(f, t) * 0.5 + sine_tone(f * 2.0, t) * 0.12
        out.append(s * env * 0.42)
    return out


def gen_synergy_unlock() -> list[float]:
    notes = [330.0, 494.0, 659.25, 880.0]
    gap = 0.08
    note_len = 0.1
    total = gap * (len(notes) - 1) + note_len
    n = int(SAMPLE_RATE * total)
    out = [0.0] * n
    for idx, freq in enumerate(notes):
        start = int(SAMPLE_RATE * gap * idx)
        length = int(SAMPLE_RATE * note_len)
        for j in range(length):
            i = start + j
            if i >= n:
                break
            t = j / SAMPLE_RATE
            env = envelope(t, note_len, 0.004, 0.035)
            out[i] += sine_tone(freq, t) * env * 0.36
    return out


def main() -> None:
    clips = {
        "cast_bolt.wav": gen_cast_bolt,
        "cast_burst.wav": gen_cast_burst,
        "cast_well.wav": gen_cast_well,
        "hit.wav": gen_hit,
        "crit.wav": gen_crit,
        "enemy_death.wav": gen_enemy_death,
        "room_clear.wav": gen_room_clear,
        "reward_pick.wav": gen_reward_pick,
        "synergy_unlock.wav": gen_synergy_unlock,
    }
    for name, fn in clips.items():
        path = OUT_DIR / name
        write_wav(path, fn())
        print(f"Wrote {path}")


if __name__ == "__main__":
    main()
