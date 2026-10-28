"""Generates assets/audio/sfx/09_generated_light/flame_loop_01.wav (2026-10-28, Claude): a soft, seamless 2 s flamethrower loop.
Filtered noise (a low roar plus a quieter crackle band) with a slow flutter; the ends are crossfaded so it loops without a click."""
import math, random, struct, wave, sys
RATE, SECONDS = 48000, 2.0
n = int(RATE * SECONDS)
fade = int(RATE * 0.25)
random.seed(28)
def band(alpha_low, alpha_high):
    lo = hi = 0.0
    out = []
    for _ in range(n + fade):
        x = random.uniform(-1.0, 1.0)
        lo += alpha_low * (x - lo)       # low-pass
        hi += alpha_high * (lo - hi)     # second pole, smoother
        out.append(lo - hi * 0.6)        # a gentle band
    return out
roar = band(0.08, 0.02)
crackle = band(0.5, 0.25)
raw = []
for i in range(n + fade):
    t = i / RATE
    flutter = 0.82 + 0.18 * math.sin(TAU := 2 * math.pi * 3.0 * t) * math.sin(2 * math.pi * 0.5 * t)
    pop = 1.0 if random.random() > 0.9993 else 0.0
    raw.append((roar[i] * 1.0 + crackle[i] * 0.25 + pop * random.uniform(-0.3, 0.3)) * flutter)
# Crossfade the tail into the head: a seamless loop of n samples.
loop = raw[:n]
for i in range(fade):
    w = i / fade
    loop[i] = raw[n + i] * (1.0 - w) + raw[i] * w
peak = max(abs(v) for v in loop)
gain = 0.5 / peak
out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio/sfx/09_generated_light/flame_loop_01.wav"
with wave.open(out, "w") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
    f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v * gain)) * 32767)) for v in loop))
print("wrote", out)
