"""Differential check of tier-7 chests and the four special cards against Arcade.

Run with python -I -B tests/compare_arcade_boss_rewards.py.
Godot is launched only through Run-QuietTest.ps1. Only RNG-independent values
are compared (which cards a random draw picks is never compared, only the
size, tier and identity constraints the source guarantees).
"""
import json
import math
from pathlib import Path
import subprocess
import sys

project = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(project / "reference/arcade"))
from engine import Game
from upgrades import UPGRADES, SPECIAL_UPGRADES, BY_ID, special_choices, special_stage_text

SPECIAL_IDS = ["special_reroll", "special_score", "special_wish", "special_combo"]

def quiet():
    g = Game(77)
    g.spawn_timer = g.treasure_next = g.rush_next = math.inf
    return g

def special_state(g):
    return [g.card_rerolls, g.wish_tokens, g.combo_guards, g.special_picks,
            sorted([k, v] for k, v in g.owned.items()),
            [g.player.stats[k] for k in SPECIAL_IDS]]

def draw_state(g):
    return [g.chest_draw, g.special_draw, g.special_picks, g.chest_selected,
            len(g.cards), sorted(c.id for c in g.cards)]

expected = {}

# 1. special_score uses int(round(score * 1.5)) on the CURRENT score, per pick.
for score in (0, 1, 2, 3, 5, 7, 100, 101, 333, 12345, 999999):
    g = quiet(); g.score = score
    trail = []
    for _ in range(4):  # the fourth pick is past the cap and must change nothing
        g.apply_special(BY_ID["special_score"]); trail.append(g.score)
    expected[f"score_{score}"] = trail

# 2. Counters, stats and stages for each card, including the rejected fourth pick.
for card_id in SPECIAL_IDS:
    g = quiet(); trail = []
    for _ in range(4):
        g.apply_special(BY_ID[card_id]); trail.append(special_state(g))
    expected[f"stages_{card_id}"] = trail

# 3. special_choices pool size/identity under cap exhaustion.
for name, capped in (("none", ()), ("one", SPECIAL_IDS[:1]), ("two", SPECIAL_IDS[:2]),
                     ("three", SPECIAL_IDS[:3]), ("all", SPECIAL_IDS)):
    g = quiet()
    for card_id in capped: g.owned[card_id] = 3
    picks = special_choices(g.owned, g.rng)
    opened = g.open_chest(7)
    # With nothing capped the draw is 3 of 4 at random, so only its size is compared.
    expected[f"choices_{name}"] = [len(picks), sorted(c.id for c in picks) if capped else [],
                                   opened, g.chest_draw, g.special_draw, g.chest_tier if opened else -1,
                                   g.chest_reveal_timer if opened else 0.0, g.chests_opened, len(g.cards)]

# 4. Three picks close the draw; a capped card is replaced.
g = quiet()
for card_id in SPECIAL_IDS[:3]: g.owned[card_id] = 3
g.open_chest(7); trail = [draw_state(g)]
for _ in range(4):
    if g.cards: g.choose_chest_card(0)
    trail.append(draw_state(g) + [g.combo_guards])
expected["three_picks_single"] = trail

g = quiet()
g.owned.update({"special_reroll": 3, "special_score": 3, "special_wish": 2, "special_combo": 1})
g.open_chest(7); trail = [draw_state(g)]
g.choose_chest_card(next(i for i, c in enumerate(g.cards) if c.id == "special_wish"))
trail.append(draw_state(g) + [g.wish_tokens])
g.choose_chest_card(0); trail.append(draw_state(g) + [g.combo_guards])
g.choose_chest_card(0); trail.append(draw_state(g) + [g.combo_guards])
expected["three_picks_replacement"] = trail

# 5. Combo protection in hurt().
def hurt_case(combo, guards, shield, hp, revive, amount=5):
    g = quiet(); p = g.player
    g.combo, g.combo_guards = combo, guards
    p.shield, p.hp, p.max_hp, p.invincible = shield, hp, 100, 0
    p.stats["revive"] = revive
    g.hurt(amount)
    return [g.combo, g.combo_guards, p.hp, p.shield, bool(g.dying or g.over)]
