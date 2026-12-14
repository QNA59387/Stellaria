extends RefCounted
## P8-06: Per-ship levels (1..30, unlocking Start Upgrades 4 at Lv.10 and 5 at Lv.20),
## passive per-level stats, pooled Skill Points (1 on unlock + 1/level = max 30/ship -> 420 total),
## and Account Level with coin/gem rewards and a Base Upgrade Ticket every 5 account levels.

const Ships = preload("res://scripts/core/ships.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const Economy = preload("res://scripts/meta/economy.gd")

const SHIP_MAX_LEVEL := 30
const ACCOUNT_MAX_LEVEL := 100
const SU4_UNLOCK_LEVEL := 10
const SU5_UNLOCK_LEVEL := 20

const DIFF_XP_MULT := {
	"easy": 0.8,
	"normal": 1.0,
	"hard": 1.35,
	"impossible": 1.8,
}

## Per-level passive stats added for each level above 1 (Lv.1 = 0 so baseline parity holds).
const SHIP_LV_DAMAGE := 0.008   # +0.8%/lv -> +23.2% at Lv.30
const SHIP_LV_HP := 2.0         # +2 HP/lv -> +58 at Lv.30
const SHIP_LV_SHIELD := 1.0     # +1 Shield/lv -> +29 at Lv.30
const SHIP_LV_RATE := 0.003     # +0.3%/lv -> +8.7% at Lv.30

static func ship_xp_need(level: int) -> int:
	if level >= SHIP_MAX_LEVEL: return 0
	var n := maxi(0, level - 1)
	return int(round(120.0 + 45.0 * float(n) + 8.0 * float(n * n)))

static func account_xp_need(level: int) -> int:
	if level >= ACCOUNT_MAX_LEVEL: return 0
	var n := maxi(0, level - 1)
	return int(round(200.0 + 110.0 * float(n) + 15.0 * float(n * n)))

static func ship_level(profile: Dictionary, ship_id: String) -> int:
	var id := Ships.safe_id(ship_id)
	var levels: Dictionary = profile.get("ship_levels", {})
	return clampi(int(levels.get(id, 1)), 1, SHIP_MAX_LEVEL)

static func ship_xp(profile: Dictionary, ship_id: String) -> int:
	var id := Ships.safe_id(ship_id)
	var xp_map: Dictionary = profile.get("ship_xp", {})
	return maxi(0, int(xp_map.get(id, 0)))

static func ship_level_mods(level: int) -> Dictionary:
	var steps := clampi(level - 1, 0, SHIP_MAX_LEVEL - 1)
	if steps <= 0: return {}
	return {
		"damage": float(steps) * SHIP_LV_DAMAGE,
		"hp": float(steps) * SHIP_LV_HP,
		"shield": float(steps) * SHIP_LV_SHIELD,
		"rate": float(steps) * SHIP_LV_RATE,
	}

## Pooled Skill Points: every unlocked ship contributes its current level (1 on unlock + 1 per level-up, max 30 per ship).
static func total_skill_points(profile: Dictionary) -> int:
	var total := 0
	for id: String in Economy.unlocked_list(profile):
		total += ship_level(profile, id)
	return total

static func max_possible_skill_points() -> int:
	return Ships.ids().size() * SHIP_MAX_LEVEL

static func run_ship_xp(state: Variant, double_xp: bool = false) -> int:
	var elapsed := maxf(0.0, float(state.get("elapsed")))
	var kills := maxi(0, int(state.get("kills")))
	var diff_id := Difficulty.safe_id(String(state.get("difficulty_id")))
	var diff_mult := float(DIFF_XP_MULT.get(diff_id, 1.0))
	var base := (elapsed / 60.0) * 70.0 + float(kills) * 0.25
	if state.get("mid_boss_time") != null: base += 150.0
	if state.get("final_boss_time") != null: base += 350.0
	var boost := 2.0 if double_xp else 1.0
	return maxi(10, int(round(base * diff_mult * boost)))

static func add_ship_xp(profile: Dictionary, ship_id: String, amount: int) -> Dictionary:
	var id := Ships.safe_id(ship_id)
	var levels: Dictionary = profile.get("ship_levels", {})
	var xp_map: Dictionary = profile.get("ship_xp", {})
	var lv := clampi(int(levels.get(id, 1)), 1, SHIP_MAX_LEVEL)
	var before_lv := lv
	var cur_xp := maxi(0, int(xp_map.get(id, 0))) + maxi(0, amount)
	while lv < SHIP_MAX_LEVEL:
		var need := ship_xp_need(lv)
		if cur_xp < need: break
		cur_xp -= need
		lv += 1
	if lv >= SHIP_MAX_LEVEL: cur_xp = 0
	levels[id] = lv
	xp_map[id] = cur_xp
	profile["ship_levels"] = levels
	profile["ship_xp"] = xp_map
	return {
		"ship_id": id,
		"xp_gained": maxi(0, amount),
		"level_before": before_lv,
		"level_after": lv,
		"levels_gained": lv - before_lv,
		"su4_unlocked": before_lv < SU4_UNLOCK_LEVEL and lv >= SU4_UNLOCK_LEVEL,
		"su5_unlocked": before_lv < SU5_UNLOCK_LEVEL and lv >= SU5_UNLOCK_LEVEL,
		"xp_current": cur_xp,
		"xp_next": ship_xp_need(lv),
	}

static func add_account_xp(profile: Dictionary, amount: int, pc_mode: bool = true) -> Dictionary:
	var lv := clampi(int(profile.get("account_level", 1)), 1, ACCOUNT_MAX_LEVEL)
	var before_lv := lv
	var cur_xp := maxi(0, int(profile.get("account_xp", 0))) + maxi(0, amount)
	var reward_coins := 0
	var reward_gems := 0
	var reward_tickets := 0
	while lv < ACCOUNT_MAX_LEVEL:
		var need := account_xp_need(lv)
		if cur_xp < need: break
		cur_xp -= need
		lv += 1
		reward_coins += 100 + lv * 20
		reward_gems += Economy.scale_gems(15, pc_mode)
		if lv % 5 == 0: reward_tickets += 1
	if lv >= ACCOUNT_MAX_LEVEL: cur_xp = 0
	profile["account_level"] = lv
	profile["account_xp"] = cur_xp
	profile["coins"] = int(profile.get("coins", 0)) + reward_coins
	profile["gems"] = int(profile.get("gems", 0)) + reward_gems
	profile["tickets"] = int(profile.get("tickets", 0)) + reward_tickets
	return {
		"xp_gained": maxi(0, amount),
		"level_before": before_lv,
		"level_after": lv,
		"levels_gained": lv - before_lv,
		"reward_coins": reward_coins,
		"reward_gems": reward_gems,
		"reward_tickets": reward_tickets,
		"xp_current": cur_xp,
		"xp_next": account_xp_need(lv),
	}
