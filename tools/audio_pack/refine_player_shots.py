"""Make player shots clean and just below the critical-hit cue in loudness."""
from pathlib import Path
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/audio/sfx/01_무기"
TARGET = ROOT / "assets/audio/sfx/09_generated_light"


def read(path: Path):
    with wave.open(str(path), "rb") as f:
        channels, rate = f.getnchannels(), f.getframerate()
        data = np.frombuffer(f.readframes(f.getnframes()), dtype="<i2").astype(np.float64)
    return data.reshape(-1, channels) / 32768.0, rate


def write(path: Path, data: np.ndarray, rate: int):
    with wave.open(str(path), "wb") as f:
        f.setnchannels(data.shape[1]); f.setsampwidth(2); f.setframerate(rate)
        f.writeframes((np.clip(data, -1, 1) * 32767).astype("<i2").tobytes())


for index in range(1, 4):
    data, rate = read(SOURCE / f"shoot_{index:02d}.wav")
    data -= np.mean(data, axis=0, keepdims=True)
    data = np.column_stack([np.convolve(data[:, c], np.ones(3) / 3.0, mode="same") for c in range(data.shape[1])])
    attack = min(len(data), int(rate * 0.002))
    release = min(len(data), int(rate * 0.010))
    if attack > 1: data[:attack] *= np.linspace(0.0, 1.0, attack)[:, None]
    if release > 1: data[-release:] *= np.linspace(1.0, 0.0, release)[:, None]
    peak = float(np.max(np.abs(data))) or 1.0
    data *= 0.080 / peak  # crit is ~0.0925 before the shared bus headroom
    write(TARGET / f"shoot_refined_{index:02d}.wav", data, rate)

print("wrote 3 clean player-shot variants")
