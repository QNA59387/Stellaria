"""P2-02 audit: card, buff and progression logic against the Arcade source.

Run with python -I -B tests/compare_arcade_cards.py [--report].
Godot is launched only through Run-QuietTest.ps1. Every key compares one
RNG-independent behavior. Since P2-03 the comparison is strict: the exit code
is 1 for any difference except the keys in KNOWN_NOTES, which are the recorded
no-fix differences N1-N3 of docs/ai/P2-02_CARD_AUDIT.md and must keep
differing (a note that starts matching is reported too). `--report` prints
every key with PASS/FAIL/NOTE.

Coordinates: Arcade is y-up. A point (x, 340 + dy) here is (x, 380 - dy) in
Godot; the player sits at (640, 340) / (640, 380). Velocities report vy with
the Arcade sign.
"""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference/arcade"))
from engine import Game, Bullet, combo_multiplier, BUFF_DATA
from upgrades import UPGRADES, BY_ID, tier_probabilities

NORMAL = [u for u in UPGRADES if u.tier < 7]
KNOWN_NOTES = {
    "impact_incendiary_dot_expires": "N1: Godot clamps the last burn tick to the remaining burn time",
    "impact_shrapnel_4": "N3: fragment angles are mirrored in y-down space; rank 4 is unreachable (cap 3)",
    "buff_pickup_at_60": "N2: a pickup is collected one tick earlier (distance checked after the pull)",
}
PX, PY = 640.0, 340.0

def quiet(elapsed=0.0):
    g = Game(77)
    g.spawn_timer = g.treasure_next = g.rush_next = math.inf
    g.boss_spawned = g.final_spawned = True
    g.elapsed = elapsed
    p = g.player
    p.x, p.y, p.invincible = PX, PY, 1000.0
    p.stats["crit"] = -0.05  # crit chance exactly 0: damage is deterministic
    g.mouse = (PX, PY)
    g.drone_timer = 0.0
    return g

def enemy(g, dx, dy, hp=1000.0, kind=0, r=20.0):
    e = g.spawn(kind, PX + dx, PY + dy)
    e.hp = e.max_hp = hp
    e.r = r
    e.speed = e.vx = e.vy = 0
    return e

def stats_of(g):
    return sorted([k, v] for k, v in g.player.stats.items() if v != 0 and k != "crit")

expected = {}

# ---------------------------------------------------------------- A. apply
for u in NORMAL:
    g = quiet(); g.level = 30; g.elapsed = 130.0
    p = g.player; p.hp = 40.0; p.invincible = 0.0
    for _ in range(u.cap): g.apply(u)
    # crit is forced to -0.05 by quiet(); the last element reports what the card added to it (P2-04 R3).
    expected[f"apply_{u.id}"] = [stats_of(g), p.max_hp, p.hp, p.shield, p.invincible, g.owned.get(u.id, 0), g.luck_multiplier, round(p.stats["crit"] + 0.05, 9)]
g = quiet(); g.level = 30; g.shield_lock = 5.0; g.player.shield = 3.0
for card_id in ("shield_0", "aegis", "ruler"):
    if card_id in BY_ID: g.apply(BY_ID[card_id])
expected["apply_shield_cards_while_locked"] = [g.player.shield, g.player.stats["shield"]]
for card_id in ("judgment", "cataclysm"):
    g = quiet(); g.level = 30
    foes = [enemy(g, -300 + 60 * i, 100, hp=5000.0) for i in range(12)]
    g.apply(BY_ID[card_id])
    expected[f"apply_{card_id}_on_enemies"] = [sum(1 for e in foes if e.hp < 5000.0), sorted({round(5000.0 - e.hp, 4) for e in foes})]

# ---------------------------------------------------------------- B. firing
def fire_case(**setup):
    g = quiet(); s = g.player.stats
    for key, value in setup.pop("stats", {}).items(): s[key] = value
    for key, value in setup.pop("buffs", {}).items(): g.active_buffs[key] = value
    if "hp" in setup: g.player.hp = setup["hp"]
    enemy(g, 300, 0)
    g.mouse = (PX + 300, PY); g.fire_timer = 0.0
    g.tick(0, 0, 0, True)
    shots = sorted([round(b.vx, 4), round(b.vy, 4), b.damage, b.r, b.pierce] for b in g.bullets)
    return [len(g.bullets), g.fire_timer, shots]
