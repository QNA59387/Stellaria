"""Read-only differential check of basic boss attacks against Arcade Game.tick."""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference" / "arcade"))
from engine import Game

def fresh(kind, phase=1):
    game = Game(77)
    game.elapsed = 180 if kind == 13 else 320
    game.spawn_timer = game.treasure_next = game.rush_next = math.inf
    game.boss_spawned = game.final_spawned = True
    game.player.x, game.player.y = 900, 400
    enemy = game.spawn(kind, 300, 400)
    enemy.vx = enemy.vy = enemy.speed = 0
    enemy.phase, enemy.screen_time = phase, 3
    enemy.attack = enemy.warning = enemy.dash = 0
    enemy.special_timer = enemy.summon_timer = enemy.mid_barrage_timer = math.inf
    return game, enemy

def release(game, enemy, warning):
    game.tick(0, 0, 0, False)
    game.tick(warning + .001, 0, 0, False)

def queue_shape(game):
    return [[v[0] for v in game.pending_boss_volleys],
            [len(v[2]) for v in game.pending_boss_volleys]]

expected = {}
for pattern in range(3):
    game, enemy = fresh(13)
    enemy.boss_pattern = pattern
    release(game, enemy, .95)
    expected[f"mid_{pattern}"] = [enemy.dash, math.hypot(enemy.vx, enemy.vy),
                                  len(game.boss_hazards), queue_shape(game),
                                  enemy.attack, enemy.boss_pattern]
    if pattern == 0:
        expected["mid_lasers"] = [[h["delay"], h["width"], h["damage"]] for h in game.boss_hazards]
for pattern in range(5):
    game, enemy = fresh(14)
    enemy.boss_pattern = pattern
    release(game, enemy, .8)
    expected[f"final_{pattern}"] = [enemy.dash, math.hypot(enemy.vx, enemy.vy),
                                    queue_shape(game), enemy.attack, enemy.boss_pattern]
for phase in (1, 2, 3):
    game, enemy = fresh(14, phase)
    release(game, enemy, .8)
    expected[f"final_phase_{phase}"] = [len(game.pending_boss_volleys[0][2]), enemy.attack]

proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "boss_attack_snapshot.gd", "-TimeoutSeconds", "30"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=45,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    raise RuntimeError(proc.stdout + proc.stderr)
actual = json.loads(next(line.removeprefix("BOSS_ATTACK_SNAPSHOT:")
                         for line in proc.stdout.splitlines()
                         if line.startswith("BOSS_ATTACK_SNAPSHOT:")))

def close(left, right):
    if isinstance(left, list):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b) for a, b in zip(left, right))
    return math.isclose(left, right, rel_tol=1e-5, abs_tol=.001)

failed = [name for name, value in expected.items() if name not in actual or not close(value, actual[name])]
for name in failed:
    print(f"FAIL {name}: Arcade={expected[name]} Godot={actual.get(name)}")
print(f"ARCADE_BOSS_ATTACK_DIFFERENTIAL checks={len(expected)} failures={len(failed)}")
sys.exit(bool(failed))
