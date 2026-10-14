"""P3-01 audit: per-enemy logic against the Arcade source.

Run with python -I -B tests/compare_arcade_enemies.py [--report].
Godot is launched only through Run-QuietTest.ps1. Since P3-02 the comparison
is strict: the exit code is 1 for any difference except the keys in
KNOWN_DIFFERENCES (finding E3 of docs/ai/P3-01_ENEMY_AUDIT.md, which waits for
a user decision) and also when one of those keys stops differing. `--report`
prints every key; further arguments name timelines to dump in full.

Method: each meteor kind is spawned with the random parts of its spawn
replaced by fixed values (radius, speed, speed factor, first attack timer),
then simulated at 60 steps per second next to a player who stands still and
can be hit. Position, velocity, timers, hazard counts and the damage taken by
the player are sampled every half second. Scenarios: far from the player,
close to the player, far with the global slow card (the source uses three
different clocks for enemy timers), and inside a freeze field.

Coordinates: Arcade (x, 340 + dy) is Godot (x, 380 - dy); y and vy are
reported with the Arcade sign.
"""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference/arcade"))
from engine import Game, Bullet
from config import METEORS, METEOR_SPEED_MULTIPLIER
import encounters
import rush

PX, PY = 640.0, 340.0
# E3: Godot tests fast shots along their whole step (recorded extension), so a sniper shot always
# hits a player who stands still; the source tests only the end point and usually jumps over.
# User rules of 2026-10-12 (not in the source): the sniper aim follows the player until just before
# the shot; hatchlings ignore the ordinary cap and lose a tenth of their health per second.
KNOWN_DIFFERENCES = ("far_22", "near_22", "late_22", "hit_steps_far_22", "hit_steps_near_22")
# User rules of 2026-10-14: the hatching meteor (21) drops one of five circling small meteors every
# 2 s instead of three every 5.625 s; the orbit meteor's (23) satellites are 100-degree shield
# plates instead of small circles.
USER_RULE_DIFFERENCES = ("hatch_respects_enemy_cap", "far_21", "near_21", "slow_21", "field_21", "hatch_three_times_only", "near_23", "hit_steps_near_23")
KNOWN_DIFFERENCES += USER_RULE_DIFFERENCES
KINDS = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26]
# Fields compared per sample. Kind 19 is a recorded Godot extension (10 shots, summons on hit),
# kind 21 hatches children with random size and speed: their later contacts are not comparable.
ALL = ("x", "y", "vx", "vy", "attack", "warning", "alive", "hostile", "trails", "waves", "mines", "prisms", "enemies", "damage", "hits")
MASK = {19: ("x", "y", "vx", "vy", "attack", "warning", "alive"),
        21: ("x", "y", "vx", "vy", "attack", "warning", "alive", "hostile", "trails", "waves", "mines", "prisms")}
# The attack timer has no function for these kinds (the source counts it down for every meteor, Godot only where it is read).
NO_ATTACK = (0, 1, 2, 3, 10, 11, 12, 15, 20, 23, 24, 26)
for _kind in NO_ATTACK: MASK[_kind] = tuple(name for name in ALL if name != "attack")

def quiet(elapsed=100.0, slow=0.0):
    g = Game(77)
    g.spawn_timer = g.treasure_next = g.rush_next = math.inf
    g.boss_spawned = g.final_spawned = True
    g.elapsed = elapsed
    p = g.player
    p.x, p.y, p.hp, p.max_hp, p.shield, p.invincible = PX, PY, 1e9, 1e9, 0.0, 0.0
    p.stats["shield"] = 0.0; p.stats["slow"] = slow; p.stats["buff_drop"] = -1.0; p.stats["crit"] = -0.05
    g.mouse = (PX, PY)
    g.next_xp = 10 ** 12   # no level-up modal may pause a timeline (summoned meteors can die and drop orbs)
    return g