expected["fire_base"] = fire_case()
for rate in (0.12, 1.0, 3.0, 5.0): expected[f"fire_rate_{rate}"] = fire_case(stats={"rate": rate})[:2]
for shots in (1, 2, 6, 9): expected[f"fire_shots_{shots}"] = fire_case(stats={"shots": shots})
expected["fire_triple_buff"] = fire_case(buffs={"triple": 5.0})
expected["fire_triple_buff_capped"] = fire_case(stats={"shots": 6}, buffs={"triple": 5.0})[:1]
for value in (0.12, 0.54, 2.7): expected[f"fire_velocity_{value}"] = fire_case(stats={"velocity": value})
for value in (1, 3): expected[f"fire_plasma_{value}"] = fire_case(stats={"plasma": value})
for value in (1, 3, 7): expected[f"fire_pierce_{value}"] = fire_case(stats={"pierce": value})
expected["fire_pierce_buff"] = fire_case(stats={"pierce": 1}, buffs={"pierce": 5.0})
for value in (0.1, 0.9, 2.5): expected[f"fire_damage_{value}"] = fire_case(stats={"damage": value})
expected["fire_overcharge"] = fire_case(buffs={"overcharge": 5.0})
expected["fire_rage_low_hp"] = fire_case(stats={"rage": 1}, hp=39.0)
expected["fire_rage_at_threshold"] = fire_case(stats={"rage": 1}, hp=40.0)
expected["fire_rage_overcharge_damage"] = fire_case(stats={"rage": 1, "damage": 1.0}, buffs={"overcharge": 5.0}, hp=10.0)

# ---------------------------------------------------------------- C. bullet impact
LAYOUT = ((0, 0), (40, 0), (0, 100), (160, 0), (0, -260))  # target, then neighbours at 40, 100, 160, 260
def impact_case(stats=None, target_hp=1000.0, target_max=1000.0, ticks=(0,), damage=10.0, burning=False):
    g = quiet(); s = g.player.stats
    for key, value in (stats or {}).items(): s[key] = value
    foes = [enemy(g, -240 + dx, 60 + dy) for dx, dy in LAYOUT]
    foes[0].hp, foes[0].max_hp = target_hp, target_max
    if burning: foes[0].burn, foes[0].burn_time = 0.0, 2.0
    g.shot(foes[0].x, foes[0].y, 0.0, damage)
    for dt in ticks: g.tick(dt, 0, 0, False)
    t = foes[0]
    return [[e.hp for e in foes], g.total_damage, len(g.bullets), [t.vx, t.vy], [t.burn, t.burn_time],
            sorted([round(b.vx, 3), round(b.vy, 3), b.damage, b.r, b.pierce, b.rebound] for b in g.bullets)]
expected["impact_plain"] = impact_case()
expected["impact_overkill_total_damage"] = impact_case(target_hp=3.0)
expected["impact_burning_target"] = impact_case(burning=True)
for rank in (1, 2, 3): expected[f"impact_missile_{rank}"] = impact_case({"missile": rank})
for rank in (1, 3, 6): expected[f"impact_cascade_{rank}"] = impact_case({"cascade": rank})
for rank in (1, 2, 6): expected[f"impact_incendiary_{rank}"] = impact_case({"incendiary": rank})
expected["impact_incendiary_dot_1s"] = impact_case({"incendiary": 2}, ticks=(0, 0.5, 0.5))
expected["impact_incendiary_dot_expires"] = impact_case({"incendiary": 2}, ticks=(0, 1.0, 1.0, 1.0, 1.0))
for rank, ratio in ((1, 0.14), (1, 0.16), (2, 0.19), (2, 0.21), (3, 0.24), (5, 0.29), (5, 0.31)):
    expected[f"impact_execute_{rank}_{ratio}"] = impact_case({"execute": rank}, target_hp=1000 * ratio + 10, target_max=1000.0)
for rank in (1, 2, 3): expected[f"impact_knockback_{rank}"] = impact_case({"knockback": rank})
for rank in (1, 2, 6): expected[f"impact_rebound_{rank}"] = impact_case({"rebound": rank})
for rank in (1, 2, 3, 4): expected[f"impact_shrapnel_{rank}"] = impact_case({"shrapnel": rank})
for blast in (30, 60, 105, 205): expected[f"impact_blast_{blast}"] = impact_case({"blast": blast})
for chain in (1, 2, 3): expected[f"impact_chain_{chain}"] = impact_case({"chain": chain})
expected["impact_blast_and_chain"] = impact_case({"blast": 60, "chain": 2})
expected["impact_plasma_missile"] = impact_case({"plasma": 2, "missile": 1})
for boss_bonus in (0, 1, 2):
    g = quiet(320.0); g.player.stats["boss"] = boss_bonus
    b = g.spawn(13, PX - 300, PY + 100); b.speed = b.vx = b.vy = 0
    b.attack = 100; b.special_timer = b.summon_timer = b.mid_barrage_timer = math.inf
    before = b.hp
    g.shot(b.x, b.y, 0.0, 10.0); g.tick(0, 0, 0, False)
    expected[f"impact_boss_bonus_{boss_bonus}"] = [before - b.hp, g.total_damage]
