"""Replace harsh motion cues with quiet, clean arcade-space one-shots.

The downloaded renders remain recoverable in 09_generated_light_source.
This script only rewrites active dash, rush and teleport WAV files.
"""
from pathlib import Path
import shutil
import wave

import numpy as np


ROOT = Path(__file__).resolve().parents[2]
ACTIVE = ROOT / "assets/audio/sfx/09_generated_light"
BACKUP = ROOT / "assets/audio/sfx/09_generated_light_source"
RATE = 48_000


def save(path: Path, stereo: np.ndarray) -> None:
    peak = float(np.max(np.abs(stereo))) or 1.0
    stereo = stereo * (0.045 / peak)
    with wave.open(str(path), "wb") as out:
        out.setnchannels(2)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((np.clip(stereo, -1, 1) * 32767).astype("<i2").tobytes())


def preserve(name: str) -> None:
    BACKUP.mkdir(exist_ok=True)
    source = ACTIVE / name
    backup = BACKUP / name
    if source.exists() and not backup.exists():
        shutil.copy2(source, backup)


def smooth_noise(rng: np.random.Generator, count: int, width: int) -> np.ndarray:
    noise = rng.normal(0.0, 1.0, count)
    kernel = np.ones(width) / width
    soft = np.convolve(noise, kernel, mode="same")
    broad = np.convolve(noise, np.ones(width * 7) / (width * 7), mode="same")
    return soft - broad * 0.72


def motion(kind: str, variant: int) -> np.ndarray:
    duration = 0.24 if kind == "enemy_dash" else 0.42
    n = int(RATE * duration)
    t = np.arange(n) / RATE
    u = t / duration
    rng = np.random.default_rng(8100 + variant + (100 if kind == "rush" else 0))
    air = smooth_noise(rng, n, 7)
    # One continuous upward sweep: no pulsing low-mid engine rhythm.
    f0 = 720.0 + variant * 35.0
    f1 = 1450.0 + variant * 80.0
    freq = f0 + (f1 - f0) * (u ** 1.35)
    phase = 2.0 * np.pi * np.cumsum(freq) / RATE
    tone = np.sin(phase) * 0.12 + np.sin(phase * 1.51 + 0.7) * 0.035
    envelope = (np.sin(np.pi * np.clip(u, 0.0, 1.0)) ** 1.45)
    if kind == "rush":
        envelope *= 0.72 + 0.28 * u
    mono = (air * 0.55 + tone) * envelope
    pan = np.linspace(-0.18, 0.18, n) * (-1.0 if variant % 2 else 1.0)
    return np.column_stack((mono * (1.0 - pan), mono * (1.0 + pan)))


def teleport() -> np.ndarray:
    duration = 0.46
    n = int(RATE * duration)
    t = np.arange(n) / RATE
    u = t / duration
    rng = np.random.default_rng(9042)
    air = smooth_noise(rng, n, 9)
    # Clean upward shimmer followed by a soft disappearance; no metallic scrape.
    freq = 520.0 + 1850.0 * (u ** 1.7)
    phase = 2.0 * np.pi * np.cumsum(freq) / RATE
    shimmer = np.sin(phase) * 0.16 + np.sin(phase * 2.01 + 0.4) * 0.035
    body = (air * 0.42 + shimmer) * (np.sin(np.pi * u) ** 1.7)
    tail = np.exp(-((u - 0.78) / 0.13) ** 2) * np.sin(2.0 * np.pi * 1760.0 * t) * 0.055
    mono = body + tail
    pan = 0.22 * np.sin(np.pi * u)
    return np.column_stack((mono * (1.0 - pan), mono * (1.0 + pan)))


for family in ("enemy_dash", "rush"):
    for index in range(1, 5):
        name = f"{family}_{index:02d}.wav"
        preserve(name)
        save(ACTIVE / name, motion(family, index))

preserve("teleport_01.wav")
save(ACTIVE / "teleport_01.wav", teleport())
print("replaced 4 dash, 4 rush and 1 teleport cues")