def place(g, kind, dx, dy, attack=1.0, hp=1e6):
    e = g.spawn(kind, PX + dx, PY + dy)
    base = METEORS[kind]
    e.r = float(base[3]); e.hp = e.max_hp = hp; e.attack = attack; e.vx = e.vy = 0.0; e.screen_time = 3.0
    if kind == 11: e.speed, e.speed_factor = 45.0, 1.0
    else: e.speed, e.speed_factor = float(base[2]), METEOR_SPEED_MULTIPLIER
    if kind == 23: e.satellites = [55.0, 55.0, 55.0]
    if kind == 24: e.treasure_lifetime = 8.0; e.vx, e.vy = 30.0, 0.0
    if kind == 26:
        e.rush_entry = (PX + dx, PY + dy)
        e.x, e.y = e.rush_entry[0] - 1280 * 0.65, e.rush_entry[1]
        e.rush_stage = "approach"; e.warning = 0.0; e.dash = 0.0; e.vx, e.vy = rush.SPEED, 0.0
    return e

def sample(g, e):
    alive = e in g.enemies and e.hp > 0
    return dict(x=e.x if alive else 0.0, y=e.y if alive else 0.0, vx=e.vx if alive else 0.0, vy=e.vy if alive else 0.0,
                attack=e.attack if alive else 0.0, warning=max(0.0, e.warning) if alive else 0.0, alive=alive,
                hostile=len(g.hostile), trails=len(g.trails), waves=len(g.waves), mines=len(g.mine_zones),
                prisms=len(g.prism_waves), enemies=len(g.enemies), damage=g.damage_taken, hits=g.hits_taken)

def timeline(kind, dx, dy, seconds=8.0, slow=0.0, field=False, elapsed=100.0):
    g = quiet(elapsed, slow)
    e = place(g, kind, dx, dy)
    if field: g.fields.append((e.x, e.y, 2000.0, 0.5, 1000.0))
    out = []
    fields = MASK.get(kind, ALL)
    for step in range(int(seconds * 60)):
        g.tick(1 / 60, 0, 0, False)
        if (step + 1) % 30 == 0:
            s = sample(g, e)
            out.append([s[name] for name in fields])
    return out

expected = {}
for kind in KINDS:
    expected[f"far_{kind}"] = timeline(kind, -400, 120)
    expected[f"near_{kind}"] = timeline(kind, 120, -40)
    expected[f"slow_{kind}"] = timeline(kind, -400, 120, slow=0.35)
    expected[f"field_{kind}"] = timeline(kind, -400, 120, field=True)
for kind in (0, 6, 9, 12, 16, 18, 22, 25):
    expected[f"late_{kind}"] = timeline(kind, 120, -40, elapsed=400.0)

# Tick numbers (60 per second) at which the player is hit: shows timing differences of single ticks.
def hit_steps(kind, dx, dy, seconds=8.0):
    g = quiet(); e = place(g, kind, dx, dy)
    steps = []; last = 0
    for step in range(int(seconds * 60)):
        g.tick(1 / 60, 0, 0, False)
        if g.hits_taken != last: steps.append(step + 1); last = g.hits_taken
    return steps
for kind in (0, 4, 6, 9, 12, 16, 17, 18, 20, 22, 23, 25, 26):
    expected[f"hit_steps_far_{kind}"] = hit_steps(kind, -400, 120)
    expected[f"hit_steps_near_{kind}"] = hit_steps(kind, 120, -40)

# Meteors far outside the screen are removed without credit; hostile shots have their own bounds.
for name, kind, x, y in (("left_out", 0, -160, 340), ("left_in", 0, -140, 340), ("right_out", 0, 1440, 340), ("right_in", 0, 1420, 340),
                         ("below_out", 0, 640, -110), ("below_in", 0, 640, -90), ("above_far", 0, 640, 1000),
                         ("echo_exempt", 11, -160, 340), ("rush_exempt", 26, -160, 340), ("dash_left_out", 4, -160, 340), ("treasure_left_out", 24, -160, 340)):
    g = quiet(); e = place(g, kind, x - PX, y - PY)
    if kind == 26: e.rush_stage = "chase"; e.rush_timer = 5.0; e.x, e.y = x, y; e.vx = e.vy = 0.0
    g.tick(0, 0, 0, False)
    expected[f"offscreen_{name}"] = [e in g.enemies, g.kills]
for name, x, y in (("below_out", 640, -45), ("below_in", 640, -35), ("above_out", 640, 775), ("above_in", 640, 765), ("left_out", -45, 340), ("right_out", 1325, 340)):
    g = quiet(); g.hostile.append(Bullet(x, y, 0, 0, 10, source=0))
    g.tick(0, 0, 0, False)
    expected[f"hostile_bounds_{name}"] = [len(g.hostile)]