for pierce in (0, 1, 2, 3):
    g = quiet(); g.player.stats["pierce"] = pierce
    foes = [enemy(g, -240, 60), enemy(g, -240, 60), enemy(g, -240, 60)]
    g.shot(foes[0].x, foes[0].y, 0.0, 10.0); g.tick(0, 0, 0, False)
    # P2-04 R2: the first tick rescales the 1000 HP fixtures to 1250, so "hp < 1000" counted nothing.
    expected[f"impact_pierce_{pierce}"] = [sum(1 for e in foes if e.hp < 1250.0), sorted(e.hp for e in foes), len(g.bullets)]
def homing_case(rank):
    g = quiet(); g.player.stats["homing"] = rank
    t = enemy(g, -200, 500 - PY + 0)  # far above the muzzle
    g.target = t
    g.shot(PX - 400, PY, 0.0, 10.0)
    for _ in range(6): g.tick(0.05, 0, 0, False)
    b = g.bullets[0]
    return [b.vx, b.vy, math.hypot(b.vx, b.vy)]
for rank in (0, 1, 2, 3, 5): expected[f"homing_{rank}"] = homing_case(rank)

# ---------------------------------------------------------------- D. skills
for rank in (1, 2):
    g = quiet(); g.player.stats["storm"] = rank
    foes = [enemy(g, 300, 0), enemy(g, -500, 200)]
    g.tick(0.5, 0, 0, False)
    expected[f"skill_storm_{rank}"] = [[1000.0 - e.hp for e in foes], g.total_damage]
for count in (1, 3, 6, 10):
    g = quiet(); g.player.stats["orbit"] = count
    foes = [enemy(g, 90, 0, r=30.0), enemy(g, -90, 0, r=30.0), enemy(g, 300, 0, r=30.0)]
    g.tick(0.05, 0, 0, False)
    expected[f"skill_orbit_{count}"] = [1000.0 - e.hp for e in foes]
for count in (1, 3, 9):
    g = quiet(); g.player.stats["drone"] = count; g.player.stats["damage"] = 1.0
    enemy(g, 300, 0); g.mouse = (PX + 300, PY)
    g.tick(0, 0, 0, False)
    expected[f"skill_drone_{count}"] = [len(g.bullets), g.drone_timer, sorted({b.damage for b in g.bullets}), sorted({b.drone for b in g.bullets})]
g = quiet(); g.player.stats["drone"] = 2
g.tick(0, 0, 0, False)
expected["skill_drone_no_enemy"] = [len(g.bullets), g.drone_timer]
g = quiet(); g.player.stats["drone"] = 1; enemy(g, 300, 0)
for _ in range(12): g.tick(0.1, 0, 0, False)
expected["skill_drone_cadence_1_2s"] = [g.shots_fired]
for rank in (1, 2, 3, 6):
    g = quiet(); g.player.stats["freeze"] = rank; g.freeze_timer = 0.0
    t = enemy(g, 300, 0); g.mouse = (PX + 300, PY)
    g.tick(0, 0, 0, False)
    f = g.fields[0]
    expected[f"skill_freeze_{rank}"] = [len(g.fields), f[0], f[2], f[3], f[4], g.freeze_timer]
g = quiet(); g.player.stats["freeze"] = 1; g.freeze_timer = 0.0
g.tick(0, 0, 0, False)
expected["skill_freeze_no_target"] = [len(g.fields), g.fields[0][0], g.fields[0][1] - PY]
g = quiet(); g.player.stats["freeze"] = 3; g.freeze_timer = 0.0; enemy(g, 300, 0); g.mouse = (PX + 300, PY)
for _ in range(100): g.tick(0.1, 0, 0, False)
expected["skill_freeze_field_cap_and_expiry"] = [len(g.fields)]
def special_case(effect, rank, damage=0.0):
    g = quiet(); s = g.player.stats; s[effect] = rank; s["damage"] = damage
    foes = [enemy(g, 30, 0), enemy(g, 200, 0), enemy(g, 400, 0), enemy(g, 0, 300)]
    for dx in (100, 249, 251, 400): g.hostile.append(Bullet(PX - dx, PY, 0, 0, 10, source=0))
    period = {"nova": 8, "sun": 3, "judgment": 5, "meteor": 7, "singularity": 9}[effect]
    g.special_timer = period - 0.01
    g.tick(0.02, 0, 0, False)
    first = [[round(1000.0 - e.hp, 4) for e in foes], len(g.hostile), g.special_timer]
    g.tick(0.02, 0, 0, False)
    return first + [[round(1000.0 - e.hp, 4) for e in foes]]
