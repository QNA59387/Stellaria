"""Full-tick deterministic boss boundary cases; Godot runs only via quiet runner."""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference/arcade"))
from engine import Game, Bullet

def fresh(kind, phase=1):
    g = Game(77)
    g.elapsed = 320
    g.spawn_timer = g.treasure_next = g.rush_next = math.inf
    g.boss_spawned = g.final_spawned = True
    g.player.x, g.player.y = 900, 400
    g.player.hp = g.player.max_hp = 1000000
    g.player.shield = 0
    g.player.invincible = 100
    e = g.spawn(kind, 300, 400)
    e.speed = e.vx = e.vy = 0
    e.phase, e.screen_time, e.age = phase, 3, 2.7
    e.attack = 100
    e.special_timer = e.summon_timer = e.mid_barrage_timer = math.inf
    return g, e

expected = {}
for kind, patterns in ((13, (0, 2)), (14, (0, 1, 3, 4))):
    for pattern in patterns:
        g, e = fresh(kind)
        e.boss_pattern, e.warning, e.aim = pattern, .001, (900, 400)
        g.tick(.01, 0, 0, False)
        queues = [[v[0], [[math.cos(a), math.sin(a)] for a in v[2]]] for v in g.pending_boss_volleys]
        beams = [[*h["line"], h["delay"]] for h in g.boss_hazards]
        expected[f"geometry_{kind}_{pattern}"] = [queues, beams]
for kind in (13, 14):
    for cycle in (0, 1, 2):
        g, e = fresh(kind)
        e.core_cycle, e.special_timer, e.overdrive_timer = cycle, 0, 5
        g.tick(.1, 0, 0, False)
        expected[f"overdrive_{kind}_{cycle}"] = [e.attack, e.special_timer, e.core_cycle, e.overdrive_timer]
for slow in (0., .7):
    g, e = fresh(13, 2)
    g.player.stats["slow"], e.mid_barrage_timer = slow, 0
    g.tick(.01, 0, 0, False)
    expected[f"continuous_{slow:.1f}"] = [[b.vx, b.vy] for b in g.hostile]
for kind in (13, 14):
    for slow in (0., .7):
        g, e = fresh(kind)
        e.special_timer, e.summon_timer = 6, 5
        g.player.stats["slow"] = slow
        for _ in range(180):
            g.tick(1/60, 0, 0, False)
        expected[f"clocks_{kind}_{slow:.1f}"] = [e.special_timer, e.attack, e.summon_timer, e.age, e.screen_time]

g, e = fresh(13)
g.boss_intro, g.player.invincible, e.special_timer = 2.2, 2.5, 6
for index, dt in enumerate((.5, 2., 1/60)):
    g.update(dt, -1, 0, False)
    expected[f"intro_{index}"] = [g.boss_intro, g.elapsed, g.player.x, g.player.y,
        g.player.invincible, e.age, e.attack, e.special_timer]

for kind in (13, 14):
    for revive in (0, 1):
        g, e = fresh(kind, 2 if kind == 13 else 3)
        e.hp = g.player.hp = 1
        g.player.shield = g.player.stats["shield"] = g.player.invincible = 0
        g.player.stats["revive"] = revive
        g.shot(e.x, e.y, 0, 10)
        g.hostile.append(Bullet(g.player.x, g.player.y, 0, 0, 100, source=kind))
        g.tick(0, 0, 0, False)
        if g.dying:
            g.finish(False)  # Skip the unported death animation; compare final record.
        expected[f"mutual_{kind}_{revive}"] = [g.kills, g.score, kind in g.discovered, g.over]

proc = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
    "-File", str(project / "tests/Run-QuietTest.ps1"),
    "-TestScript", "boss_integration_snapshot.gd"],
    capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=45,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    raise RuntimeError(proc.stdout + proc.stderr)
actual = json.loads(next(line.removeprefix("BOSS_INTEGRATION_SNAPSHOT:")
    for line in proc.stdout.splitlines() if line.startswith("BOSS_INTEGRATION_SNAPSHOT:")))
def close(left, right):
    if isinstance(left, list):
        return isinstance(right, list) and len(left) == len(right) and all(close(a,b) for a,b in zip(left,right))
    return math.isclose(left, right, abs_tol=.001, rel_tol=1e-5)
failures = [k for k,v in expected.items() if k not in actual or not close(v,actual[k])]
for key in failures:
    print(f"FAIL {key}")
    if not key.startswith("geometry"):
        print(f"  Arcade={expected[key]} Godot={actual.get(key)}")
print(f"ARCADE_BOSS_INTEGRATION checks={len(expected)} failures={len(failures)}")
sys.exit(bool(failures))
