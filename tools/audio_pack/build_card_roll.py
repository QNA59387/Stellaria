from __future__ import annotations
import math, random, struct, wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx/09_generated_light/card_roll_clean_01.wav"

def main() -> None:
    # One restrained anticipation bed covers legendary through special.  The director stops it
    # exactly when the card turns, so lower high tiers only hear the quiet first half.  Muted
    # rounded pulses and a faint rising glass tone read as tension without becoming a literal,
    # loud drum roll.
    duration = 2.30
    samples = [0.0] * int(RATE * duration)
    rng = random.Random(2701)
    t = 0.0
    hit = 0
    while t < duration - 0.10:
        progress = t / duration
        spacing = 0.29 - 0.12 * progress
        start = int(t * RATE)
        length = int(0.105 * RATE)
        for n in range(length):
            env = math.exp(-n / (RATE * 0.028))
            phase = n / RATE
            low = math.sin(math.tau * (76.0 + hit * 1.8) * phase)
            body = math.sin(math.tau * (152.0 + hit * 2.5) * phase + 0.35)
            noise = (rng.random() + rng.random() - 1.0)
            samples[start + n] += (0.20 * low + 0.055 * body + 0.018 * noise) * env * (0.48 + 0.32 * progress)
        # A very soft upward shimmer binds the individual pulses; it stays well behind the flip.
        shimmer_len = int(0.16 * RATE)
        for n in range(shimmer_len):
            idx = start + n
            if idx >= len(samples): break
            phase = n / RATE
            env = math.sin(math.pi * n / shimmer_len) ** 2
            samples[idx] += 0.012 * math.sin(math.tau * (510.0 + 120.0 * progress) * phase) * env
        hit += 1
        t += spacing
    peak = max(abs(v) for v in samples) or 1.0
    # Sit below both the flip snap and rare-card confirmation sting in perceived prominence.
    pcm = b"".join(struct.pack("<h", int(max(-1, min(1, v / peak * 0.11)) * 32767)) for v in samples)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT), "wb") as wav:
        wav.setnchannels(1); wav.setsampwidth(2); wav.setframerate(RATE); wav.writeframes(pcm)

if __name__ == "__main__":
    main()
