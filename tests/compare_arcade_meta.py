"""Differential check of run statistics, badges and the saved-record fields (P5-01).

Run with python -I -B tests/compare_arcade_meta.py [--report].
Godot is launched only through Run-QuietTest.ps1. No score file is read or
written on either side: storage is tested separately with temporary paths.
The record assembled in main.py save() is produced by executing the exact
source lines against a stand-in object, not by retyping them.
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
from engine import Game, Bullet
from upgrades import UPGRADES, BY_ID
import badges as B

PX, PY = 640.0, 340.0

def quiet(elapsed=0.0):
    g = Game(77)
    g.spawn_timer = g.treasure_next = g.rush_next = math.inf
    g.boss_spawned = g.final_spawned = True
    g.elapsed = elapsed
    p = g.player
    p.x, p.y, p.invincible = PX, PY, 0.0
    p.stats["crit"] = -0.05
    p.stats["buff_drop"] = -1.0
    g.mouse = (PX, PY)
    return g

def enemy(g, dx, dy, hp=1.0, kind=0):
    e = g.spawn(kind, PX + dx, PY + dy)
    e.hp = e.max_hp = hp
    e.r = 20.0
    e.speed = e.vx = e.vy = 0
    return e

def items(d):
    return sorted([str(k), v] for k, v in d.items())

expected = {}

# ---------------------------------------------------------------- badges
expected["badge_ids"] = [[b.id, b.metric, list(b.thresholds), b.lower_is_better] for b in B.BADGES]
expected["tier_names"] = list(B.TIER_NAMES)
for b in B.BADGES:
    values = [None, 0]
    for need in b.thresholds: values += [need - 1, need, need + 1]
    values += [10 ** 9]
    expected[f"tiers_{b.id}"] = [B.tier_for(b, v) for v in values]
    expected[f"next_{b.id}"] = [B.next_requirement(b, tier) for tier in range(6)]
    expected[f"format_{b.id}"] = [B.format_value(b, v) for v in (None, 0, 7, 1234, 1234567, 59.96, 120.04)]
metrics_low = dict(score=9999, elapsed=179.99, kills=99, damage=24999, max_combo=49, mid_boss_time=None,
                   final_boss_time=None, rush_kills=0, chests_opened=0, high_cards=0, powers_collected=1, level=9)
metrics_mid = dict(score=70000, elapsed=450.0, kills=500, damage=200000, max_combo=300, mid_boss_time=65.0,
                   final_boss_time=135.0, rush_kills=4, chests_opened=6, high_cards=6, powers_collected=10, level=30)
metrics_top = dict(score=280000, elapsed=780.0, kills=1500, damage=1000000, max_combo=1500, mid_boss_time=30.0,
                   final_boss_time=65.0, rush_kills=15, chests_opened=18, high_cards=18, powers_collected=25, level=60)
metrics_slow_boss = dict(metrics_mid, mid_boss_time=120.01, final_boss_time=240.0)
for name, metrics in (("low", metrics_low), ("mid", metrics_mid), ("top", metrics_top), ("slow_boss", metrics_slow_boss), ("empty", {})):
    expected[f"evaluate_{name}"] = items(B.evaluate(metrics))

ROWS = [
    dict(id="b", name="11111 가", date="2026-01-02T10:00:00", score=5, time=1.0, badges=dict(score=5, kills=5)),
    dict(id="a", name="22222 나", date="2026-01-01T10:00:00", score=5, time=1.0, badges=dict(score=5)),
    dict(id="c", name="11111 가", date="2026-01-03T10:00:00", score=5, time=1.0, badges=dict(score=5, combo=5)),
    dict(id="d", name="33333 다", date="2026-01-03T10:00:00", score=5, time=1.0, badges=dict(kills=4, level=5)),
    dict(id="f", name="55555 마", date="2026-01-03T10:00:00", score=5, time=1.0, badges=dict(level=5)),
    dict(id="e", name="44444 라", date="", score=5, time=1.0, badges=None),
]
CURRENT = dict(score=5, kills=5, combo=5, level=5, rush=4)
for who in ("22222 나", "11111 가", "33333 다", "55555 마", "99999 새"):
    expected[f"red_orders_{who.split()[0]}"] = items(B.assign_red_orders(CURRENT, ROWS, who))
expected["red_orders_no_rows"] = items(B.assign_red_orders(CURRENT, [], "99999 새"))
expected["red_orders_no_special"] = items(B.assign_red_orders(dict(score=4), ROWS, "22222 나"))

# ---------------------------------------------------------------- counters
def hurt_series():
    g = quiet(); p = g.player; p.hp = 100.0; p.shield = 25.0; p.stats["shield"] = 25.0
    out = []
    def snap(): out.append([g.damage_taken, g.shield_absorbed, g.hits_taken, g.phase_blocks, g.combo_breaks, g.combo, p.hp, p.shield])
    g.combo = 3
    g.hurt(10.0); snap()                 # shield, partial
    p.invincible = 0; g.hurt(40.0); snap()   # shield break, overflow blocked
    p.invincible = 0; g.hurt(30.0); snap()   # HP hit, combo broken
    p.invincible = 0; g.hurt(5.0); snap()    # HP hit, no combo
    p.invincible = 0; g.phase_charges = 1; g.combo = 4; g.hurt(50.0); snap()   # phase block
    p.invincible = 0; g.combo_guards = 1; g.hurt(7.5); snap()                  # guarded combo
    p.invincible = 0; g.hurt(2.5); snap()                                      # combo broken now
    return out
expected["hurt_counters"] = hurt_series()
def heal_cases():
    out = {}
    g = quiet(); g.player.hp = 50.0; g.player.stats["regen"] = 2.0; g.player.invincible = 100
    for _ in range(60): g.tick(1 / 60, 0, 0, False)
    out["regen"] = [g.healed, g.player.hp]
    g = quiet(); g.player.hp = 99.5; g.player.stats["regen"] = 5.0
    g.tick(1.0, 0, 0, False)
    out["regen_capped"] = [g.healed, g.player.hp]
    g = quiet(); g.player.hp = 90.0
    g.collect_buff("repair"); g.collect_buff("repair")
    out["repair"] = [g.healed, g.player.hp]
    g = quiet(); g.player.hp = 50.0; g.player.stats["leech"] = 3
    t = enemy(g, -240, 60); g.shot(t.x, t.y, 0.0, 10.0); g.tick(0, 0, 0, False)
    out["leech"] = [g.healed, g.player.hp]
    g = quiet(); g.player.hp = 95.0
    t = enemy(g, -240, 60, kind=24); g.shot(t.x, t.y, 0.0, 10.0); g.tick(0, 0, 0, False)
    out["treasure"] = [g.healed, g.player.hp]
    g = quiet(); g.player.hp = 50.0; g.player.stats["creation"] = 1
    t = enemy(g, -240, 60); g.shot(t.x, t.y, 0.0, 10.0); g.tick(0, 0, 0, False)
    out["creation"] = [g.healed, g.player.hp]
    g = quiet(); g.level = 30; g.player.hp = 40.0
    g.apply(BY_ID["heart"]); g.apply(next(u for u in UPGRADES if u.effect == "hp"))
    out["cards_do_not_count"] = [g.healed, g.player.hp]
    g = quiet(); g.player.hp = 3.0; g.player.stats["revive"] = 1
    g.hurt(50.0)
    out["revive_does_not_count"] = [g.healed, g.player.hp, g.damage_taken, g.hits_taken]
    return out
for key, value in heal_cases().items(): expected[f"heal_{key}"] = value

g = quiet(100.0)
for kind in (0, 0, 3, 26, 12):
    t = enemy(g, -400 + 5 * len(g.enemies), 150 + 40 * len(g.enemies), kind=kind)
foes = list(g.enemies)
for t in foes: g.shot(t.x, t.y, 0.0, 10.0)
g.tick(0, 0, 0, False)
expected["kills_by_kind"] = [items(g.kills_by_kind), g.rush_kills, g.kills, g.mid_boss_time, g.final_boss_time]
for kind, started, now in ((13, 180.0, 221.5), (14, 341.5, 400.25)):
    g = quiet(now)
    if kind == 13: g.mid_boss_started_at = started
    else: g.final_boss_started_at = started
    b = g.spawn(kind, PX - 300, PY + 100); b.speed = b.vx = b.vy = 0; b.hp = 1
    b.attack = 100; b.special_timer = b.summon_timer = b.mid_barrage_timer = math.inf
    if kind == 14: b.phase = 3
    g.shot(b.x, b.y, 0.0, 10.0); g.tick(0, 0, 0, False)
    expected[f"boss_time_{kind}"] = [g.mid_boss_time, g.final_boss_time, items(g.kills_by_kind), g.rush_kills]
g = quiet(); g.player.stats["xp"] = 0.5
g.gems.append([PX + 10, PY, 10, 0.0, 0.0, 0.0]); g.gems.append([PX - 10, PY, 4, 0.0, 0.0, 0.0])
g.tick(0, 0, 0, False)
expected["xp_gained"] = [g.xp_gained, g.orbs_collected, g.xp]
g = quiet(); g.level = 30
tiered = {t: [u for u in UPGRADES if u.tier == t] for t in range(7)}
picks = [tiered[0][0], tiered[3][0], tiered[4][0], tiered[4][1], tiered[5][0], tiered[6][0]]
for u in picks: g.apply(u)
g.apply_special(BY_ID["special_combo"]); g.apply_special(BY_ID["special_combo"])
expected["high_cards"] = [g.high_cards, sum(g.owned.values()), len(g.owned)]
g = quiet(); g.level = 3
for _ in range(3):
    g.cards = []; g.xp = g.next_xp; g.tick(0, 0, 0, False)
expected["draw_count"] = [g.draw_count, g.level]

# ---------------------------------------------------------------- run metrics and saved record
def staged_game():
    g = quiet(187.456)
    g.score = 123456; g.kills = 321; g.total_damage = 98765.9; g.max_combo = 77; g.level = 23
    g.mid_boss_time = 42.56; g.final_boss_time = None; g.rush_kills = 3; g.chests_opened = 4
    g.high_cards = 5; g.powers_collected = 6; g.healed = 33.7
    g.started_at = "2026-10-12T19:00:00"; g.ended_at = "2026-10-12T19:03:07"
    by_tier = {t: [u for u in UPGRADES if u.tier == t] for t in range(8)}
    g.owned = {by_tier[2][0].id: 3, by_tier[4][0].id: 2, by_tier[4][1].id: 1, by_tier[5][0].id: 1,
               by_tier[6][0].id: 1, "special_combo": 2, "not_a_card": 1}
    return g
g = staged_game()
metrics = B.run_metrics(g)
run_badges = B.evaluate(metrics)
expected["run_metrics"] = items(metrics)
expected["run_badges"] = items(run_badges)
main_text = (source / "main.py").read_text(encoding="utf-8")
match = re.search(r"^( *)tiers=\[BY_ID\[k\]\.tier.*?badge_orders=self\.badge_orders\)\n", main_text, flags=re.S | re.M)
if not match:
    raise RuntimeError("save() record block not found in main.py")
snippet = textwrap.dedent(match.group(0))
def source_record(game, student_id, name, rows):
    me = types.SimpleNamespace(game=game, student_id=student_id, name=name, rows=rows, run_badges=B.evaluate(B.run_metrics(game)))
    scope = {"self": me, "BY_ID": BY_ID, "assign_red_orders": B.assign_red_orders, "run_metrics": B.run_metrics}
    exec(snippet, scope)
    return scope["participant"], scope["meta"]
participant, meta = source_record(g, "12345", "  홍길동 ", ROWS)
expected["record_participant"] = [participant]
expected["record_meta"] = [[k, items(v) if isinstance(v, dict) else v] for k, v in sorted(meta.items())]
g2 = staged_game(); g2.score = 300000; g2.max_combo = 2000
participant2, meta2 = source_record(g2, "11111", "가", ROWS)
expected["record_meta_with_orders"] = [participant2, items(meta2["badges"]), items(meta2["badge_orders"])]

# ---------------------------------------------------------------- result and ranking screens (logic only)
# main.py is imported for its methods only; MeteorWindow is never instantiated, so no window opens.
import main as M
W = M.MeteorWindow
expected["stat_time"] = [W.stat_time(v) for v in (None, 0, 5.04, 59.96, 60, 125.37, 600.0, 3599.99)]
def report_game():
    g = staged_game()
    g.shots_fired = 4321; g.damage_taken = 250.5; g.shield_absorbed = 99.5; g.hits_taken = 17; g.phase_blocks = 2
    g.combo_breaks = 3; g.xp_gained = 5432.5; g.orbs_collected = 210; g.kills_by_kind = {0: 40, 3: 55, 12: 55, 1: 7}
    g.player.max_hp = 325.0; g.player.stats["shield"] = 60.0; g.final_boss_time = 131.25
    return g
g = report_game()
view = types.SimpleNamespace(run_badges=B.evaluate(B.run_metrics(g)), stat_time=W.stat_time)
expected["result_stat_groups"] = [[title, [list(pair) for pair in rows]] for title, rows in W.result_stat_groups(view, g)]
g = quiet(0.0)
view = types.SimpleNamespace(run_badges=B.evaluate(B.run_metrics(g)), stat_time=W.stat_time)
expected["result_stat_groups_empty_run"] = [[title, [list(pair) for pair in rows]] for title, rows in W.result_stat_groups(view, g)]

RANK_ROWS = [
    dict(id="r1", name="A", score=500, time=100.0, level=5, date="2026-01-01T10:00:00", badges=dict(score=1, mid_speed=3, survival=0), mid_boss_time=60.0),
    dict(id="r2", name="B", score=900, time=50.0, level=9, date="2026-01-02T10:00:00", badges=dict(score=2, mid_speed=5, survival=0), mid_boss_time=25.0),
    dict(id="r3", name="C", score=900, time=40.0, level=9, date="2026-01-03T10:00:00", badges=dict(score=2, mid_speed=5, survival=0), mid_boss_time=29.0),
    dict(id="r4", name="D", score=900, time=40.0, level=12, date="2026-01-01T09:00:00"),
    dict(id="r5", name="E", score=100, time=400.0, level=2, date="2026-01-05T10:00:00", badges={}, mid_boss_time=None),
    dict(id="r6", name="F", score=100, time=400.0, level=2, date="2026-01-04T10:00:00", badges=dict(score=0, mid_speed=0, survival=2)),
    dict(id="r7", name="G", score=0, time=0.0, date=""),
]
def ranked(tab, badge_index=0):
    view = types.SimpleNamespace(rows=RANK_ROWS, rank_tab=tab, rank_badge_index=badge_index, row_metric=W.row_metric)
    view.row_badges = lambda row: W.row_badges(view, row)
    return [row["id"] for row in W.ranking_rows(view)]
for tab in (0, 1, 2): expected[f"ranking_tab_{tab}"] = ranked(tab)
for index, badge in enumerate(B.BADGES): expected[f"ranking_badge_{badge.id}"] = ranked(3, index)
view = types.SimpleNamespace(row_metric=W.row_metric)
expected["row_badges_fallback"] = [items(W.row_badges(view, row)) for row in RANK_ROWS]
expected["row_has_special"] = [W.row_has_special(types.SimpleNamespace(row_badges=lambda r: W.row_badges(view, r)), row) for row in RANK_ROWS]

def result_action_trace():
    me = types.SimpleNamespace(clock=0.0, last_submit=-10.0, result_page="stats", saved=False, state="result",
                               input_stage="id", student_id="", name="", message="")
    def save():
        me.saved = True; me.result_page = "stats"; me.message = "기록 저장 완료 · 현재 1위"
    me.save = save
    trace = []
    def press(clock, **changes):
        me.clock = clock
        for key, value in changes.items(): setattr(me, key, value)
        W.result_action(me)
        trace.append([me.result_page, me.input_stage, me.message, me.saved, me.state])
    press(0.0)                           # stats -> identity
    press(0.1)                           # ignored: second ENTER within 0.25 s
    press(0.5)                           # empty ID
    press(1.0, student_id="1234")        # four digits
    press(1.5, student_id="12345")       # -> name stage
    press(1.6)                           # ignored
    press(2.0)                           # empty name
    press(2.5, name="   ")               # blank name
    press(3.0, name="홍길동")             # saved
    press(3.1)                           # ignored
    press(3.5)                           # -> menu
    return trace
# P0-03 (MASTER_PLAN_V2): the game dropped the Arcade's five-digit student-ID step for a nickname alone, so the
# result_action trace is no longer an Arcade parity check; tests/event_meta_gate_test.gd covers the new flow.

report = "--report" in sys.argv
proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "event_meta_snapshot.gd", "-TimeoutSeconds", "60"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=90,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    print(proc.stdout + proc.stderr)
    sys.exit(2)
actual = json.loads(next(line.removeprefix("EVENT_META_SNAPSHOT:")
                         for line in proc.stdout.splitlines()
                         if line.startswith("EVENT_META_SNAPSHOT:")))

def close(left, right):
    if isinstance(left, (list, tuple)):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b) for a, b in zip(left, right))
    if left is None or isinstance(left, str):
        return left == right
    if right is None or isinstance(right, (str, list)):
        return False
    return math.isclose(left, right, rel_tol=1e-9, abs_tol=1e-6)

failed = [name for name, value in expected.items() if name not in actual or not close(value, actual[name])]
extra = sorted(set(actual) - set(expected))
for name in expected:
    if name in failed: print(f"FAIL {name}\n  Arcade={expected[name]}\n  Godot ={actual.get(name)}")
    elif report: print(f"PASS {name}")
if extra: print("FAIL unmatched Godot keys", extra)
problems = len(failed) + (1 if extra else 0)
print(f"ARCADE_META_DIFFERENTIAL checks={len(expected)} failures={problems}")
sys.exit(1 if problems else 0)
