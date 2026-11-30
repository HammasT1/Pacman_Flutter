"""Generates every sound in assets/audio from scratch. No samples are used.

Run from the project folder: python3 tool/generate_sounds.py
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUTPUT = Path(__file__).resolve().parent.parent / "assets" / "audio"


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def midi(note):
    return 440 * 2 ** ((note - 69) / 12)


def add_tone(track, start, length, freq, volume, decay, overtone=0.2, wrap=False):
    """Adds a plucked tone. With wrap, its tail continues at the loop start."""
    first = int(start * RATE)
    count = int(length * RATE)
    for i in range(count):
        position = first + i
        if position >= len(track):
            if not wrap:
                break
            position %= len(track)
        t = i / RATE
        # Short fades at both ends prevent clicks.
        envelope = min(1, t / 0.004, (count - i) / (RATE * 0.01)) * math.exp(-decay * t)
        wave_value = math.sin(2 * math.pi * freq * t)
        wave_value += overtone * math.sin(4 * math.pi * freq * t)
        track[position] += volume * envelope * wave_value


def save(name, track, peak):
    loudest = max(abs(value) for value in track)
    data = b"".join(struct.pack("<h", int(v / loudest * peak * 32767)) for v in track)
    with wave.open(str(OUTPUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data)


def dot():
    track = silence(0.06)
    add_tone(track, 0, 0.06, midi(86), 1, 55, overtone=0.1)
    save("dot", track, 0.25)


def power():
    track = silence(0.7)
    for i, note in enumerate((50, 57, 64, 69, 76)):
        add_tone(track, i * 0.035, 0.5, midi(note), 1, 5, overtone=0.4)
    save("power", track, 0.6)


def catch_enemy():
    track = silence(0.35)
    # Uneven frequency ratios give a metallic ping.
    for ratio, volume in ((1, 1), (2.76, 0.5), (5.4, 0.25)):
        add_tone(track, 0, 0.35, 620 * ratio, volume, 14, overtone=0)
    save("catch", track, 0.6)


def hit():
    track = silence(0.4)
    noise = random.Random(7)
    level = 0.0
    for i in range(len(track)):
        t = i / RATE
        level += 0.2 * (noise.uniform(-1, 1) - level)
        track[i] = level * math.exp(-14 * t)
    add_tone(track, 0, 0.4, 65, 0.8, 9, overtone=0.5)
    save("hit", track, 0.8)


def level_complete():
    track = silence(1.4)
    for start, notes in ((0, (62, 69)), (0.16, (67, 74)), (0.32, (69, 76, 81))):
        for note in notes:
            add_tone(track, start, 1.0, midi(note), 1, 3.5)
    save("level_complete", track, 0.6)


def game_over():
    track = silence(1.8)
    for start, notes in ((0, (50, 57, 60)), (0.55, (46, 53, 57))):
        for note in notes:
            add_tone(track, start, 1.2, midi(note), 1, 2.5, overtone=0.4)
    save("game_over", track, 0.6)


def music():
    """A 16-second loop: eight bars at 120 beats per minute."""
    track = silence(16)
    chords = (
        (50, 57, 60, 64, 65), (46, 53, 57, 60, 62),
        (53, 55, 60, 64, 69), (48, 55, 57, 62, 64),
        (50, 57, 60, 65, 69), (43, 50, 58, 60, 65),
        (46, 53, 60, 62, 69), (45, 52, 55, 62, 64),
    )
    pattern = (0, 3, 1, 4, 2, 4, 1, 3)
    for bar, chord in enumerate(chords):
        for step, index in enumerate(pattern):
            start = bar * 2 + step * 0.25
            add_tone(track, start, 0.9, midi(chord[index] + 12), 0.35, 5, wrap=True)
        for beat in (0, 0.75, 1.5):
            add_tone(track, bar * 2 + beat, 0.6, midi(chord[0] - 12), 0.7, 5, 0.5, wrap=True)
    save("music", track, 0.5)


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for generate in (dot, power, catch_enemy, hit, level_complete, game_over, music):
        generate()