for effect, ranks in (("nova", (1, 3)), ("sun", (1, 2)), ("judgment", (1,)), ("meteor", (1,)), ("singularity", (1,))):
    for rank in ranks:
        expected[f"skill_{effect}_{rank}"] = special_case(effect, rank)
expected["skill_sun_with_damage_bonus"] = special_case("sun", 2, damage=1.0)
for count in (1, 2, 4, 6):
    g = quiet(); g.player.stats["gravity"] = count
    g.hostile.append(Bullet(PX + 84, PY, 0, 0, 10, source=0))        # on the first orbit point
    g.hostile.append(Bullet(PX + 84 + 60, PY + 0, 0, 0, 10, source=0))  # inside the pull radius
    g.hostile.append(Bullet(PX - 500, PY, 0, 0, 10, source=0))       # far away
    g.tick(0.0, 0, 0, False)
    absorbed = len(g.hostile)
    g.tick(0.02, 0, 0, False)
    expected[f"skill_gravity_{count}"] = [absorbed, len(g.hostile), sorted(round(math.hypot(b.vx, b.vy), 3) for b in g.hostile)]

# ---------------------------------------------------------------- E. buffs
expected["buff_kinds"] = sorted([k, v[1]] for k, v in BUFF_DATA.items())
for kind in BUFF_DATA:
    g = quiet(); p = g.player; p.hp = 10.0; g.player.stats["damage"] = 0.0
    foes = [enemy(g, 300, 0, hp=500.0), enemy(g, -600, 300, hp=500.0)]
    g.gems.append([100.0, 100.0, 5, 0.0, 0.0, 0.0])
    g.gem_merges.append(dict(x=50, y=50, age=0.2, value=30, orbs=[]))
    g.collect_buff(kind)
    first = g.active_buffs.get(kind, 0.0)
    g.collect_buff(kind); g.collect_buff(kind); g.collect_buff(kind)
    expected[f"buff_{kind}"] = [first, g.active_buffs.get(kind, 0.0), p.hp, [500.0 - e.hp for e in foes], g.phase_charges,
                               g.gems[0][5], g.gem_merges[0]["age"], g.powers_collected]
g = quiet(); g.player.hp = 10.0; g.player.max_hp = 400.0
g.collect_buff("repair")
expected["buff_repair_quarter_of_max"] = [g.player.hp]
g = quiet(); g.player.stats["damage"] = 2.0; foes = [enemy(g, 300, 0, hp=500.0)]
g.collect_buff("explosion")
expected["buff_explosion_scales_with_damage"] = [500.0 - foes[0].hp]
# buff_drop_chance() has no Godot counterpart to call (the formula is inline in Effects.on_kill); compared by reading.
g = quiet(); g.active_buffs["rapid"] = 5.0
g.tick(0.5, 1, 0, False)
expected["buff_rapid_moves_faster"] = [g.player.x - PX, g.player.vx]
g = quiet(); g.active_buffs.update({"rapid": 0.3, "triple": 2.0})
g.tick(0.5, 0, 0, False)
expected["buff_timers_expire"] = [sorted([k, v] for k, v in g.active_buffs.items())]
for distance, dt in ((200, 0.1), (140, 0.1), (60, 0.1), (20, 0.0)):
    g = quiet(); g.buff_pickups.append([PX + distance, PY, "phase", 0.0, 0.0])
    g.tick(dt, 0, 0, False)
    expected[f"buff_pickup_at_{distance}"] = [len(g.buff_pickups), g.buff_pickups[0][0] - PX if g.buff_pickups else None, g.phase_charges]
g = quiet(); g.buff_pickups.append([PX + 400, PY, "phase", 11.95, 0.0])
g.tick(0.1, 0, 0, False)
expected["buff_pickup_expires_after_12s"] = [len(g.buff_pickups)]