expected["guard_hp_hit"] = hurt_case(7, 1, 0, 100, 0)
expected["guard_two_hits"] = hurt_case(7, 2, 0, 100, 0)
expected["guard_none"] = hurt_case(7, 0, 0, 100, 0)
expected["guard_no_combo"] = hurt_case(0, 1, 0, 100, 0)
expected["guard_shield_blocks"] = hurt_case(7, 1, 25, 100, 0)
expected["guard_lethal"] = hurt_case(7, 1, 0, 3, 0)
expected["guard_lethal_revive"] = hurt_case(7, 1, 0, 3, 1)

# 6. special_wish replaces the next level-up draw.
def wish_case(level, stage, tokens, cap_tiers=(), keep=None):
    g = quiet()
    g.level = level; g.player.stats["special_wish"] = stage; g.wish_tokens = tokens
    for u in UPGRADES:
        if u.tier in cap_tiers: g.owned[u.id] = u.cap
    if keep is not None:
        tier, count = keep
        left = [u for u in UPGRADES if u.tier == tier]
        for u in left[count:]: g.owned[u.id] = u.cap
    g.next_xp = g.xp_requirement(level); g.xp = g.next_xp
    g.tick(0, 0, 0, False)
    return [len(g.cards), sorted({c.tier for c in g.cards}) if tokens and g.wish_tokens < tokens else [],
            g.wish_tokens, g.level]
expected["wish_stage1"] = wish_case(10, 1, 1)
expected["wish_stage2"] = wish_case(10, 2, 1)
expected["wish_stage3"] = wish_case(10, 3, 1)
expected["wish_stage3_before_divine"] = wish_case(5, 3, 1)
expected["wish_two_tokens"] = wish_case(10, 2, 2)
expected["wish_no_pool_keeps_token"] = wish_case(10, 1, 1, cap_tiers=(4,))
expected["wish_falls_to_lower_tier"] = wish_case(10, 3, 1, cap_tiers=(6, 5))
expected["wish_fewer_than_three"] = wish_case(10, 3, 1, keep=(6, 2))
expected["wish_no_token"] = wish_case(10, 3, 0)

# 7. reroll_card.
def by_tier(tier, count, skip=0): return [u for u in UPGRADES if u.tier == tier][skip:skip + count]
def reroll_case(chest, special, rerolls, index, tier=3, exhaust=False):
    g = quiet(); g.level = 10
    g.cards = by_tier(tier, 3); g.chest_draw = chest; g.special_draw = special; g.card_rerolls = rerolls
    if exhaust:
        for u in UPGRADES:
            if u.tier == tier and u not in g.cards: g.owned[u.id] = u.cap
    old = list(g.cards)
    ok = g.reroll_card(index)
    changed = [i for i in range(3) if g.cards[i] is not old[i]]
    new = g.cards[index] if ok else None
    # A level-up reroll may land on any tier; only a chest reroll is tier-bound.
    return [ok, g.card_rerolls, changed, new.tier == tier if (new and chest) else None,
            (new not in old) if new else None, len(g.cards)]
expected["reroll_level"] = reroll_case(False, False, 1, 1)
expected["reroll_chest_same_tier"] = reroll_case(True, False, 2, 0)
expected["reroll_no_charge"] = reroll_case(False, False, 0, 0)
expected["reroll_bad_index"] = reroll_case(False, False, 1, 5)
expected["reroll_negative_index"] = reroll_case(False, False, 1, -1)
expected["reroll_special_draw"] = reroll_case(True, True, 1, 0)
expected["reroll_chest_empty_pool"] = reroll_case(True, False, 1, 0, tier=6, exhaust=True)

# 7b (P4-02). Rerolling after a chest card is selected: the source allows it and
# leaves the selection and the reveal timer alone.
def reroll_selected_case(index):
    g = quiet(); g.level = 10
    g.cards = by_tier(3, 3); g.chest_draw = True; g.chest_tier = 3; g.card_rerolls = 2
    g.choose_chest_card(1); g.chest_reveal_timer = 0.9
    old = list(g.cards)
    ok = g.reroll_card(index)
    return [ok, g.card_rerolls, [i for i in range(3) if g.cards[i] is not old[i]],
            g.cards[index].tier, g.chest_selected, g.chest_reveal_timer, g.confirm_chest_card()]
expected["reroll_selected_card"] = reroll_selected_case(1)
expected["reroll_unselected_card_during_reveal"] = reroll_selected_case(0)