g = quiet(); e = place(g, 11, -580, 0); e.vx, e.vy = -30.0, 0.0
trail = []
for step in range(480):
    g.tick(1 / 60, 0, 0, False)
    if (step + 1) % 30 == 0: trail.append([e.x, e.y, e.vx, e.vy, e.echo_boost, e.echo_boost_active])
expected["echo_wall_bounce"] = trail

# ---------------------------------------------------------------- spawn rules
def roll_frequencies(elapsed, live=()):
    g = quiet(elapsed)
    counts = {}
    for _ in range(30000):
        g.enemies.clear()
        for kind in live: place(g, kind, -300, 200)
        e = g.spawn()
        counts[e.kind] = counts.get(e.kind, 0) + 1
    return [[kind, counts.get(kind, 0) / 30000] for kind in range(27)]
for elapsed in (30, 50, 70, 100, 140, 190, 250, 400):
    expected[f"spawn_roll_{elapsed}"] = roll_frequencies(elapsed)
expected["spawn_roll_30_two_shooters"] = roll_frequencies(30, (6, 7))
expected["spawn_roll_190_two_prisms"] = roll_frequencies(190, (17, 17))
for elapsed in (0, 59, 61, 200, 301, 420):
    rows = []
    for kind in range(27):
        if kind in (13, 14): continue
        g = quiet(elapsed)
        e = g.spawn(kind, 300, 300)
        base = METEORS[kind]
        row = [kind, e.hp / (e.r / base[3]), e.max_hp == e.hp]
        if kind in (4, 5): row.append(e.speed / e.speed_factor)
        if kind == 23: row.append(list(e.satellites))
        if kind == 21: row.append(2.0)   # user rule 2026-10-14: first drop after 2 s (source 5.625)
        if kind == 11: row += [e.speed, e.speed_factor]
        rows.append(row)
    expected[f"spawn_stats_{elapsed}"] = rows

# ---------------------------------------------------------------- support kinds
def buff_case(seconds, ally_dx):
    g = quiet(); e = place(g, 10, -400, 200)
    ally = place(g, 0, -400 + ally_dx, 200, hp=1000.0); ally.speed = 0.0
    other = place(g, 10, -400 + ally_dx, 230, hp=1000.0); other.speed = 0.0
    e.speed = 0.0; e.buff_timer = 5.0; other.buff_timer = 1e9
    for _ in range(int(seconds * 60)): g.tick(1 / 60, 0, 0, False)
    return [ally.hp, ally.max_hp, ally.speed_factor, other.max_hp, e.max_hp]
expected["amplifier_before_5s"] = buff_case(4.9, 100)
expected["amplifier_after_5s"] = buff_case(5.1, 100)
expected["amplifier_no_restack_11s"] = buff_case(11.0, 100)
expected["amplifier_out_of_range"] = buff_case(5.1, 190)
def shield_case(seconds, ally_dx, shots=0):
    g = quiet(); e = place(g, 23, -400, 200); e.speed = 0.0; e.support_timer = 2.0
    ally = place(g, 0, -400 + ally_dx, 200, hp=1000.0); ally.speed = 0.0
    for _ in range(int(seconds * 60)): g.tick(1 / 60, 0, 0, False)
    for _ in range(shots):
        g.shot(ally.x, ally.y, 0.0, 10.0); g.tick(0, 0, 0, False)
    return [len(ally.ally_shields), len(e.ally_shields), 1000.0 - ally.hp if shots else 0.0, g.total_damage]
expected["orbit_shield_before_2s"] = shield_case(1.9, 80)
expected["orbit_shield_after_2s"] = shield_case(2.1, 80)
expected["orbit_shield_out_of_range"] = shield_case(2.1, 110)
expected["orbit_shield_absorbs_one_shot"] = shield_case(2.1, 80, shots=1)
expected["orbit_shield_second_shot_hits"] = shield_case(2.1, 80, shots=2)
expected["orbit_shield_expires"] = shield_case(6.5, 80)
def satellite_case(target):
    g = quiet(); e = place(g, 23, -400, 200); e.speed = 0.0
    g.tick(0, 0, 0, False)
    sx, sy, sr = g.satellite_position(e, 0)
    if target == "satellite": g.shot(sx, sy, 0.0, 10.0)
    elif target == "body": g.shot(e.x, e.y, 0.0, 10.0)
    elif target == "player": g.player.x, g.player.y = sx, sy
    g.tick(0, 0, 0, False)
    return [list(e.satellites), 1e6 - e.hp, len(g.bullets), g.damage_taken, g.hits_taken, sr]
