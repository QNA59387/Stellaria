"""Stellaria BGM Track Synthesizer (44.1 kHz 16-bit Stereo Seamless Loops).
Generates 4 dedicated tracks for the upgraded MusicDirector:
  - assets/audio/music-lobby.wav
  - assets/audio/music-christmas.wav
  - assets/audio/music-versus.wav
  - assets/audio/music-boss_impossible.wav
Can be replaced anytime by Lyria 3.5 via tools/generate_lyria_bgm.ps1.
"""
import math
import os
import wave
import numpy as np

SR = 44100
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")


def midi_hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def write_wav(path: str, left: np.ndarray, right: np.ndarray) -> None:
    peak = max(float(np.max(np.abs(left))), float(np.max(np.abs(right))), 1e-6)
    scale = 0.88 / peak
    l16 = np.clip(left * scale * 32767.0, -32767, 32767).astype(np.int16)
    r16 = np.clip(right * scale * 32767.0, -32767, 32767).astype(np.int16)
    interleaved = np.empty(l16.size * 2, dtype=np.int16)
    interleaved[0::2] = l16
    interleaved[1::2] = r16
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(interleaved.tobytes())
    print(f"WROTE {os.path.basename(path)} ({os.path.getsize(path) // 1024} KB, {l16.size / SR:.2f}s)")


def add_stereo_delay(l: np.ndarray, r: np.ndarray, delay_s: float, feedback: float, mix: float) -> tuple[np.ndarray, np.ndarray]:
    d_l = int(delay_s * SR)
    d_r = int(delay_s * 1.333 * SR)
    out_l = l.copy()
    out_r = r.copy()
    # Circular wrap delay keeps loop boundary 100% seamless!
    out_l += mix * np.roll(r, d_l) + (mix * feedback) * np.roll(l, d_l * 2)
    out_r += mix * np.roll(l, d_r) + (mix * feedback) * np.roll(r, d_r * 2)
    return out_l, out_r


def synth_pad(n: int, chord_seq: list[tuple[float, float, list[int]]], amp: float = 0.22) -> tuple[np.ndarray, np.ndarray]:
    l = np.zeros(n, dtype=np.float64)
    r = np.zeros(n, dtype=np.float64)
    for start_s, dur_s, notes in chord_seq:
        i0 = int(start_s * SR)
        seg_n = int(dur_s * SR)
        t = np.arange(seg_n, dtype=np.float64) / SR
        env = np.sin(np.pi * np.clip(t / max(dur_s, 1e-4), 0.0, 1.0)) ** 0.55
        sl = np.zeros(seg_n, dtype=np.float64)
        sr = np.zeros(seg_n, dtype=np.float64)
        for m in notes:
            f = midi_hz(m)
            # Warm detuned supersaw-lite + soft triangle harmonic
            for det, pan in [(-0.004, 0.25), (0.0, 0.5), (0.004, 0.75)]:
                w = (
                    0.55 * np.sin(2.0 * np.pi * f * (1.0 + det) * t)
                    + 0.28 * np.sin(4.0 * np.pi * f * (1.0 + det) * t)
                    + 0.14 * np.sin(6.0 * np.pi * f * (1.0 + det) * t)
                )
                sl += w * (1.0 - pan)
                sr += w * pan
        idx = (np.arange(seg_n) + i0) % n
        l[idx] += sl * env * (amp / max(1, len(notes)))
        r[idx] += sr * env * (amp / max(1, len(notes)))
    return l, r


def add_pluck(l: np.ndarray, r: np.ndarray, start_s: float, dur_s: float, midi: float, amp: float, pan: float = 0.5, bright: float = 0.5, bell: bool = False) -> None:
    n = l.size
    i0 = int(start_s * SR)
    seg_n = max(16, int(dur_s * SR))
    t = np.arange(seg_n, dtype=np.float64) / SR
    f = midi_hz(midi)
    env = np.minimum(1.0, t / 0.006) * np.exp(-t / max(0.06, dur_s * 0.42))
    if bell:
        w = (
            0.60 * np.sin(2.0 * np.pi * f * t)
            + 0.28 * np.sin(2.0 * np.pi * f * 2.0 * t) * np.exp(-t * 4.5)
            + 0.18 * np.sin(2.0 * np.pi * f * 3.01 * t) * np.exp(-t * 8.0)
            + 0.10 * np.sin(2.0 * np.pi * f * 4.18 * t) * np.exp(-t * 12.0)
        )
    else:
        saw = 2.0 * ((f * t) % 1.0) - 1.0
        sine = np.sin(2.0 * np.pi * f * t)
        w = (1.0 - bright) * sine + bright * (0.65 * saw + 0.35 * np.sin(4.0 * np.pi * f * t))
    sig = w * env * amp
    idx = (np.arange(seg_n) + i0) % n
    l[idx] += sig * (1.0 - pan * 0.65)
    r[idx] += sig * (0.35 + pan * 0.65)