# 1b (P4-02). Rounding sweep through apply_special, compared exactly.
SWEEP = list(range(0, 1201)) + [2**31 - 1, 10**9 + 1, 10**12 + 1, 10**15 + 1, 10**15 + 3]
g = quiet(); sweep = []
for score in SWEEP:
    g.score = score; g.owned.pop("special_score", None); g.special_picks = 0
    g.apply_special(BY_ID["special_score"]); sweep.append(g.score)
expected["score_sweep"] = sweep

# 6b (P4-02). A kept wish token is spent by the next level-up that has an eligible card.
g = quiet(); g.level = 10; g.player.stats["special_wish"] = 1; g.wish_tokens = 1
for u in UPGRADES:
    if u.tier == 4: g.owned[u.id] = u.cap
g.next_xp = g.xp_requirement(10); g.xp = g.next_xp
g.tick(0, 0, 0, False)
kept = [len(g.cards), g.wish_tokens, g.level]
del g.owned[next(u.id for u in UPGRADES if u.tier == 4)]
g.cards = []; g.luck_roulette = False; g.xp = g.next_xp
g.tick(0, 0, 0, False)
expected["wish_token_persists"] = kept + [len(g.cards), sorted({c.tier for c in g.cards}), g.wish_tokens, g.level]

# 8. Boss kills drop a guaranteed tier-7 chest that opens on contact.
for kind in (13, 14):
    g = quiet(); g.elapsed = 320; g.boss_spawned = g.final_spawned = True
    p = g.player; p.x, p.y, p.hp, p.max_hp, p.shield, p.invincible = 900, 400, 1000000, 1000000, 0, 100
    e = g.spawn(kind, 300, 400); e.speed = e.vx = e.vy = 0
    e.screen_time, e.age, e.attack = 3, 2.7, 100
    e.special_timer = e.summon_timer = e.mid_barrage_timer = math.inf
    e.hp = 1
    g.shot(e.x, e.y, 0, 10)
    g.tick(0, 0, 0, False)
    dropped = [len(g.chests), g.chests[0][2], g.chests[0][0], g.chests[0][1], bool(g.cards)]
    # Drop the boss gem first: collecting it in the same tick as the chest makes the
    # source overwrite the special cards with a level-up draw (see HANDOFF_LOG P4-01).
    g.gems.clear()
    p.x, p.y = g.chests[0][0], g.chests[0][1]
    g.tick(0, 0, 0, False)
    expected[f"boss_chest_{kind}"] = dropped + [len(g.chests), g.chest_draw, g.special_draw, len(g.cards), g.chests_opened]

# 9. Stage texts.
for card in SPECIAL_UPGRADES:
    expected[f"text_{card.id}"] = [special_stage_text(card, stage) for stage in range(4)]

proc = subprocess.run(
    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
     "-File", str(project / "tests/Run-QuietTest.ps1"),
     "-TestScript", "boss_rewards_snapshot.gd", "-TimeoutSeconds", "30"],
    text=True, encoding="utf-8", errors="replace", capture_output=True, timeout=45,
    creationflags=subprocess.CREATE_NO_WINDOW if sys.platform == "win32" else 0,
)
if proc.returncode or "SCRIPT ERROR:" in proc.stdout + proc.stderr:
    raise RuntimeError(proc.stdout + proc.stderr)
actual = json.loads(next(line.removeprefix("BOSS_REWARDS_SNAPSHOT:")
                         for line in proc.stdout.splitlines()
                         if line.startswith("BOSS_REWARDS_SNAPSHOT:")))

def close(left, right):
    if isinstance(left, (list, tuple)):
        return isinstance(right, list) and len(left) == len(right) and all(close(a, b) for a, b in zip(left, right))
    if left is None or isinstance(left, str):
        return left == right
    if right is None or isinstance(right, (str, list)):
        return False
    return math.isclose(left, right, rel_tol=1e-9, abs_tol=1e-6)

EXACT = {"score_sweep"}  # integers that must match digit for digit, not within a tolerance
failed = [name for name, value in expected.items()
          if name not in actual or not (value == actual[name] if name in EXACT else close(value, actual[name]))]
for name in failed:
    print(f"FAIL {name}: Arcade={expected[name]} Godot={actual.get(name)}")
print(f"ARCADE_BOSS_REWARDS_DIFFERENTIAL checks={len(expected)} failures={len(failed)}")
sys.exit(bool(failed))