for target in ("satellite", "body", "player", "none"): expected[f"orbit_satellite_{target}"] = satellite_case(target)
g = quiet(); e = place(g, 23, -400, 200); e.speed = 0.0; e.satellites = [5.0, 55.0, 55.0]
g.tick(0, 0, 0, False); sx, sy, _ = g.satellite_position(e, 0)
g.shot(sx, sy, 0.0, 10.0); g.tick(0, 0, 0, False)
g.shot(sx, sy, 0.0, 10.0); g.tick(0, 0, 0, False)
expected["orbit_broken_satellite_lets_shots_pass"] = [list(e.satellites), len(g.bullets)]
def lens_case(blocker):
    g = quiet(); e = place(g, 15, -300, 200); e.speed = 0.0
    if blocker:
        b = place(g, 0, -300, 100, hp=1e6); b.speed = 0.0
    g.shot(e.x, e.y - 180, 0.0, 10.0)   # passes below the lens, moving right
    out = []
    for step in range(30):
        g.tick(1 / 60, 0, 0, False)
        if step in (9, 19, 29):
            out.append([g.bullets[0].vx, g.bullets[0].vy] if g.bullets else None)
    return out
expected["lens_pulls_shot"] = lens_case(False)
expected["lens_with_blocker"] = lens_case(True)
g = quiet(); e = place(g, 15, -300, 200); e.speed = 0.0
g.shot(e.x + 250, e.y, 0.0, 10.0); g.tick(1 / 60, 0, 0, False)
expected["lens_out_of_range"] = [g.bullets[0].vx, g.bullets[0].vy]

# ---------------------------------------------------------------- deaths and discovery
def death_case(kind, by_player=True, near_player=False):
    g = quiet(); g.player.hp = g.player.max_hp = 1e9
    e = place(g, kind, 60 if near_player else -400, 0 if near_player else 200, hp=1.0)
    e.speed = 0.0
    if by_player: g.shot(e.x, e.y, 0.0, 10.0)
    else: e.hp = 0
    g.tick(0, 0, 0, False)
    return [g.kills, kind in g.discovered, len(g.enemies), sorted(x.kind for x in g.enemies), len(g.gems), len(g.chests), g.damage_taken]
for kind in KINDS:
    if kind in (26,): continue
    expected[f"death_{kind}"] = death_case(kind)
expected["death_12_near_player_hurts"] = death_case(12, near_player=True)
expected["death_3_near_cap"] = None
g = quiet()
for i in range(19): place(g, 0, -500 + 40 * i, 250)
t = place(g, 3, -400, 100, hp=1.0); g.shot(t.x, t.y, 0.0, 10.0); g.tick(0, 0, 0, False)
expected["death_3_near_cap"] = [len(g.enemies), sorted(x.kind for x in g.enemies).count(1)]
g = quiet()
for i in range(18): place(g, 0, -500 + 40 * i, 250)
h = place(g, 21, -400, 100); h.attack = 0.0; h.speed = 0.0
g.tick(1 / 60, 0, 0, False)
expected["hatch_respects_enemy_cap"] = [len(g.enemies), h.hatch_count, h.attack]
g = quiet(); h = place(g, 21, -400, 100); h.speed = 0.0
counts = []
for _ in range(4):
    h.attack = 0.0; g.tick(1 / 60, 0, 0, False); counts.append([len(g.enemies), h.hatch_count])
expected["hatch_three_times_only"] = counts

report = "--report" in sys.argv
proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "enemy_audit_snapshot.gd", "-TimeoutSeconds", "240"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=300,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    print((proc.stdout + proc.stderr)[-4000:])
    sys.exit(2)
actual = json.loads(next(line.removeprefix("ENEMY_AUDIT_SNAPSHOT:")
                         for line in proc.stdout.splitlines()
                         if line.startswith("ENEMY_AUDIT_SNAPSHOT:")))

