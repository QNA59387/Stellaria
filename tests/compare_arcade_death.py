"""Differential check of the death sequence against Arcade Game.update/start_death.

Run with python -I -B tests/compare_arcade_death.py.
Godot is launched only through Run-QuietTest.ps1.
"""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference/arcade"))
from engine import Game, Bullet
from config import DEATH_DURATION

def quiet(elapsed=100.0):
    g = Game(77)
    g.spawn_timer = g.treasure_next = g.rush_next = math.inf
    g.boss_spawned = g.final_spawned = True  # no boss entrance in these cases
    g.elapsed = elapsed
    p = g.player
    p.x, p.y, p.hp, p.max_hp, p.shield, p.invincible = 640, 340, 1, 100, 0, 0
    p.stats["shield"] = 0
    return g

def kill_player(g, amount=50):
    g.hurt(amount)

expected = {"duration": DEATH_DURATION}

# 1. Timeline at 60 updates per second with movement and fire input held.
g = quiet(); g.score = 1234; g.combo = 6; g.combo_timer = 2.0
kill_player(g)
start = [g.dying, g.over, g.player.hp, g.death_timer, g.combo, list(g.death_pos)]
frames = 0; quarter = None
while not g.over and frames < 1000:
    g.update(1 / 60, 1, 0, True); frames += 1
    if frames == 39: quarter = [g.dying, g.death_timer, g.elapsed, g.player.x, g.player.y]
expected["timeline"] = [start, quarter, frames, g.over, g.dying, g.elapsed, g.player.x, g.score]

# 2. The world keeps moving at 0.28x: a hostile shot far from the player.
def bullet_case(steps):
    g = quiet(); kill_player(g)
    g.hostile.append(Bullet(100, 100, 100, 0, 10, source=0))
    trail = []
    for dt in steps:
        g.update(dt, 0, 0, True)
        trail.append([g.hostile[0].x if g.hostile else None, g.death_timer, g.over])
    return trail
expected["slow_motion_60fps"] = bullet_case([1 / 60] * 60)[-1]
expected["slow_motion_big_steps"] = bullet_case([1.0, 0.1, 2.0])
expected["slow_motion_30fps"] = bullet_case([1 / 30] * 30)[-1]

# 3. Hits and repeated deaths during the sequence change nothing.
g = quiet(); kill_player(g)
g.update(0.5, 0, 0, False)
before = [g.death_timer, g.player.hp, g.dying]
g.hurt(50); g.start_death()
expected["no_second_death"] = [before, [g.death_timer, g.player.hp, g.dying]]

# 4. A hostile shot on the wreck is not consumed and does not hurt.
g = quiet(); kill_player(g)
g.hostile.append(Bullet(g.player.x, g.player.y, 0, 0, 10, source=0))
g.update(1 / 60, 0, 0, False)
expected["shot_passes_wreck"] = [len(g.hostile), g.dying, g.player.hp]

# 5. Buff timers and run time are frozen; the combo was cleared.
g = quiet(); g.active_buffs["rapid"] = 5.0; g.combo = 4; g.combo_timer = 2.0
kill_player(g)
for _ in range(60): g.update(1 / 60, 0, 0, False)
expected["frozen_clocks"] = [g.active_buffs.get("rapid"), g.elapsed, g.combo]

# 6. Revive prevents the sequence.
g = quiet(); g.player.stats["revive"] = 1
kill_player(g)
expected["revive"] = [g.dying, g.over, g.player.hp, g.player.invincible, g.player.stats["revive"]]

# 7. A boss intro holds the death clock.
g = quiet(); kill_player(g); g.boss_intro = 1.0
g.update(0.5, 0, 0, False)
held = [g.boss_intro, g.death_timer]
g.update(0.6, 0, 0, False); g.update(0.5, 0, 0, False)
expected["intro_holds_death"] = [held, [g.boss_intro, g.death_timer, g.dying]]

# 8. Give-up settles at once, without a sequence.
g = quiet(); g.score = 500
g.finish(False)
expected["give_up"] = [g.over, g.dying, g.score]

# 9. Contact recoil kill in the fatal tick is still counted.
g = quiet()
e = g.spawn(0, g.player.x, g.player.y); e.hp = 20; e.max_hp = 20; e.speed = 0; e.vx = e.vy = 0
g.tick(0, 0, 0, False)
expected["fatal_contact_kill"] = [g.kills, g.dying, g.over]

# 10. (P4-04) Ordinary spawning continues while dying, at slow-motion pace.
g = quiet(); g.spawn_timer = 0; kill_player(g)
for _ in range(120): g.update(1 / 60, 0, 0, True)
expected["spawn_while_dying"] = [len(g.enemies), g.spawn_timer]

# 11. (P4-04) Contact recoil keeps damaging an enemy that sits on the wreck.
g = quiet(); kill_player(g)
e = g.spawn(0, g.player.x, g.player.y); e.hp = 60; e.max_hp = 60; e.speed = 0; e.vx = e.vy = 0
g.update(1 / 60, 0, 0, False)
expected["recoil_while_dying"] = [e.hp, g.kills]

# 12. (P4-04) Drones keep firing; the ship does not.
g = quiet(); g.player.stats["drone"] = 2; kill_player(g)
e = g.spawn(0, 300, 300); e.hp = e.max_hp = 1e9; e.speed = 0; e.vx = e.vy = 0
for _ in range(120): g.update(1 / 60, 1, 0, True)
expected["drones_while_dying"] = [g.shots_fired, g.dying]

# 13. (P4-04) Player-side clocks are frozen, skill and fire clocks run at 0.28x.
g = quiet(); g.shield_lock = 5; g.player_burn_ticks = 3; g.player_burn_timer = 0.1
kill_player(g)
for _ in range(60): g.update(1 / 60, 0, 0, False)
expected["player_clocks"] = [g.player.invincible, g.shield_lock, g.player_burn_ticks, g.player_burn_timer, g.special_timer, g.fire_timer]

# 14. (P4-04) A buff pickup on the wreck is still collected.
g = quiet(); kill_player(g)
g.buff_pickups.append([g.player.x, g.player.y, "phase", 0., 0.])
g.update(1 / 60, 0, 0, False)
expected["pickup_while_dying"] = [len(g.buff_pickups), g.powers_collected, g.phase_charges]

proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "death_sequence_snapshot.gd", "-TimeoutSeconds", "30"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=45,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    raise RuntimeError(proc.stdout + proc.stderr)
actual = json.loads(next(line.removeprefix("DEATH_SEQUENCE_SNAPSHOT:")
                         for line in proc.stdout.splitlines()
                         if line.startswith("DEATH_SEQUENCE_SNAPSHOT:")))

def close(left, right):
    if isinstance(left, (list, tuple)):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b) for a, b in zip(left, right))
    if left is None or isinstance(left, str):
        return left == right
    if right is None or isinstance(right, (str, list)):
        return False
    # Godot positions are 32-bit vectors; 1e-3 px is far below any gameplay threshold.
    return math.isclose(left, right, rel_tol=1e-9, abs_tol=1e-3)

failed = [name for name, value in expected.items() if name not in actual or not close(value, actual[name])]
for name in failed:
    print(f"FAIL {name}: Arcade={expected[name]} Godot={actual.get(name)}")
print(f"ARCADE_DEATH_DIFFERENTIAL checks={len(expected)} failures={len(failed)}")
sys.exit(bool(failed))
