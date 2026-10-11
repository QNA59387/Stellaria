"""Read-only differential test against the preserved Arcade simulation.

Run with python -I -B tests/compare_arcade_combat.py.
Godot is launched only through Run-QuietTest.ps1.
No source edits, generated fixtures or game save files.
"""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference" / "arcade"))
from engine import Game

def fresh(time):
    game = Game(77)
    game.elapsed = time
    game.spawn_timer = game.treasure_next = game.rush_next = math.inf
    game.boss_spawned = True
    game.player.x, game.player.y = 1000, 120
    game.player.shield = 0
    game.player.shield_lock = 100
    game.player.invincible = 10
    return game

expected = {}
for kind in (0, 15, 23, 26):
    for birth in (0, 59.99, 60, 299.99, 300, 360):
        game = fresh(birth)
        enemy = game.spawn(kind, 300, 520)
        enemy.hp, enemy.max_hp = 40, 100
        enemy.speed = enemy.vx = enemy.vy = 0
        game.elapsed = max(birth, 360)
        game.tick(0, 0, 0, False)
        expected[f"health_{kind}_{birth:.2f}"] = [enemy.hp, enemy.max_hp, enemy.satellites]
for kind in (0, 1, 2, 3):
    for fps in (15, 30, 60, 120):
        game = fresh(300)
        game.player.x, game.player.y = 1000, 520
        enemy = game.spawn(kind, 200, 520)
        enemy.speed, enemy.vx, enemy.vy = 100, 20, 0
        for _ in range(fps):
            game.tick(1 / fps, 0, 0, False)
        expected[f"motion_{kind}_{fps}"] = [enemy.x, enemy.y, enemy.vx, enemy.vy]
for kind in (0, 4, 5, 23, 24):
    game = fresh(300)
    enemy = game.spawn(kind, game.player.x, game.player.y)
    enemy.hp = enemy.max_hp = 100
    enemy.speed = enemy.vx = enemy.vy = 0
    game.tick(0, 0, 0, False)
    expected[f"contact_{kind}"] = [enemy.hp, game.player.hp]

for kind in (13, 14):
    for birth in (180, 320, 450):
        game = fresh(birth)
        enemy = game.spawn(kind, 300, 520)
        expected[f"boss_spawn_{kind}_{birth}"] = [enemy.hp, enemy.max_hp, enemy.r, enemy.speed]
    for phase in range(2, 3 if kind == 13 else 4):
        game = fresh(320)
        enemy = game.spawn(kind, 300, 520)
        enemy.hp = enemy.max_hp * (0.5 if kind == 13 else (0.67 if phase == 2 else 0.34))
        for _ in range(phase - 1):
            game.tick(0, 0, 0, False)
        expected[f"boss_phase_{kind}_{phase}"] = [enemy.phase, enemy.speed, enemy.hp, enemy.max_hp]

proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "combat_parity_snapshot.gd", "-TimeoutSeconds", "30"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=45,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    raise RuntimeError(proc.stdout + proc.stderr)
actual = json.loads(next(line.removeprefix("PARITY_SNAPSHOT:") for line in proc.stdout.splitlines() if line.startswith("PARITY_SNAPSHOT:")))

def close(left, right):
    if isinstance(left, list):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b) for a, b in zip(left, right))
    return math.isclose(left, right, rel_tol=1e-5, abs_tol=0.001)

failed = [name for name, value in expected.items() if name not in actual or not close(value, actual[name])]
for name in failed:
    print(f"FAIL {name}: Arcade={expected[name]} Godot={actual.get(name)}")
print(f"ARCADE_DIFFERENTIAL checks={len(expected)} failures={len(failed)}")
sys.exit(bool(failed))