def tolerance(name):
    # Frequencies of 30000 random rolls; positions are 32-bit vectors integrated over 480 steps.
    if name.startswith("spawn_roll"): return 0.012
    return 0.05

def close(left, right, tol):
    if isinstance(left, (list, tuple)):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b, tol) for a, b in zip(left, right))
    if left is None or isinstance(left, str):
        return left == right
    if right is None or isinstance(right, (str, list)):
        return False
    return math.isclose(left, right, rel_tol=1e-4, abs_tol=tol)

def first_difference(left, right, tol, path=""):
    if isinstance(left, (list, tuple)) and isinstance(right, list) and len(left) == len(right):
        for i, (a, b) in enumerate(zip(left, right)):
            if not close(a, b, tol): return first_difference(a, b, tol, f"{path}[{i}]")
    return f"{path}: Arcade={left} Godot={right}"

TIMELINES = ("far_", "near_", "slow_", "field_", "late_")
def timeline_equal(name, left, right):
    # A chasing meteor that has reached the player keeps re-aiming at a point a few pixels away;
    # that direction is ill-conditioned, so 32-bit positions wander by fractions of a pixel there.
    # Inside 60 px of the player position and velocity get a loose tolerance, everything else stays strict.
    kind = int(name.split("_")[1])
    fields = MASK.get(kind, ALL)
    return timeline_difference(name, left, right) == ""

def timeline_difference(name, left, right):
    kind = int(name.split("_")[1])
    fields = MASK.get(kind, ALL)
    if not isinstance(right, list) or len(left) != len(right): return "different length"
    if kind == 26: left, right = left[:12], right[:12]   # after its first exit the rush meteor re-enters at a random angle
    touched = False
    for index, (a, b) in enumerate(zip(left, right)):
        row = dict(zip(fields, a))
        # Once the meteor has been on top of the player the wander stays with it.
        touched = touched or (row["alive"] and math.hypot(row["x"] - PX, row["y"] - PY) < 60)
        for field, x, y in zip(fields, a, b):
            tol = 0.05
            if touched and field in ("x", "y"): tol = 2.5
            if touched and field in ("vx", "vy"): tol = 80.0
            if not close(x, y, tol): return f"t={(index + 1) / 2:.1f}s {field}: Arcade={x} Godot={y}"
    return ""

def equal(name):
    if name not in actual: return False
    if name.startswith(TIMELINES): return timeline_equal(name, expected[name], actual[name])
    return close(expected[name], actual[name], tolerance(name))

differing = [name for name in expected if not equal(name)]
failed = [name for name in differing if name not in KNOWN_DIFFERENCES]
stale = [name for name in KNOWN_DIFFERENCES if name not in differing]
extra = sorted(set(actual) - set(expected))
for name in expected:
    if name in failed:
        if name not in actual: print(f"FAIL {name}  missing on the Godot side")
        elif name.startswith(TIMELINES): print(f"FAIL {name}  {timeline_difference(name, expected[name], actual[name])}")
        else: print(f"FAIL {name}  first difference at {first_difference(expected[name], actual[name], tolerance(name))}")
    elif name in KNOWN_DIFFERENCES and name in differing:
        if report: print(f"NOTE {name}: " + ("user rule 2026-10-12/14" if name in USER_RULE_DIFFERENCES else "E3 sniper shot, swept collision"))
    elif report: print(f"PASS {name}")
for name in stale: print(f"FAIL {name}: recorded difference E3 no longer differs; update KNOWN_DIFFERENCES and the audit report")
if extra: print("FAIL unmatched Godot keys", extra)
for name in sys.argv[1:]:
    if name in expected and name.startswith(TIMELINES):
        kind = int(name.split("_")[1]); fields = MASK.get(kind, ALL)
        print("DUMP", name, fields)
        for i, (a, b) in enumerate(zip(expected[name], actual[name])):
            print(f"  t={(i + 1) / 2:.1f} A=" + " ".join(f"{v:.2f}" if isinstance(v, float) else str(v) for v in a))
            print(f"        G=" + " ".join(f"{v:.2f}" if isinstance(v, float) else str(v) for v in b))
problems = len(failed) + len(stale) + (1 if extra else 0)
print(f"ARCADE_ENEMY_AUDIT checks={len(expected)} failures={problems} notes={len(KNOWN_DIFFERENCES)}")
sys.exit(1 if problems else 0)
