"""Generate original ProgRPG cues: mono 44.1 kHz/16-bit PCM, no external samples.

Run from any directory with Python 3. Warm, band-limited pulse harmonics and a
short attack/release avoid harsh full-band square waves and waveform clicks.
"""
from pathlib import Path
import math
import struct
import wave

RATE = 44100
ROOT = Path(__file__).resolve().parents[1] / "android/app/src/main/res/raw"


def cue(name, notes, tail=.06):
    samples = []
    for midi, seconds in notes:
        frequency = 440 * 2 ** ((midi - 69) / 12)
        count = round(seconds * RATE)
        for i in range(count):
            t = i / RATE
            envelope = min(1, t / .008, (seconds - t) / .035)
            envelope *= math.exp(-1.7 * t / seconds)
            pulse = sum(math.sin(2 * math.pi * frequency * harmonic * t) / harmonic ** 1.7
                        for harmonic in (1, 3, 5, 7))
            samples.append(.36 * envelope * pulse)
    samples.extend([0.] * round(tail * RATE))
    assert max(abs(s) for s in samples) < 1
    with wave.open(str(ROOT / f"{name}.wav"), "wb") as output:
        output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        output.writeframes(b"".join(struct.pack("<h", round(s * 32767)) for s in samples))
    print(f"{name}: {len(samples) / RATE:.2f}s")


if __name__ == "__main__":
    cue("quest_complete", [(72, .11), (76, .11), (79, .20)])
    cue("focus_complete", [(67, .16), (72, .16), (76, .16), (84, .36)])
    cue("level_up", [(60, .11), (64, .11), (67, .11), (72, .11),
                     (76, .11), (79, .16), (84, .48)])
