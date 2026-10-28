"""Comfort-remaster the generated cues called out in the 2026-10-28 playtest.

The previous broad pass constrained peaks, but dense generated cues could still
sound much louder than the hand-built pack and retained tiring 2.5-8 kHz energy.
This pass always starts from the preserved source, uses cue-specific loudness
targets, and applies a smooth spectral contour.  It intentionally does not
touch dash/rush or unrelated generated cues.
"""
from pathlib import Path
import json, shutil, wave
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
ACTIVE = ROOT / "assets/audio/sfx/09_generated_light"
BACKUP = ROOT / "assets/audio/sfx/09_generated_light_source"
BACKUP.mkdir(exist_ok=True)
REPORT = ROOT / "tools/audio_pack/generated_light_comfort_metrics.json"

# peak and RMS are linear full-scale targets.  Frequent cues sit below major
# boss events, while even major events remain comfortably below the core pack's
# -18 dBFS safety ceiling.  Presence controls the extra 2.8 kHz comfort dip.
PROFILES = {
    # blackhole collapse/loop and boss defeated are clean authored replacements
    # owned by redesign_blackhole_boss_cues.py, not source-remastered renders.
    "boss_laser_01.wav": {"peak": .032, "rms": .0065, "seconds": 1.05, "presence": .58},
    "boss_skill_01.wav": {"peak": .030, "rms": .0060, "seconds": .95, "presence": .56},
    "card_roll_clean_01.wav": {"peak": .026, "rms": .0048, "seconds": .80, "presence": .68},
    "flame_clean_01.wav": {"peak": .020, "rms": .0038, "seconds": .46, "presence": .58},
    "hit_enemy_01.wav": {"peak": .018, "rms": .0032, "seconds": .24, "presence": .54},
    "infected_death_01.wav": {"peak": .027, "rms": .0052, "seconds": .70, "presence": .58},
    "infected_emerge_01.wav": {"peak": .028, "rms": .0054, "seconds": .80, "presence": .58},
    "infected_rift_form_01.wav": {"peak": .030, "rms": .0058, "seconds": 1.00, "presence": .56},
    "mine_01.wav": {"peak": .024, "rms": .0045, "seconds": .62, "presence": .60},
    "projectile_curve_01.wav": {"peak": .021, "rms": .0038, "seconds": .48, "presence": .54},
    "warning_lethal_01.wav": {"peak": .030, "rms": .0055, "seconds": .68, "presence": .52},
    "warning_general_01.wav": {"peak": .025, "rms": .0045, "seconds": .55, "presence": .56},
    "wave_01.wav": {"peak": .025, "rms": .0047, "seconds": .66, "presence": .60},
}


def read(path: Path):
    with wave.open(str(path), "rb") as f:
        ch, width, rate, n = f.getnchannels(), f.getsampwidth(), f.getframerate(), f.getnframes()
        if width != 2: return None
        x = np.frombuffer(f.readframes(n), dtype="<i2").astype(np.float64).reshape(-1, ch) / 32768.0
        return x, rate


def write(path: Path, x: np.ndarray, rate: int):
    with wave.open(str(path), "wb") as f:
        f.setnchannels(x.shape[1]); f.setsampwidth(2); f.setframerate(rate)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def metrics(x: np.ndarray, rate: int):
    return {
        "seconds": round(len(x) / float(rate), 4),
        "peak": round(float(np.max(np.abs(x))), 7),
        "rms": round(float(np.sqrt(np.mean(x * x))), 7),
    }


def spectral_comfort(x: np.ndarray, rate: int, presence: float):
    """Remove sub rumble, brittle air and the most fatiguing presence band."""
    n = len(x)
    freq = np.fft.rfftfreq(n, 1.0 / rate)
    # Gentle 90 Hz high-pass and 7.2 kHz low-pass, both transition smoothly.
    high_pass = 1.0 - np.exp(-np.square(freq / 90.0))
    low_pass = 1.0 / np.sqrt(1.0 + np.power(freq / 7200.0, 8.0))
    # Generated metallic transients accumulated around 2.8 kHz and 5.6 kHz.
    presence_dip = 1.0 - (1.0 - presence) * np.exp(-.5 * np.square((freq - 2800.0) / 1150.0))
    fizz_dip = 1.0 - .28 * np.exp(-.5 * np.square((freq - 5600.0) / 1700.0))
    contour = high_pass * low_pass * presence_dip * fizz_dip
    out = np.empty_like(x)
    for channel in range(x.shape[1]):
        out[:, channel] = np.fft.irfft(np.fft.rfft(x[:, channel]) * contour, n=n)
    return out


changed = 0
report = {}
for name, profile in PROFILES.items():
    active = ACTIVE / name
    if not active.exists():
        report[name] = {"error": "active file missing"}
        continue
    source = BACKUP / active.name
    if not source.exists(): shutil.copy2(active, source)
    data = read(source)
    if data is None:
        report[name] = {"error": "only 16-bit PCM WAV is supported"}
        continue
    x, rate = data
    before = metrics(x, rate)
    x -= np.mean(x, axis=0, keepdims=True)
    seconds = profile["seconds"]
    if seconds is not None:
        x = x[:min(len(x), int(rate * seconds))]
    x = spectral_comfort(x, rate, profile["presence"])
    if not profile.get("loop", False):
        attack = min(len(x), int(rate * .010))
        release = min(len(x), int(rate * .10))
        if attack > 1: x[:attack] *= np.linspace(0.0, 1.0, attack)[:, None]
        if release > 1: x[-release:] *= np.linspace(1.0, 0.0, release)[:, None]
    else:
        # Preserve a loopable seam without a hard DC step.
        seam = min(len(x) // 4, int(rate * .025))
        if seam > 1:
            midpoint = (x[:seam] + x[-seam:]) * .5
            x[:seam] = midpoint
            x[-seam:] = midpoint

    rms = float(np.sqrt(np.mean(x * x))) or 1.0
    peak = float(np.max(np.abs(x))) or 1.0
    x *= min(profile["peak"] / peak, profile["rms"] / rms)
    write(active, x, rate)
    report[name] = {"source": before, "comfort_master": metrics(x, rate), "profile": profile}
    changed += 1

REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"comfort-remastered {changed}/{len(PROFILES)} requested generated cues")
