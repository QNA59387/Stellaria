"""Read-only direct comparison with preserved Arcade encounter functions."""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference/arcade"))
from engine import Game
import encounters as rules

def fresh(kind, phase=1):
    game = Game(77)
    game.elapsed = 180 if kind == 13 else 320
    game.player.x, game.player.y = 900, 400
    game.player.vx, game.player.vy = 70, 35
    enemy = game.spawn(kind, 300, 400)
    enemy.vx = enemy.vy = enemy.speed = 0
    enemy.phase, enemy.special_timer, enemy.attack = phase, 0, 100
    return game, enemy

def hazards(game):
    return [[*h["line"], h["delay"], h["damage"],
             h.get("width", 34 if h.get("rotating") else 14 if h.get("tether") else 28)]
            for h in game.boss_hazards]

expected = {}
for kind, phases in ((13, (1, 2)), (14, (1, 2, 3))):
    for phase in phases:
        game, enemy = fresh(kind, phase)
        rules.summon_boss_core(game, enemy)
        core = game.boss_cores[0]
        expected[f"core_{kind}_{phase}"] = [core.hp, core.life, core.r, enemy.special_lock]
        before = enemy.hp
        game.total_damage += core.hp  # The Godot hit_core entry point includes the lethal bullet.
        rules.break_boss_core(game, core)
        expected[f"break_{kind}_{phase}"] = [before-enemy.hp, enemy.special_lock, enemy.phase_flash, game.total_damage]
for phase in (1, 2):
    game, enemy = fresh(13, phase)
    rules.boss_special(game, enemy, 0, True)
    expected[f"marks_{phase}"] = [[m["x"], m["y"], m["radius"], m["delay"], m["damage"]] for m in game.boss_marks]
    expected[f"rays_{phase}"] = hazards(game)
    expected[f"special_timer_13_{phase}"] = enemy.special_timer
    rules.summon_mid_meteors(game, enemy)
    expected[f"summons_{phase}"] = [[m["x"], m["y"], m["delay"]] for m in game.boss_summons]
    rules.update_hazards(game, .7)
    child, tether = game.enemies[1], game.boss_hazards[-1]
    expected[f"tether_{phase}"] = [child.speed, math.hypot(child.vx, child.vy), tether["delay"], tether["damage"], 14]
for variant in range(3):
    game, enemy = fresh(14)
    enemy.boss_pattern = variant
    rules.boss_special(game, enemy, 0, True)
    expected[f"layout_{variant}"] = hazards(game)
for phase in (1, 2, 3):
    game, enemy = fresh(14, phase)
    enemy.core_cycle = 1
    rules.boss_special(game, enemy, 0, True)
    expected[f"homing_{phase}"] = [[b.vx, b.vy, b.damage, b.homing_timer] for b in game.hostile]
    expected[f"special_timer_14_{phase}"] = enemy.special_timer
for count in (1, 2):
    game, enemy = fresh(14)
    rules.install_rotating_lasers(game, enemy, count)
    rules.update_hazards(game, 2)
    expected[f"rotating_{count}"] = hazards(game)
game, enemy = fresh(13)
enemy.core_cycle = 1
rules.boss_special(game, enemy, 0, True)
warp = game.boss_teleports[0]
expected["warp"] = [warp["x"], warp["y"], warp["life"]]
rules.update_hazards(game, .95)
expected["warp_landed"] = [enemy.x, enemy.y, len(game.boss_teleports)]
game, enemy = fresh(14, 3)
game.boss_arena_radius = 700
rules.update_hazards(game, 1)
expected["arena"] = [game.boss_arena_radius]
rules.summon_boss_core(game, enemy)
rules.update_hazards(game, 1)
expected["arena"].append(game.boss_arena_radius)
rules.update_hazards(game, 7)
expected["expiry"] = [enemy.overdrive_timer, enemy.special_timer, enemy.attack, enemy.special_lock]

proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "boss_special_snapshot.gd", "-TimeoutSeconds", "30"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=45,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    raise RuntimeError(proc.stdout + proc.stderr)
actual = json.loads(next(line.removeprefix("BOSS_SPECIAL_SNAPSHOT:")
    for line in proc.stdout.splitlines() if line.startswith("BOSS_SPECIAL_SNAPSHOT:")))
def close(left, right):
    if isinstance(left, list):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b) for a, b in zip(left, right))
    return math.isclose(left, right, rel_tol=1e-5, abs_tol=.001)
failed = [key for key, value in expected.items() if key not in actual or not close(value, actual[key])]
for key in failed:
    print(f"FAIL {key}: Arcade={expected[key]} Godot={actual.get(key)}")
print(f"ARCADE_BOSS_SPECIAL_DIFFERENTIAL checks={len(expected)} failures={len(failed)}")
sys.exit(bool(failed))
