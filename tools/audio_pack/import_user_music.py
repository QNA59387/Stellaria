"""Prepare the four user-selected Stable Audio tracks for synchronized looping.

All sources are 132 BPM / 4/4.  The generator leaves a fade at the end, so we
keep the first 48 bars and overlap one complete bar with the opening bar.  The
result is 47 bars (the same exact sample count for every track), which keeps
phase changes locked while removing the generated silent tail.
"""

from __future__ import annotations

import hashlib
import math
import sys
import wave
from pathlib import Path

import numpy as np


BPM = 132.0
BEATS_PER_BAR = 4
SOURCE_BARS = 48
CROSSFADE_BARS = 1
TARGET_PEAK_DB = -2.0


def read_wav(path: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(path), "rb") as wav:
        if wav.getsampwidth() != 2:
            raise ValueError(f"{path.name}: expected PCM16 WAV")
        channels = wav.getnchannels()
        rate = wav.getframerate()
        samples = np.frombuffer(wav.readframes(wav.getnframes()), dtype="<i2")
    return samples.reshape(-1, channels).astype(np.float64) / 32768.0, rate


def make_loop(samples: np.ndarray, rate: int) -> np.ndarray:
    samples_per_bar = round(rate * 60.0 / BPM * BEATS_PER_BAR)
    cut = samples_per_bar * SOURCE_BARS
    overlap = samples_per_bar * CROSSFADE_BARS
    if len(samples) < cut:
        raise ValueError(f"source is {len(samples)} samples; need at least {cut}")

    opening = samples[:overlap]
    ending = samples[cut - overlap : cut]
    angle = np.linspace(0.0, math.pi * 0.5, overlap, endpoint=False)[:, None]
    blend = ending * np.cos(angle) + opening * np.sin(angle)
    loop = np.concatenate((samples[overlap : cut - overlap], blend), axis=0)

    peak = float(np.max(np.abs(loop)))
    target = 10.0 ** (TARGET_PEAK_DB / 20.0)
    if peak > 0.0:
        loop *= target / peak
    return np.clip(loop, -1.0, 1.0)


def write_wav(path: Path, samples: np.ndarray, rate: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.rint(samples * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(samples.shape[1])
        wav.setsampwidth(2)
        wav.setframerate(rate)
        wav.writeframes(pcm.tobytes())


def main(argv: list[str]) -> int:
    if len(argv) != 9:
        print("usage: import_user_music.py SRC DST [SRC DST] x4", file=sys.stderr)
        return 2
    rates: set[int] = set()
    lengths: set[int] = set()
    for source_raw, target_raw in zip(argv[1::2], argv[2::2]):
        source = Path(source_raw)
        target = Path(target_raw)
        samples, rate = read_wav(source)
        loop = make_loop(samples, rate)
        write_wav(target, loop, rate)
        rates.add(rate)
        lengths.add(len(loop))
        digest = hashlib.sha256(target.read_bytes()).hexdigest()[:12]
        print(f"{target.name}: {len(loop) / rate:.3f}s, {rate} Hz, sha256 {digest}")
    if len(rates) != 1 or len(lengths) != 1:
        raise RuntimeError("prepared tracks are not sample-aligned")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
