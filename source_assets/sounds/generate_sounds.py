#!/usr/bin/env python3
"""Generates the cues and music of docs/services/audio.md#recipes.

Usage: python3 generate_sounds.py <repository root>
Writes shared/sounds/<cue>.wav (16 bit, 44,100 Hz, mono, peak -9 dBFS) and
shared/music/<track>.ogg (Ogg Vorbis about 96 kbit/s through ffmpeg, peak -12 dBFS
before encoding). Deterministic: the same script gives the same WAV files.
"""
import math
import os
import struct
import subprocess
import sys
import tempfile
import wave

RATE = 44_100
CUE_PEAK = 10 ** (-9 / 20)
MUSIC_PEAK = 10 ** (-12 / 20)
EDGE_SECONDS = 0.005
NOTE_EDGE_SECONDS = 0.002

CUES = {
    "ui_press": ("pulse", [(660, 40)]),
    "ui_step": ("pulse", [(880, 40)]),
    "ui_back": ("pulse", [(660, 30), (440, 30)]),
    "ui_error": ("triangle", [(220, 70), (165, 80)]),
    "run_start": ("pulse", [(440, 80), (554, 80), (659, 80), (880, 160)]),
    "run_pause": ("pulse", [(659, 80), (440, 120)]),
    "count_step": ("pulse", [(523, 100)]),
    "run_over": ("triangle", [(659, 160), (523, 160), (440, 160), (330, 320)]),
    "new_record": ("pulse", [(659, 100), (784, 100), (988, 100), (1319, 300)]),
    "good": ("pulse", [(784, 50), (1047, 70)]),
    "bad": ("triangle", [(196, 160)]),
    "level_up": ("pulse", [(523, 80), (659, 80), (784, 80)]),
    "warning": ("pulse", [(392, 90), (0, 30), (392, 90)]),
}

PITCH = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "Bb": 10, "B": 11}
# Chord: root, minor or major.
LIBRARY = {
    "tempo": 96,
    "chords": [("A", 3), ("F", 4), ("C", 4), ("G", 4)] * 2
    + [("F", 4), ("G", 4), ("A", 3), ("A", 3)] * 2,
}
GAME = {
    "tempo": 120,
    "chords": [("D", 3), ("Bb", 4), ("C", 4), ("D", 3)] * 2
    + [("G", 3), ("A", 3), ("Bb", 4), ("C", 4)] * 2,
}


def frequency(name, octave, semitones=0):
    midi = 12 * (octave + 1) + PITCH[name] + semitones
    return 440.0 * 2 ** ((midi - 69) / 12)


def wave_value(kind, phase):
    if kind == "pulse":
        return 1.0 if phase % 1.0 < 0.25 else -1.0
    position = phase % 1.0
    return 4 * position - 1 if position < 0.5 else 3 - 4 * position


def note(kind, hz, seconds, amplitude=1.0, edge=0.0):
    """One note; the phase starts at 0 and the level falls linearly to 30 %."""
    count = int(round(seconds * RATE))
    samples = []
    for i in range(count):
        if hz == 0:
            samples.append(0.0)
            continue
        level = amplitude * (1.0 - 0.7 * i / max(count - 1, 1))
        if edge:
            ramp = int(edge * RATE)
            level *= min(1.0, (i + 1) / ramp, (count - i) / ramp)
        samples.append(level * wave_value(kind, hz * i / RATE))
    return samples


def scale(samples, peak):
    top = max(abs(s) for s in samples) or 1.0
    return [s * peak / top for s in samples]


def edges(samples):
    ramp = int(EDGE_SECONDS * RATE)
    count = len(samples)
    return [s * min(1.0, (i + 1) / ramp, (count - i) / ramp) for i, s in enumerate(samples)]


def write_wav(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(round(s * 32767))) for s in samples))


def cue(kind, notes):
    samples = []
    for hz, ms in notes:
        samples += note(kind, hz, ms / 1000)
    return scale(edges(samples), CUE_PEAK)


def music(spec, game):
    beat = 60.0 / spec["tempo"]
    bar = 4 * beat
    total = int(round(len(spec["chords"]) * bar * RATE))
    mix = [0.0] * total

    def add(start, samples):
        first = int(round(start * RATE))
        for i, s in enumerate(samples):
            if first + i < total:
                mix[first + i] += s

    for index, (root, third) in enumerate(spec["chords"]):
        start = index * bar
        bass = frequency(root, 2)
        if game:
            for step in range(8):
                add(start + step * beat / 2, note("triangle", bass, beat / 4, 1.0, NOTE_EDGE_SECONDS))
        else:
            for beat_index in (0, 2):
                add(start + beat_index * beat, note("triangle", bass, beat, 1.0, NOTE_EDGE_SECONDS))
        tones = {1: 0, 3: third, 5: 7, 8: 12}
        if game:
            if index in (0, 1, 8, 9):
                continue
            pattern = [1, 5, 8, 5, 3, 5, 8, 5] * 2
            length = beat / 4
        else:
            pattern = [1, 3, 5, 3, 8, 5, 3, 5] if index < 8 else [8, 5, 3, 5, 1, 3, 5, 3]
            length = beat / 2
        for step, tone in enumerate(pattern):
            hz = frequency(root, 4, tones[tone])
            add(start + step * length, note("pulse", hz, length, 0.5, NOTE_EDGE_SECONDS))
    return scale(mix, MUSIC_PEAK)


# Sounds of one game, in games/<id>/sounds/ (docs/games/*.md, section Sound).
GAME_CUES = {
    "reflex_grid": {"empty": ("pulse", [(262, 50)])},
    "memory_grid": {"flip": ("pulse", [(523, 30)])},
    "pixel_runner": {
        "jump": ("pulse", [(330, 30), (440, 30)]),
        "drop": ("pulse", [(440, 30), (294, 30)]),
    },
    "number_merge": {"seven": ("pulse", [(784, 60), (1047, 60), (1319, 120)])},
    "kite_gates": {"flap": ("pulse", [(659, 25)])},
    "fuel_lane": {"steer": ("pulse", [(392, 20)])},
    "double_slide": {
        "slide": ("pulse", [(330, 25)]),
        "merge": ("pulse", [(440, 25), (554, 25)]),
    },
}


def main(root):
    for game, cues in GAME_CUES.items():
        folder = os.path.join(root, "games", game, "sounds")
        os.makedirs(folder, exist_ok=True)
        for name, (kind, notes) in cues.items():
            write_wav(os.path.join(folder, name + ".wav"), cue(kind, notes))
    sounds = os.path.join(root, "shared", "sounds")
    tracks = os.path.join(root, "shared", "music")
    os.makedirs(sounds, exist_ok=True)
    os.makedirs(tracks, exist_ok=True)
    for name, (kind, notes) in CUES.items():
        write_wav(os.path.join(sounds, name + ".wav"), cue(kind, notes))
    for name, spec, game in (("library_theme", LIBRARY, False), ("game_theme", GAME, True)):
        with tempfile.TemporaryDirectory() as tmp:
            source = os.path.join(tmp, name + ".wav")
            write_wav(source, music(spec, game))
            subprocess.run(
                ["ffmpeg", "-v", "error", "-y", "-i", source, "-c:a", "libvorbis", "-b:a", "96k",
                 "-map_metadata", "-1", "-fflags", "+bitexact", os.path.join(tracks, name + ".ogg")],
                check=True,
            )


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
