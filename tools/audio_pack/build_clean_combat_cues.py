"""Build the restrained combat cues requested for the second production pass."""
from pathlib import Path
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/audio/sfx/09_generated_light"
RATE = 48_000


def save(name: str, mono: np.ndarray, peak: float) -> None:
    mono = mono - np.mean(mono)
    mono *= peak / max(1e-9, float(np.max(np.abs(mono))))
    stereo = np.column_stack((mono * 0.98, mono))
    with wave.open(str(OUT / name), "wb") as target:
        target.setnchannels(2); target.setsampwidth(2); target.setframerate(RATE)
        target.writeframes((np.clip(stereo, -1, 1) * 32767).astype("<i2").tobytes())


def pulse(duration: float, start: float, end: float, seed: int, body: float = 0.16) -> np.ndarray:
    n = round(RATE * duration); t = np.arange(n) / RATE; u = t / duration
    frequency = start + (end - start) * u
    phase = 2 * np.pi * np.cumsum(frequency) / RATE
    rng = np.random.default_rng(seed)
    noise = np.convolve(rng.normal(0, 1, n), np.ones(9) / 9, mode="same")
    envelope = np.sin(np.pi * u) ** 1.35 * np.exp(-u * 1.2)
    return (np.sin(phase) * body + np.sin(phase * 2.01) * 0.025 + noise * 0.10) * envelope


save("enemy_single_clean_01.wav", pulse(.105, 760, 520, 11), .040)
save("enemy_rapid_clean_01.wav", pulse(.072, 980, 690, 12, .12), .032)
scatter = sum(pulse(.115, 620 + i * 70, 390 + i * 35, 20 + i, .07) for i in range(3))
save("enemy_scatter_clean_01.wav", scatter, .038)
save("pulse_core_clean_01.wav", pulse(.16, 430, 720, 31, .12), .040)

# Short overlapping air bursts read as continuous flame without a loud low-frequency engine bed.
n = round(RATE * .19); t = np.arange(n) / RATE; u = t / .19
rng = np.random.default_rng(44)
air = np.convolve(rng.normal(0, 1, n), np.ones(13) / 13, mode="same")
flame = air * (np.sin(np.pi * u) ** .65) + np.sin(2 * np.pi * (310 + 90 * u) * t) * .035
save("flame_clean_01.wav", flame, .052)

# A small inward sweep for black-hole absorption; intentionally no drone or rumble.
n = round(RATE * .32); t = np.arange(n) / RATE; u = t / .32
phase = 2 * np.pi * np.cumsum(920 - 590 * u) / RATE
absorb = (np.sin(phase) * .13 + np.sin(phase * 1.51) * .025) * np.sin(np.pi * u) ** 1.5
save("blackhole_absorb_clean_01.wav", absorb, .030)

save("ship_special_clean_01.wav", pulse(.14, 540, 1120, 61, .10), .043)
save("ship_special_clean_02.wav", pulse(.16, 690, 1260, 62, .09), .043)
print("built 9 restrained combat cues")
