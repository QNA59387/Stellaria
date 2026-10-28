"""Synthesize three clean replacement cues rejected in the listening review.

These are authored sounds, not remasters of the noisy generated renders.
"""
from pathlib import Path
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/audio/sfx/09_generated_light"
RATE = 48000
RNG = np.random.default_rng(20261028)


def phase_from_frequency(frequency: np.ndarray) -> np.ndarray:
    return 2.0 * np.pi * np.cumsum(frequency) / RATE


def pan(mono: np.ndarray, position: float) -> np.ndarray:
    angle = (position + 1.0) * np.pi / 4.0
    return np.column_stack((mono * np.cos(angle), mono * np.sin(angle)))


def smooth_noise(length: int, window: int) -> np.ndarray:
    raw = RNG.normal(0.0, 1.0, length + window - 1)
    kernel = np.hanning(window)
    kernel /= kernel.sum()
    return np.convolve(raw, kernel, mode="valid")


def fade(signal: np.ndarray, attack: float, release: float) -> np.ndarray:
    result = signal.copy()
    a = min(len(result), int(RATE * attack))
    r = min(len(result), int(RATE * release))
    if a > 1:
        result[:a] *= np.linspace(0.0, 1.0, a)[:, None]
    if r > 1:
        result[-r:] *= np.square(np.linspace(1.0, 0.0, r))[:, None]
    return result


def master(signal: np.ndarray, peak: float, rms: float) -> np.ndarray:
    signal -= np.mean(signal, axis=0, keepdims=True)
    current_peak = float(np.max(np.abs(signal))) or 1.0
    current_rms = float(np.sqrt(np.mean(signal * signal))) or 1.0
    signal *= min(peak / current_peak, rms / current_rms)
    return np.clip(signal, -1.0, 1.0)


def write(name: str, signal: np.ndarray) -> None:
    path = OUT / name
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(2)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes((signal * 32767.0).astype("<i2").tobytes())
    print(f"wrote {name}: {len(signal) / RATE:.2f}s")


def blackhole_collapse() -> np.ndarray:
    duration = 1.08
    t = np.arange(int(RATE * duration)) / RATE
    # A focused inward sweep resolves into one rounded low impact.  No metallic
    # broadband layers are used, so the identity survives at low game volume.
    sweep_frequency = 420.0 * np.power(52.0 / 420.0, np.clip(t / .54, 0.0, 1.0))
    sweep = np.sin(phase_from_frequency(sweep_frequency))
    sweep *= np.sin(np.pi * np.clip(t / .54, 0.0, 1.0)) ** 1.4
    sweep *= (t < .54)

    hit_time = np.maximum(t - .47, 0.0)
    sub_frequency = 72.0 * np.power(34.0 / 72.0, np.clip(hit_time / .48, 0.0, 1.0))
    sub = np.sin(phase_from_frequency(sub_frequency)) * np.exp(-hit_time * 5.8) * (t >= .47)
    body = np.sin(phase_from_frequency(138.0 - 55.0 * np.clip(hit_time / .5, 0.0, 1.0)))
    body *= np.exp(-hit_time * 8.0) * (t >= .47)

    air = smooth_noise(len(t), 181) * np.exp(-np.maximum(t - .47, 0.0) * 10.0) * (t >= .47)
    stereo = pan(sweep * .32, -.12) + pan(sub * .88 + body * .22, 0.0) + pan(air * .045, .16)
    return master(fade(stereo, .012, .16), .055, .0105)


def blackhole_loop() -> np.ndarray:
    duration = 1.20
    count = int(RATE * duration)
    t = np.arange(count) / RATE
    # Integer-cycle partials and periodic modulation make the seam exact.
    base = 50.0  # 60 cycles in 1.2 seconds.
    breathe = 1.0 + .10 * np.sin(2.0 * np.pi * t / duration)
    left = (
        np.sin(2.0 * np.pi * base * t) * .62
        + np.sin(2.0 * np.pi * base * 2.0 * t + .4) * .18
        + np.sin(2.0 * np.pi * base * 3.0 * t + 1.1) * .07
    ) * breathe
    right = (
        np.sin(2.0 * np.pi * base * t + .12) * .62
        + np.sin(2.0 * np.pi * base * 2.0 * t + .62) * .18
        + np.sin(2.0 * np.pi * base * 3.0 * t + 1.34) * .07
    ) * (2.0 - breathe)
    stereo = np.column_stack((left, right))
    # A very quiet periodic halo adds space without hiss or random seam noise.
    halo = np.sin(2.0 * np.pi * 250.0 * t + .22 * np.sin(2.0 * np.pi * t / duration)) * .035
    stereo += pan(halo, 0.0)
    return master(stereo, .032, .0070)


def boss_defeated() -> np.ndarray:
    duration = 1.42
    t = np.arange(int(RATE * duration)) / RATE
    # One clean impact followed by a restrained upward confirmation.  The old
    # torn-noise layer is deliberately absent.
    impact_frequency = 92.0 * np.power(44.0 / 92.0, np.clip(t / .62, 0.0, 1.0))
    impact = np.sin(phase_from_frequency(impact_frequency)) * np.exp(-t * 5.1)
    body = np.sin(phase_from_frequency(186.0 - 74.0 * np.clip(t / .7, 0.0, 1.0))) * np.exp(-t * 7.4)

    confirmation = np.zeros_like(t)
    for start, frequency, level in ((.34, 392.0, .13), (.49, 494.0, .11), (.64, 659.0, .09)):
        local = np.maximum(t - start, 0.0)
        tone = np.sin(2.0 * np.pi * frequency * local) * np.exp(-local * 8.5) * (t >= start)
        confirmation += tone * level

    soft_air = smooth_noise(len(t), 241) * np.exp(-t * 7.0) * .035
    stereo = pan(impact * .82 + body * .24, 0.0)
    stereo += pan(confirmation, .18) + pan(soft_air, -.18)
    return master(fade(stereo, .006, .18), .060, .0115)


write("blackhole_collapse_01.wav", blackhole_collapse())
write("blackhole_loop_01.wav", blackhole_loop())
write("boss_defeated_01.wav", boss_defeated())