# ---------------------------------------------------------------- F. kills, XP, combo, score
def kill_case(stats=None, hp=50.0, combo=0, kind=0, neighbours=True):
    g = quiet(); s = g.player.stats; p = g.player; p.hp = hp
    for key, value in (stats or {}).items(): s[key] = value
    s["buff_drop"] = -1.0  # no random pickup
    g.combo = combo; g.combo_timer = 2.0 if combo else 0.0
    t = enemy(g, -240, 60, hp=1.0, kind=kind)
    others = [enemy(g, -240 + 50, 60), enemy(g, -240, 60 + 99), enemy(g, -240 + 101, 60)] if neighbours else []
    g.shot(t.x, t.y, 0.0, 10.0); g.tick(0, 0, 0, False)
    return [p.hp, g.kills, g.score, g.combo, g.combo_timer, [1000.0 - e.hp for e in others], len(g.gems), len(g.chests), g.total_damage]
expected["kill_plain"] = kill_case()
for rank in (1, 2, 3): expected[f"kill_leech_{rank}"] = kill_case({"leech": rank})
expected["kill_leech_capped_at_max_hp"] = kill_case({"leech": 3}, hp=99.0)
expected["kill_creation"] = kill_case({"creation": 1, "damage": 1.0})
expected["kill_creation_and_leech"] = kill_case({"creation": 1, "leech": 1})
expected["kill_treasure"] = kill_case(kind=24, neighbours=False)
for combo in (0, 3, 4, 13, 14, 29, 49, 79, 119, 499, 2999, 5000):
    expected[f"kill_combo_{combo}"] = kill_case(combo=combo, neighbours=False)[1:5]
expected["combo_table"] = [combo_multiplier(n) for n in (0, 4, 5, 14, 15, 29, 30, 49, 50, 79, 80, 119, 120, 174, 175, 249, 250, 349, 350, 499, 500, 699, 700, 949, 950, 1249, 1250, 1649, 1650, 2199, 2200, 2999, 3000, 99999)]
g = quiet(); g.combo = 9; g.combo_timer = 0.3
g.tick(0.2, 0, 0, False); mid = [g.combo, g.combo_timer]
g.tick(0.2, 0, 0, False)
expected["combo_timeout"] = [mid, [g.combo, g.combo_timer]]
expected["xp_requirements"] = [Game.xp_requirement(level) for level in range(1, 61)]
def gem_case(magnet, xp_bonus, dx, steps):
    g = quiet(); s = g.player.stats; s["magnet"] = magnet; s["xp"] = xp_bonus
    g.gems.append([PX + dx, PY, 10, 0.0, 0.0, 0.0])
    for _ in range(steps): g.tick(0.05, 0, 0, False)
    gem = g.gems[0] if g.gems else None
    return [g.xp, g.orbs_collected, [gem[0] - PX, gem[3], gem[5]] if gem else None]
expected["gem_outside_radius_stays"] = gem_case(0, 0, 101, 4)
expected["gem_inside_radius_attracted"] = gem_case(0, 0, 99, 4)
expected["gem_magnet_extends_radius"] = gem_case(0.5, 0, 149, 4)
expected["gem_magnet_boundary"] = gem_case(0.5, 0, 151, 4)
expected["gem_collected_with_xp_bonus"] = gem_case(0, 0.45, 15, 1)
expected["gem_collected_fast_orb"] = gem_case(0, 0, 99, 40)
g = quiet(); g.gems.append([PX + 300, PY, 10, 200.0, 0.0, 0.0])
g.tick(0.25, 0, 0, False)
expected["gem_free_drift_drag"] = [g.gems[0][0] - PX, g.gems[0][3]]
def merge_case(count, magnet, near_player):
    g = quiet(); g.player.stats["magnet"] = magnet; g.gem_merge_timer = 0.0
    base = PX + (60 if near_player else 400)
    for i in range(count): g.gems.append([base + i, PY + 3 * i, 7, 0.0, 0.0, 0.0])
    g.tick(0.0, 0, 0, False)
    queued = [len(g.gems), len(g.gem_merges), g.gem_merges[0]["value"] if g.gem_merges else 0]
    for _ in range(30): g.tick(0.05, 0, 0, False)
    return queued + [len(g.gems), len(g.gem_merges), sorted(gem[2] for gem in g.gems)]
expected["merge_five_orbs_no_merge"] = merge_case(5, 0, False)
expected["merge_six_orbs"] = merge_case(6, 0, False)
expected["merge_near_player_skipped"] = merge_case(6, 0, True)
expected["merge_magnet_widens_exclusion"] = merge_case(6, 2.0, False)

# ---------------------------------------------------------------- G. player stats
def move_case(speed, buff=False):
    g = quiet(); g.player.stats["speed"] = speed
    if buff: g.active_buffs["rapid"] = 9.0
    for _ in range(30): g.tick(1 / 60, 1, 0, False)
    return [g.player.x - PX, g.player.vx]