def add_drums(l: np.ndarray, r: np.ndarray, bpm: float, bars: int, intense: bool = False, soft: bool = False, rng: np.random.Generator | None = None) -> None:
    if rng is None:
        rng = np.random.default_rng(42)
    n = l.size
    beat = 60.0 / bpm
    step = beat * 0.25
    total_steps = bars * 16
    for s in range(total_steps):
        t0 = s * step
        in_bar = s % 16
        # Kick
        if in_bar in (0, 8) or (intense and in_bar in (6, 14)):
            kn = int(0.18 * SR)
            t = np.arange(kn) / SR
            f_env = 125.0 * np.exp(-t * 28.0) + 42.0
            phase = 2.0 * np.pi * np.cumsum(f_env) / SR
            k = np.sin(phase) * np.exp(-t * 14.0) * (0.28 if soft else (0.52 if intense else 0.42))
            idx = (np.arange(kn) + int(t0 * SR)) % n
            l[idx] += k
            r[idx] += k
        # Snare / Clap
        if (not soft and in_bar in (4, 12)) or (intense and in_bar == 15):
            sn = int(0.14 * SR)
            t = np.arange(sn) / SR
            noise = rng.standard_normal(sn) * np.exp(-t * 22.0)
            body = np.sin(2.0 * np.pi * 195.0 * t) * np.exp(-t * 30.0)
            snare = (0.20 * noise + 0.14 * body) * (1.15 if intense else 0.9)
            idx = (np.arange(sn) + int(t0 * SR)) % n
            l[idx] += snare * 0.95
            r[idx] += snare * 1.05
        # Hi-hat / shaker
        if (in_bar % 2 == 0) or intense:
            hn = int(0.045 * SR)
            t = np.arange(hn) / SR
            hat = rng.standard_normal(hn) * np.exp(-t * (65.0 if not soft else 42.0))
            amp = (0.045 if soft else 0.085) * (1.25 if in_bar % 4 == 2 else 0.75)
            idx = (np.arange(hn) + int(t0 * SR)) % n
            pan = 0.38 if (s % 2 == 0) else 0.62
            l[idx] += hat * amp * (1.0 - pan * 0.4)
            r[idx] += hat * amp * (0.6 + pan * 0.4)


def make_lobby() -> None:
    bpm, bars = 100.0, 8
    beat = 60.0 / bpm
    n = int(round(bars * 4 * beat * SR))
    # Lush Am9 - Fmaj7 - Cmaj7 - G6 cosmic progression
    chords = [
        (0 * 4 * beat, 4 * beat, [57, 60, 64, 67, 71]),
        (1 * 4 * beat, 4 * beat, [53, 57, 60, 64, 69]),
        (2 * 4 * beat, 4 * beat, [48, 55, 60, 64, 67]),
        (3 * 4 * beat, 4 * beat, [55, 59, 62, 67, 71]),
        (4 * 4 * beat, 4 * beat, [57, 60, 64, 67, 71]),
        (5 * 4 * beat, 4 * beat, [53, 57, 60, 64, 69]),
        (6 * 4 * beat, 4 * beat, [50, 57, 60, 65, 69]),
        (7 * 4 * beat, 4 * beat, [52, 59, 64, 67, 71]),
    ]
    l, r = synth_pad(n, chords, amp=0.30)
    arp_notes = [69, 72, 76, 79, 76, 72, 71, 67]
    for bar in range(bars):
        root = chords[bar][2][0] - 12
        for b in range(4):
            add_pluck(l, r, (bar * 4 + b) * beat, beat * 0.9, root, 0.24, pan=0.5, bright=0.18)
        for s in range(8):
            note = arp_notes[(bar * 3 + s) % len(arp_notes)]
            add_pluck(l, r, (bar * 4 + s * 0.5) * beat, beat * 0.75, note, 0.13, pan=0.2 + 0.6 * ((s % 4) / 3.0), bright=0.25, bell=True)
    add_drums(l, r, bpm, bars, soft=True, rng=np.random.default_rng(101))
    l, r = add_stereo_delay(l, r, beat * 0.75, 0.42, 0.28)
    write_wav(os.path.join(OUT_DIR, "music-lobby.wav"), l, r)


