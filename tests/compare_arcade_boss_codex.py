"""Differential check of boss codex text, phase thresholds and music selection.

Run with python -I -B tests/compare_arcade_boss_codex.py.
Godot is launched only through Run-QuietTest.ps1; nothing here opens a window
or an audio device. The music rule lives inline in main.py on_update, so the
exact source lines are extracted and executed against a stand-in object
instead of being retyped here.
"""
import json
import math
from pathlib import Path
import re
import subprocess
import sys
import textwrap
import types

project = Path(__file__).resolve().parents[1]
source = project / "reference/arcade"
sys.path.insert(0, str(source))
from engine import Game
import panels

expected = {}

# 1. Codex text is the source ENEMIES entry.
for kind in (13, 14):
    expected[f"codex_{kind}"] = panels.ENEMIES[kind]

# 2. Phase thresholds measured from the source simulation: lower the boss HP in
#    small steps and record the HP ratio at which each phase starts.
def quiet(kind):
    g = Game(77); g.elapsed = 320
    g.spawn_timer = g.treasure_next = g.rush_next = math.inf
    g.boss_spawned = g.final_spawned = True
    p = g.player; p.x, p.y, p.hp, p.max_hp, p.shield, p.invincible = 900, 400, 1000000, 1000000, 0, 100
    e = g.spawn(kind, 300, 400); e.speed = e.vx = e.vy = 0
    e.screen_time, e.age, e.attack = 3, 2.7, 100
    e.special_timer = e.summon_timer = e.mid_barrage_timer = math.inf
    return g, e
for kind in (13, 14):
    g, e = quiet(kind); starts = []
    for percent in range(100, 0, -1):
        before = e.phase
        e.hp = e.max_hp * percent / 100
        e.attack = 100; e.special_timer = e.summon_timer = e.mid_barrage_timer = math.inf
        g.tick(0, 0, 0, False)
        if e.phase != before: starts.append(percent)
    expected[f"phase_starts_{kind}"] = starts

# 3. Music key: execute the source selection lines for a grid of times and boss states.
main_text = (source / "main.py").read_text(encoding="utf-8")
match = re.search(r"^( *)final_boss=any\(.*?\n(?=\1self\.set_music\(music_key\))", main_text, flags=re.S | re.M)
if not match:
    raise RuntimeError("music selection block not found in main.py")
snippet = textwrap.dedent(match.group(0))
def source_key(elapsed, kinds):
    game = types.SimpleNamespace(elapsed=elapsed, enemies=[types.SimpleNamespace(kind=k) for k in kinds])
    scope = {"self": types.SimpleNamespace(game=game)}
    exec(snippet, {}, scope)
    return scope["music_key"]
times = [0, 59.99, 60, 89.99, 90, 119.99, 120, 179.99, 180, 239.99, 240, 299.99, 300, 359.99, 360, 600, 660]
for name, kinds in (("none", ()), ("mid", (0, 13)), ("final", (14, 2)), ("both", (13, 14))):
    expected[f"music_{name}"] = [source_key(t, kinds) for t in times]

proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "boss_codex_snapshot.gd", "-TimeoutSeconds", "30"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=45,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    raise RuntimeError(proc.stdout + proc.stderr)
actual = json.loads(next(line.removeprefix("BOSS_CODEX_SNAPSHOT:")
                         for line in proc.stdout.splitlines()
                         if line.startswith("BOSS_CODEX_SNAPSHOT:")))

def same(left, right):
    if isinstance(left, (list, tuple)):
        return isinstance(right, list) and len(left) == len(right) and all(same(a, b) for a, b in zip(left, right))
    if isinstance(left, str):
        return left == right
    return not isinstance(right, (str, list)) and math.isclose(left, right, rel_tol=0, abs_tol=1e-9)

failed = [name for name, value in expected.items() if name not in actual or not same(value, actual[name])]
for name in failed:
    print(f"FAIL {name}: Arcade={expected[name]!r} Godot={actual.get(name)!r}")
print(f"ARCADE_BOSS_CODEX_DIFFERENTIAL checks={len(expected)} failures={len(failed)}")
sys.exit(bool(failed))
