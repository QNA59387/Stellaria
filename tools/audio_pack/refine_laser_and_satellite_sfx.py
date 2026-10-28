"""Create clean, lightweight laser and satellite feedback from the current pack.

The laser is rebuilt as one continuous electrical hum (no repeated syllabic
bursts).  Shield/satellite feedback is reduced to a short glass-metal tick so
orbiting plates do not sound like an explosion on every bullet.
"""

from pathlib import Path
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/audio/sfx/09_generated_light"
RATE = 48_000


def read(name: str) -> np.ndarray:
    with wave.open(str(SRC / name), "rb") as f:
        channels, width, rate, frames = f.getnchannels(), f.getsampwidth(), f.getframerate(), f.getnframes()
        if width != 2:
            raise ValueError(f"{name}: expected 16-bit PCM")
        x = np.frombuffer(f.readframes(frames), dtype="<i2").astype(np.float64) / 32768.0
        if channels > 1:
            x = x.reshape(-1, channels).mean(axis=1)
        if rate != RATE:
            old = np.linspace(0.0, 1.0, len(x), endpoint=False)
            new = np.linspace(0.0, 1.0, int(len(x) * RATE / rate), endpoint=False)
            x = np.interp(new, old, x)
        return x


def write(name: str, x: np.ndarray, peak: float) -> None:
    x = np.nan_to_num(x)
    current = float(np.max(np.abs(x))) if len(x) else 1.0
    if current > 0:
        x *= peak / current
    pcm = np.clip(x, -1.0, 1.0)
    with wave.open(str(SRC / name), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((pcm * 32767.0).astype("<i2").tobytes())


def smooth(x: np.ndarray, samples: int) -> np.ndarray:
    return np.convolve(x, np.ones(samples) / samples, mode="same")


def laser() -> np.ndarray:
    duration = 0.72
    t = np.arange(int(RATE * duration)) / RATE
    source = read("laser_01.wav")
    texture = np.resize(source, len(t))
    texture = texture - smooth(texture, 41)
    # Stable electrical body with slow pitch drift; no amplitude chopping.
    phase = 2.0 * np.pi * (178.0 * t + 7.0 * np.sin(2.0 * np.pi * 2.1 * t))
    body = np.sin(phase) + 0.36 * np.sin(phase * 2.01 + 0.4) + 0.16 * np.sin(phase * 3.98)
    shimmer = texture * (0.22 + 0.08 * np.sin(2.0 * np.pi * 5.3 * t))
    env = np.ones_like(t)
    attack, release = int(0.018 * RATE), int(0.045 * RATE)
    env[:attack] = np.sin(np.linspace(0, np.pi / 2, attack)) ** 2
    env[-release:] = np.cos(np.linspace(0, np.pi / 2, release)) ** 2
    return (0.72 * body + shimmer) * env


def tick(source_name: str, duration: float, bright: bool) -> np.ndarray:
    n = int(RATE * duration)
    t = np.arange(n) / RATE
    source = read(source_name)
    source = np.resize(source, n)
    high = source - smooth(source, 63)
    tone = np.sin(2 * np.pi * (1320.0 if bright else 910.0) * t) * np.exp(-t * 34.0)
    click = np.sin(2 * np.pi * 2600.0 * t) * np.exp(-t * 85.0)
    env = np.exp(-t * (28.0 if bright else 22.0))
    return (0.32 * high + 0.50 * tone + 0.18 * click) * env


write("laser_refined_01.wav", laser(), 0.30)
write("shield_hit_refined_01.wav", tick("shield_hit_01.wav", 0.115, False), 0.28)
write("crystal_break_refined_01.wav", tick("shield_break_01.wav", 0.175, True), 0.34)
print("wrote laser_refined_01.wav, shield_hit_refined_01.wav, crystal_break_refined_01.wav")