def make_christmas() -> None:
    bpm, bars = 108.0, 8
    beat = 60.0 / bpm
    n = int(round(bars * 4 * beat * SR))
    # Bright winter Fmaj7 - Dm7 - Bbmaj7 - C9 cosmic holiday progression
    chords = [
        (0 * 4 * beat, 4 * beat, [53, 57, 60, 64, 69]),
        (1 * 4 * beat, 4 * beat, [50, 57, 60, 65, 69]),
        (2 * 4 * beat, 4 * beat, [46, 53, 57, 62, 65]),
        (3 * 4 * beat, 4 * beat, [48, 55, 60, 62, 67]),
        (4 * 4 * beat, 4 * beat, [53, 57, 60, 64, 69]),
        (5 * 4 * beat, 4 * beat, [57, 60, 64, 69, 72]),
        (6 * 4 * beat, 4 * beat, [46, 53, 58, 62, 65]),
        (7 * 4 * beat, 4 * beat, [48, 55, 58, 64, 67]),
    ]
    l, r = synth_pad(n, chords, amp=0.26)
    # Sparkling celesta / music-box winter melody
    melody = [
        77, 81, 84, 81, 79, 77, 74, 77,
        74, 77, 81, 77, 76, 74, 72, 76,
        70, 74, 77, 81, 79, 77, 74, 72,
        72, 76, 79, 84, 81, 79, 76, 79,
    ]
    for i, m in enumerate(melody):
        t0 = i * beat
        add_pluck(l, r, t0, beat * 1.15, m, 0.22, pan=0.35 + 0.3 * ((i % 4) / 3.0), bell=True)
        if i % 2 == 0:
            add_pluck(l, r, t0 + beat * 0.5, beat * 0.6, m + 12, 0.08, pan=0.7, bell=True)
    for bar in range(bars):
        root = chords[bar][2][0] - 12
        for b in (0, 2):
            add_pluck(l, r, (bar * 4 + b) * beat, beat * 1.6, root, 0.22, pan=0.5, bright=0.12)
    add_drums(l, r, bpm, bars, soft=True, rng=np.random.default_rng(1225))
    l, r = add_stereo_delay(l, r, beat * 0.5, 0.45, 0.32)
    write_wav(os.path.join(OUT_DIR, "music-christmas.wav"), l, r)


def make_versus() -> None:
    bpm, bars = 142.0, 8
    beat = 60.0 / bpm
    n = int(round(bars * 4 * beat * SR))
    # High-octane Em - C - D - Bm competitive duel synthwave
    roots = [40, 40, 36, 36, 38, 38, 35, 38]
    chords = [
        (bar * 4 * beat, 4 * beat, [roots[bar] + 12, roots[bar] + 19, roots[bar] + 24])
        for bar in range(bars)
    ]
    l, r = synth_pad(n, chords, amp=0.18)
    lead_pat = [76, 79, 83, 79, 81, 79, 76, 74]
    for bar in range(bars):
        rt = roots[bar]
        for s in range(8):
            # Pumping 8th-note octave synth bass
            bnote = rt + (12 if s % 2 == 1 else 0)
            add_pluck(l, r, (bar * 4 + s * 0.5) * beat, beat * 0.42, bnote, 0.30, pan=0.5, bright=0.65)
        for s in range(8):
            ln = lead_pat[(bar * 2 + s) % len(lead_pat)] + (2 if bar >= 4 and s >= 4 else 0)
            add_pluck(l, r, (bar * 4 + s * 0.5) * beat, beat * 0.48, ln, 0.16, pan=0.25 if s % 2 == 0 else 0.75, bright=0.72)
    add_drums(l, r, bpm, bars, intense=False, rng=np.random.default_rng(777))
    l, r = add_stereo_delay(l, r, beat * 0.375, 0.35, 0.22)
    write_wav(os.path.join(OUT_DIR, "music-versus.wav"), l, r)


def make_boss_impossible() -> None:
    bpm, bars = 154.0, 8
    beat = 60.0 / bpm
    n = int(round(bars * 4 * beat * SR))
    # Dark Phrygian F#m - G - Em - C#7 apocalyptic boss battle
    roots = [42, 43, 40, 37, 42, 43, 45, 37]
    chords = [
        (bar * 4 * beat, 4 * beat, [roots[bar] + 12, roots[bar] + 15, roots[bar] + 19, roots[bar] + 24])
        for bar in range(bars)
    ]
    l, r = synth_pad(n, chords, amp=0.24)
    arp = [66, 67, 73, 78, 79, 73, 70, 66]
    for bar in range(bars):
        rt = roots[bar]
        for s in range(16):
            # Driving 16th-note dark bass ostinato
            add_pluck(l, r, (bar * 4 + s * 0.25) * beat, beat * 0.22, rt + (12 if s % 4 == 2 else 0), 0.26, pan=0.5, bright=0.80)
        for s in range(8):
            note = arp[(bar + s) % len(arp)] + (12 if bar >= 4 else 0)
            add_pluck(l, r, (bar * 4 + s * 0.5) * beat, beat * 0.38, note, 0.17, pan=0.15 + 0.7 * ((s % 4) / 3.0), bright=0.85)
    add_drums(l, r, bpm, bars, intense=True, rng=np.random.default_rng(666))
    l, r = add_stereo_delay(l, r, beat * 0.25, 0.40, 0.25)
    write_wav(os.path.join(OUT_DIR, "music-boss_impossible.wav"), l, r)


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    make_lobby()
    make_christmas()
    make_versus()
    make_boss_impossible()
