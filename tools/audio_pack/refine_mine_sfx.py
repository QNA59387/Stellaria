from pathlib import Path
import wave

import numpy as np


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/audio/sfx/02_위험/mine_01.wav"
TARGET = ROOT / "assets/audio/sfx/09_generated_light/mine_refined_01.wav"


with wave.open(str(SOURCE), "rb") as source:
    channels = source.getnchannels()
    width = source.getsampwidth()
    rate = source.getframerate()
    frames = source.readframes(source.getnframes())
if width != 2:
    raise ValueError(f"expected 16-bit PCM, got {width * 8}-bit")
dtype = np.dtype("<i2")
peak = float(np.iinfo(dtype).max)
raw = np.frombuffer(frames, dtype=dtype).reshape(-1, channels)
audio = raw.astype(np.float64) / peak
mono_level = np.max(np.abs(audio), axis=1) if audio.ndim > 1 else np.abs(audio)
active = np.flatnonzero(mono_level > max(0.004, float(mono_level.max()) * 0.025))
start = max(0, int(active[0]) - int(rate * 0.006)) if active.size else 0
length = min(audio.shape[0] - start, int(rate * 0.48))
audio = audio[start : start + length]

# Remove the oversized sub hit and long cinematic tail while retaining the source's identity.
# Lightweight one-pole high/low-pass filters keep this tool dependency-free.
high_alpha = np.exp(-2.0 * np.pi * 300.0 / rate)
low_alpha = np.exp(-2.0 * np.pi * 7200.0 / rate)
high = np.zeros_like(audio)
low_state = np.zeros(channels)
previous_input = np.zeros(channels)
for index, sample in enumerate(audio):
    low_state = (1.0 - high_alpha) * sample + high_alpha * low_state
    high[index] = sample - low_state
audio = np.zeros_like(high)
low_state.fill(0.0)
for index, sample in enumerate(high):
    low_state = (1.0 - low_alpha) * sample + low_alpha * low_state
    audio[index] = low_state
time = np.arange(audio.shape[0], dtype=np.float64) / rate
envelope = np.exp(-time * 4.8)
envelope[: min(audio.shape[0], int(rate * 0.012))] *= np.linspace(0.0, 1.0, min(audio.shape[0], int(rate * 0.012)))
fade = min(audio.shape[0], int(rate * 0.065))
if fade:
    envelope[-fade:] *= np.linspace(1.0, 0.0, fade)
audio *= envelope[:, None] if audio.ndim > 1 else envelope
audio -= np.mean(audio, axis=0)
audio_peak = float(np.max(np.abs(audio)))
if audio_peak > 0.0:
    audio *= 0.46 / audio_peak

TARGET.parent.mkdir(parents=True, exist_ok=True)
encoded = np.asarray(np.clip(audio, -1.0, 1.0) * peak, dtype=dtype)
with wave.open(str(TARGET), "wb") as target:
    target.setnchannels(channels)
    target.setsampwidth(width)
    target.setframerate(rate)
    target.writeframes(encoded.tobytes())
print(f"wrote {TARGET} ({audio.shape[0] / rate:.3f}s, {rate} Hz)")