for speed in (0, 0.07, 0.6, 1.2, 3.0): expected[f"move_speed_{speed}"] = move_case(speed)
expected["move_speed_cap_with_rapid"] = move_case(3.0, True)
for regen in (0.3, 2.0):
    g = quiet(); g.player.hp = 50.0; g.player.stats["regen"] = regen
    for _ in range(60): g.tick(1 / 60, 0, 0, False)
    expected[f"regen_{regen}"] = [g.player.hp]
g = quiet(); g.player.hp = 99.9; g.player.stats["regen"] = 5.0
g.tick(1.0, 0, 0, False)
expected["regen_capped"] = [g.player.hp]
for bonus, lock in ((0, 0), (0.27, 0), (1.35, 0), (0.27, 3.0)):
    g = quiet(); g.player.shield = 0.0; g.player.stats["shield"] = 60.0; g.player.stats["shield_regen"] = bonus; g.shield_lock = lock
    for _ in range(120): g.tick(1 / 60, 0, 0, False)
    expected[f"shield_regen_{bonus}_{lock}"] = [g.player.shield, g.shield_lock]
def hurt_case(shield, lock, amount, phase=0):
    g = quiet(); p = g.player; p.invincible = 0.0; p.hp = 80.0; p.shield = shield; p.stats["shield"] = max(shield, 25.0)
    g.shield_lock = lock; g.phase_charges = phase; g.combo = 5
    g.hurt(amount)
    return [p.hp, p.shield, g.shield_lock, p.invincible, g.phase_charges, g.combo]
expected["hurt_shield_partial"] = hurt_case(25.0, 0, 10.0)
expected["hurt_shield_overflow_blocked"] = hurt_case(25.0, 0, 90.0)
expected["hurt_shield_exact"] = hurt_case(25.0, 0, 25.0)
expected["hurt_while_locked"] = hurt_case(25.0, 4.0, 10.0)
expected["hurt_no_shield"] = hurt_case(0.0, 0, 10.0)
expected["hurt_phase_charge"] = hurt_case(25.0, 0, 10.0, phase=2)
for slow in (0, 0.35, 0.9):
    g = quiet(300.0); g.player.stats["slow"] = slow
    e = g.spawn(0, PX - 400, PY); e.speed = 100; e.vx = 20; e.vy = 0
    for _ in range(30): g.tick(1 / 30, 0, 0, False)
    expected[f"slow_enemy_motion_{slow}"] = [e.x - (PX - 400), e.vx]
for slow in (0, 0.35):
    g = quiet(); g.player.stats["slow"] = slow
    g.hostile.append(Bullet(PX - 500, PY + 200, 100, 0, 10, source=0))
    g.tick(0.5, 0, 0, False)
    expected[f"slow_hostile_shot_{slow}"] = [g.hostile[0].x - (PX - 500)]
g = quiet(); g.player.stats["freeze"] = 0
g.fields.append((PX - 400, PY, 100.0, 0.6, 3.0))
e = g.spawn(0, PX - 400, PY); e.speed = 100; e.vx = 50; e.vy = 0
g.hostile.append(Bullet(PX - 400, PY + 10, 100, 0, 10, source=0))
g.shot(PX - 400, PY - 50, 0.0, 10.0)
g.tick(0.1, 0, 0, False)
expected["field_slows_enemy_and_hostile_not_player_shot"] = [e.x - (PX - 400), g.hostile[0].x - (PX - 400), g.bullets[0].x - (PX - 400), g.fields[0][4]]

