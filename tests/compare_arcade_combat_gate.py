"""P3-03: moving-player shockwave and concurrent trail/wave damage source comparison."""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference/arcade"))
from engine import Game

def fresh():
    g = Game(77)
    g.spawn_timer = g.treasure_next = g.rush_next = math.inf
    g.boss_spawned = g.final_spawned = True
    g.elapsed = 100
    g.player.x, g.player.y = 640, 340
    g.player.hp = g.player.max_hp = 1000
    g.player.shield = 0
    g.player.stats["shield"] = 0
    return g

def summary(g):
    return [g.player.hp, g.hits_taken, g.player.x, g.player.y,
            g.player.invincible, len(g.waves), len(g.mine_zones)]

expected = {}
for fps in (15, 60, 120):
    for motion in (-1, 0, 1):
        g = fresh()
        g.player.vx = 210 * motion
        g.waves.append([524, 340, 100.0, 300.0, False])
        g.update(1/fps, motion, 0, False)
        expected[f"moving_wave_{fps}_{motion}"] = summary(g)
        g = fresh()
        g.player.vx = 210 * motion
        g.trails.append((640, 340, 24.0, 4.0, 999))
        g.waves.append([540, 340, 100.0, 300.0, False])
        g.update(1/fps, motion, 0, False)
        expected[f"trail_before_wave_{fps}_{motion}"] = summary(g)

proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
     str(project / "tests/Run-QuietTest.ps1"), "-TestScript",
     "combat_gate_snapshot.gd", "-TimeoutSeconds", "30"],
    capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=45,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    raise RuntimeError(proc.stdout + proc.stderr)
for line in proc.stdout.splitlines():
    if line.startswith("QUIET_TEST "):
        print(line)
actual = json.loads(next(line.removeprefix("COMBAT_GATE_SNAPSHOT:")
                        for line in proc.stdout.splitlines()
                        if line.startswith("COMBAT_GATE_SNAPSHOT:")))

def close(a, b):
    if isinstance(a, list):
        return isinstance(b, list) and len(a) == len(b) and all(close(x,y) for x,y in zip(a,b))
    return math.isclose(a,b,rel_tol=1e-7,abs_tol=1e-4)

failed = [key for key in expected if key not in actual or not close(expected[key],actual[key])]
extra = set(actual)-set(expected)
for key in failed:
    print(f"FAIL {key}: Arcade={expected[key]} Godot={actual.get(key)}")
if extra: print("FAIL unexpected keys",sorted(extra))
print(f"ARCADE_COMBAT_GATE checks={len(expected)} failures={len(failed)+bool(extra)}")
sys.exit(bool(failed or extra))