# ---------------------------------------------------------------- H. draws, chests, luck
for name, level, elapsed, luck, roulette, capped in (
        ("lv1", 1, 0, 0, False, ()), ("lv7", 7, 0, 0, False, ()), ("lv8", 8, 0, 0, False, ()), ("lv30_late", 30, 600, 0, False, ()),
        ("lv12_luck", 12, 200, 1.05, False, ()), ("lv20_roulette", 20, 130, 0, True, ()), ("lv9_no_common", 9, 0, 0, False, (0,)),
        ("lv9_only_high", 9, 0, 0, False, (0, 1, 2, 3)), ("lv5_only_divine_locked", 5, 0, 0, False, (0, 1, 2, 3, 4, 5))):
    owned = {u.id: u.cap for u in NORMAL if u.tier in capped}
    lucky = (1 + int(elapsed // 60) * 0.2 + luck) * (10 if roulette else 1)
    probs = tier_probabilities(owned, level, lucky, 2 if roulette else 0)
    expected[f"draw_probabilities_{name}"] = [probs.get(t, 0.0) if isinstance(probs, dict) else probs[t] for t in range(7)]
for name, elapsed, chest_luck in (("early", 0, 0), ("sector1", 100, 0), ("sector2", 200, 0.1), ("late", 400, 0.5), ("late_big_luck", 400, 2.0)):
    g = quiet(elapsed); g.player.stats["chest_luck"] = chest_luck
    probs = g.chest_tier_probabilities("treasure")
    expected[f"chest_probabilities_{name}"] = [probs[t] for t in range(8)]
for tier in range(7):
    g = quiet(); g.level = 30
    opened = g.open_chest(tier)
    expected[f"chest_open_tier_{tier}"] = [opened, len(g.cards), sorted({c.tier for c in g.cards}), g.chest_draw, g.chest_selected, g.chests_opened]
g = quiet(); g.level = 5
expected["chest_divine_before_level_8"] = [g.open_chest(6), len(g.cards), g.chests_opened]
g = quiet(); g.level = 30; g.open_chest(3); first = g.cards[0]
g.choose_chest_card(0); early = g.confirm_chest_card()
for _ in range(92): g.update(1 / 60, 0, 0, False)
still = g.confirm_chest_card()
for _ in range(2): g.update(1 / 60, 0, 0, False)
done = g.confirm_chest_card()
expected["chest_confirm_needs_1_55s"] = [early, still, done, g.owned.get(first.id, 0), len(g.cards), g.chest_draw]
g = quiet(); g.level = 30; g.open_chest(3); g.choose_chest_card(0)
g.update(1.0, 0, 0, False)
expected["chest_reveal_long_frame"] = [g.chest_reveal_timer]
g = quiet(); g.level = 9; g.xp = g.next_xp = 100
g.tick(0, 0, 0, False)
expected["level_10_is_luck_roulette"] = [g.level, g.luck_roulette, len(g.cards), min(c.tier for c in g.cards) >= 2]
g = quiet(); g.level = 3; g.next_xp = 100; g.xp = 350.0
g.tick(0, 0, 0, False)
expected["one_level_per_draw"] = [g.level, g.xp, len(g.cards)]

# ---------------------------------------------------------------- I. P2-03 findings F2, F5, F6, F7
for shields in (1, 2, 3):
    g = quiet(); g.player.stats["execute"] = 1
    t = enemy(g, -240, 60); t.hp, t.max_hp = 100.0, 1000.0
    t.ally_shields = [[4.0, 1.0, 1.0] for _ in range(shields)]  # source entry shape; play only ever grants one
    g.shot(t.x, t.y, 0.0, 10.0); g.tick(0, 0, 0, False)
    expected[f"execute_through_{shields}_shields"] = [t.hp, len(t.ally_shields), g.total_damage]
for count in (19, 20):
    g = quiet(100.0); g.final_spawned = False  # treasures stop once the final boss has appeared
    for i in range(count): enemy(g, -500 + 40 * i, 250)
    g.treasure_next = 50.0
    g.tick(0, 0, 0, False)
    expected[f"treasure_with_{count}_enemies"] = [sum(e.kind == 24 for e in g.enemies), 35 <= g.treasure_next - g.elapsed <= 50]
g = quiet(); s = g.player.stats; s["homing"] = 1; s["drone"] = 1
on_screen = enemy(g, 460, 0)      # x = 1100: the player's aim target
off_screen = enemy(g, 660, 0)     # x = 1300: nearest to the pointer but outside the screen
g.mouse = (1270.0, PY)
g.tick(0, 0, 0, False)
shot = g.bullets[0]
expected["drone_homing_target_is_player_target"] = [shot.target_uid == on_screen.uid, shot.target_uid == off_screen.uid, shot.vx > 0]
g = quiet(); g.player.stats["drone"] = 1
enemy(g, 460, 0); g.mouse = (1270.0, PY)
g.tick(0, 0, 0, False)
expected["drone_without_homing_has_no_target"] = [g.bullets[0].target_uid]
for name, x, y in (("left_out", -45, 340), ("left_in", -35, 340), ("right_out", 1325, 340), ("right_in", 1315, 340),
                   ("top_out", 640, 775), ("top_in", 640, 765), ("bottom_out", 640, -45), ("bottom_in", 640, -35)):
    g = quiet()
    g.shot(x, y, 0.0, 10.0); g.tick(0, 0, 0, False)
    expected[f"shot_bounds_{name}"] = [len(g.bullets)]

# ---------------------------------------------------------------- J. P2-04 review additions
# R1: leech heals before the kill explosion of a kind-12 meteor (engine.py 1333 then 1352).
g = quiet(); p = g.player; s = p.stats; s["leech"] = 3; s["shield"] = 0.0; s["buff_drop"] = -1.0
p.invincible = 0.0; p.shield = 0.0; p.hp = 25.0
t = enemy(g, -100, 0, hp=1.0, kind=12)
g.shot(t.x, t.y, 0.0, 10.0); g.tick(0, 0, 0, False)
expected["leech_heals_before_kill_explosion"] = [p.hp, g.dying, g.kills]
# Fragments start inside the meteor that spawned them with an empty hit list, so they strike it again.
expected["impact_shrapnel_3_followup"] = impact_case({"shrapnel": 3}, ticks=(0, 0.02))
expected["impact_rebound_3_followup"] = impact_case({"rebound": 3}, ticks=(0, 0.02, 0.02, 0.02))
def steep_homing_case(rank):
    g = quiet(); g.player.stats["homing"] = rank
    t = enemy(g, -365, 200)  # about 80 degrees above the muzzle: every cap (30/45/60) binds
    g.target = t
    g.shot(PX - 400, PY, 0.0, 10.0)
    for _ in range(4): g.tick(0.05, 0, 0, False)
    b = g.bullets[0]
    return [b.vx, b.vy]
for rank in (1, 2, 3, 5): expected[f"homing_steep_{rank}"] = steep_homing_case(rank)
g = quiet(); s = g.player.stats; s["drone"] = 1; s["pierce"] = 2; s["plasma"] = 1; s["missile"] = 2; s["rebound"] = 1; s["damage"] = 1.0
g.active_buffs["pierce"] = 5.0
enemy(g, 300, 0); g.mouse = (PX + 300, PY)
g.tick(0, 0, 0, False)
b = g.bullets[0]
expected["drone_shot_inherits_procs"] = [b.damage, b.r, b.pierce, b.explosive, b.rebound, b.drone]
for count in (1, 2, 4, 6):
    g = quiet(); g.player.stats["gravity"] = count
    g.hostile.append(Bullet(PX - 84, PY, 0, 0, 10, source=0))  # second orbit point when there are two or four
    g.hostile.append(Bullet(PX, PY + 84, 0, 0, 10, source=0))  # an orbit point only with four (mirror-safe: PY - 84 is one too)
    g.tick(0.0, 0, 0, False)
    expected[f"skill_gravity_orbs_{count}"] = [len(g.hostile)]

# ---------------------------------------------------------------- compare
report = "--report" in sys.argv
proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "card_audit_snapshot.gd", "-TimeoutSeconds", "60"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=90,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    print(proc.stdout + proc.stderr)
    sys.exit(2)
actual = json.loads(next(line.removeprefix("CARD_AUDIT_SNAPSHOT:")
                         for line in proc.stdout.splitlines()
                         if line.startswith("CARD_AUDIT_SNAPSHOT:")))

def close(left, right):
    if isinstance(left, (list, tuple)):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b) for a, b in zip(left, right))
    if left is None or isinstance(left, str):
        return left == right
    if right is None or isinstance(right, (str, list)):
        return False
    if isinstance(left, float) and math.isinf(left):
        return isinstance(right, (int, float)) and (math.isinf(right) or abs(right) > 1e300)
    # P2-04: abs_tol was 2e-3, wide enough to pass a wrong 0.001-0.005 stat or a 0.1% chance.
    return math.isclose(left, right, rel_tol=1e-5, abs_tol=1e-6)

differing = [name for name, value in expected.items() if name not in actual or not close(value, actual[name])]
failed = [name for name in differing if name not in KNOWN_NOTES]
stale_notes = [name for name in KNOWN_NOTES if name not in differing]
extra = sorted(set(actual) - set(expected))
for name in expected:
    if name in failed:
        print(f"FAIL {name}\n  Arcade={expected[name]}\n  Godot ={actual.get(name)}")
    elif name in KNOWN_NOTES and name in differing:
        if report: print(f"NOTE {name}: {KNOWN_NOTES[name]}")
    elif report:
        print(f"PASS {name}")
for name in stale_notes: print(f"FAIL {name}: recorded note no longer differs; update KNOWN_NOTES and the audit report")
if extra: print("FAIL unmatched Godot keys", extra)
problems = len(failed) + len(stale_notes) + (1 if extra else 0)
print(f"ARCADE_CARD_AUDIT checks={len(expected)} failures={problems} notes={len(KNOWN_NOTES)}")
sys.exit(1 if problems else 0)
