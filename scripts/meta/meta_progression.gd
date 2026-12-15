extends RefCounted
## P8-06 (User Rework v2): Per-ship levels starting at Lv.0 up to Lv.30.
## - Each level-up (1..30) increases EXACTLY ONE stat from a diversified rotation (no single-archetype pigeonholing),
##   and the stat increment scales gently upward as ship level increases (1.00x at Lv.1 -> 1.725x at Lv.30).
## - Every level-up grants small Coins + Nether-Star Gems, plus a Base Upgrade Random Ticket every 5 levels (+2 at Lv.30).
## - Pooled Skill Points: 1 SP per level (Lv.0 = 0 SP, Lv.30 = 30 SP -> 14 ships x 30 = 420 SP total).
## - Start Upgrades unlock at Lv.10 (SU4) and Lv.20 (SU5).
## - Lv.0 grants empty stat bonuses so fresh baseline/snapshot runs remain 100% unchanged.

const Ships = preload("res://scripts/core/ships.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const Economy = preload("res://scripts/meta/economy.gd")

const SHIP_MIN_LEVEL := 0
const SHIP_MAX_LEVEL := 30
const ACCOUNT_MAX_LEVEL := 100
const SU4_UNLOCK_LEVEL := 10
const SU5_UNLOCK_LEVEL := 20
const LEVEL_STEP_GROWTH := 0.025 # +2.5% per level step (Lv.1 = 1.00x, Lv.30 = 1.725x)

const DIFF_XP_MULT := {
	"easy": 0.8,
	"normal": 1.0,
	"hard": 1.35,
	"nightmare": 1.65,
	"impossible": 2.1,
}

## Diversified single-stat rotations per ship (data-driven dict, zero ship-id branches).
## Every ship blends offense, utility, and survivability so builds stay flexible (e.g. Titan gets attack/rate/crit too).
## Each level `lv` (1..30) picks entry `(lv - 1) % rotation.size()` and scales `step` by level_step_scale(lv).
const SHIP_STAT_ROTATION := {
	"orion": [
		{"stat": "damage", "step": 0.022},
		{"stat": "rate", "step": 0.018},
		{"stat": "hp", "step": 9.0},
		{"stat": "crit", "step": 0.012},
		{"stat": "ult", "step": 0.035},
	],
	"flare": [
		{"stat": "damage", "step": 0.025},
		{"stat": "rate", "step": 0.020},
		{"stat": "hp", "step": 9.0},
		{"stat": "crit_dmg", "step": 0.05},
		{"stat": "speed", "step": 0.015},
	],
	"splitter": [
		{"stat": "rate", "step": 0.022},
		{"stat": "crit", "step": 0.013},
		{"stat": "damage", "step": 0.020},
		{"stat": "shield", "step": 8.0},
		{"stat": "ult", "step": 0.035},
	],
	"titan": [
		{"stat": "damage", "step": 0.022},
		{"stat": "hp", "step": 13.0},
		{"stat": "rate", "step": 0.018},
		{"stat": "shield", "step": 11.0},
		{"stat": "crit_dmg", "step": 0.05},
	],
	"swift": [
		{"stat": "speed", "step": 0.018},
		{"stat": "damage", "step": 0.022},
		{"stat": "rate", "step": 0.020},
		{"stat": "crit_dmg", "step": 0.05},
		{"stat": "dash", "step": 0.04},
	],
	"piercer": [
		{"stat": "damage", "step": 0.025},
		{"stat": "crit", "step": 0.013},
		{"stat": "rate", "step": 0.018},
		{"stat": "boss_dmg", "step": 0.035},
		{"stat": "speed", "step": 0.015},
	],
	"swarm": [
		{"stat": "damage", "step": 0.022},
		{"stat": "rate", "step": 0.018},
		{"stat": "perk", "step": 0.035},
		{"stat": "ult", "step": 0.035},
		{"stat": "hp", "step": 9.0},
	],
	"lumen": [
		{"stat": "damage", "step": 0.025},
		{"stat": "boss_dmg", "step": 0.035},
		{"stat": "rate", "step": 0.018},
		{"stat": "shield", "step": 9.0},
		{"stat": "ult", "step": 0.035},
	],
	"mirror": [
		{"stat": "damage", "step": 0.022},
		{"stat": "shield", "step": 10.0},
		{"stat": "crit", "step": 0.013},
		{"stat": "ult", "step": 0.035},
		{"stat": "speed", "step": 0.015},
	],
	"reaper": [
		{"stat": "damage", "step": 0.025},
		{"stat": "crit_dmg", "step": 0.055},
		{"stat": "speed", "step": 0.018},
		{"stat": "hp", "step": 9.0},
		{"stat": "ult", "step": 0.035},
	],
	"oracle": [
		{"stat": "damage", "step": 0.022},
		{"stat": "ult", "step": 0.04},
		{"stat": "perk", "step": 0.035},
		{"stat": "crit", "step": 0.013},
		{"stat": "shield", "step": 9.0},
	],
	"phantom": [
		{"stat": "rate", "step": 0.022},
		{"stat": "damage", "step": 0.022},
		{"stat": "crit_dmg", "step": 0.055},
		{"stat": "dash", "step": 0.04},
		{"stat": "hp", "step": 8.0},
	],
	"graviton": [
		{"stat": "damage", "step": 0.025},
		{"stat": "rate", "step": 0.018},
		{"stat": "hp", "step": 10.0},
		{"stat": "boss_dmg", "step": 0.035},
		{"stat": "ult", "step": 0.035},
	],
	"spectre": [
		{"stat": "damage", "step": 0.022},
		{"stat": "perk", "step": 0.04},
		{"stat": "rate", "step": 0.020},
		{"stat": "ult", "step": 0.04},
		{"stat": "shield", "step": 9.0},
	],
	"nova_core": [
		{"stat": "damage", "step": 0.028},
		{"stat": "rate", "step": 0.022},
		{"stat": "boss_dmg", "step": 0.04},
		{"stat": "shield", "step": 10.0},
		{"stat": "ult", "step": 0.035},
	],
	"valkyrie": [
		{"stat": "shield", "step": 14.0},
		{"stat": "damage", "step": 0.024},
		{"stat": "crit_dmg", "step": 0.06},
		{"stat": "shield_regen", "step": 0.35},
		{"stat": "ult", "step": 0.04},
	],
	"eclipse": [
		{"stat": "damage", "step": 0.026},
		{"stat": "rate", "step": 0.022},
		{"stat": "crit", "step": 0.015},
		{"stat": "crit_dmg", "step": 0.06},
		{"stat": "ult", "step": 0.04},
	],
	"bastion": [
		{"stat": "damage", "step": 0.024},
		{"stat": "shield", "step": 12.0},
		{"stat": "rate", "step": 0.019},
		{"stat": "hp", "step": 11.0},
		{"stat": "ult", "step": 0.038},
	],
	"virus": [
		{"stat": "damage", "step": 0.024},
		{"stat": "rate", "step": 0.021},
		{"stat": "perk", "step": 0.04},
		{"stat": "crit_dmg", "step": 0.055},
		{"stat": "ult", "step": 0.04},
	],
	"chronos": [
		{"stat": "damage", "step": 0.025},
		{"stat": "rate", "step": 0.021},
		{"stat": "crit", "step": 0.014},
		{"stat": "dash", "step": 0.045},
		{"stat": "ult", "step": 0.04},
	],
	"colossus": [
		{"stat": "hp", "step": 18.0},
		{"stat": "damage", "step": 0.024},
		{"stat": "crit_dmg", "step": 0.055},
		{"stat": "rate", "step": 0.019},
		{"stat": "ult", "step": 0.04},
	],
	"seraphim": [
		{"stat": "hp", "step": 12.0},
		{"stat": "shield", "step": 10.0},
		{"stat": "damage", "step": 0.022},
		{"stat": "rate", "step": 0.020},
		{"stat": "ult", "step": 0.045},
	],
	"venom": [
		{"stat": "damage", "step": 0.026},
		{"stat": "crit", "step": 0.014},
		{"stat": "rate", "step": 0.020},
		{"stat": "speed", "step": 0.016},
		{"stat": "ult", "step": 0.04},
	],
	"flasker": [
		{"stat": "damage", "step": 0.025},
		{"stat": "rate", "step": 0.021},
		{"stat": "hp", "step": 11.0},
		{"stat": "crit_dmg", "step": 0.055},
		{"stat": "ult", "step": 0.04},
	],
}

static func level_step_scale(target_level: int) -> float:
	if target_level <= 1: return 1.0
	return 1.0 + LEVEL_STEP_GROWTH * float(target_level - 1)

static func _round_stat_value(stat: String, raw: float) -> float:
	match stat:
		"hp", "shield":
			return float(roundi(raw))
		"shield_regen":
			return snappedf(raw, 0.05)
		_:
			return snappedf(raw, 0.001)

static func _format_stat_label(stat: String, val: float) -> String:
	match stat:
		"damage": return "공격력 +%.1f%%" % (val * 100.0)
		"rate": return "공격 속도 +%.1f%%" % (val * 100.0)
		"crit": return "치명타 확률 +%.1f%%" % (val * 100.0)
		"crit_dmg": return "치명타 피해 +%.1f%%" % (val * 100.0)
		"hp": return "최대 체력 +%d" % roundi(val)
		"shield": return "보호막 +%d" % roundi(val)
		"shield_regen": return "보호막 재생 +%.2f/s" % val
		"speed": return "이동 속도 +%.1f%%" % (val * 100.0)
		"dash": return "대시 회복 +%.1f%%" % (val * 100.0)
		"ult": return "궁극기 충전 +%.1f%%" % (val * 100.0)
		"perk": return "특전 게이지 +%.1f%%" % (val * 100.0)
		"boss_dmg": return "보스 피해 +%.1f%%" % (val * 100.0)
		"dmg_reduce": return "받는 피해 -%.1f%%" % (val * 100.0)
		_: return "%s +%.2f" % [stat, val]

static func ship_xp_need(level: int) -> int:
	if level >= SHIP_MAX_LEVEL: return 0
	var n := maxi(0, level)
	return int(round(100.0 + 42.0 * float(n) + 7.5 * float(n * n)))

static func account_xp_need(level: int) -> int:
	if level >= ACCOUNT_MAX_LEVEL: return 0
	var n := maxi(0, level - 1)
	return int(round(200.0 + 110.0 * float(n) + 15.0 * float(n * n)))

static func ship_level(profile: Dictionary, ship_id: String) -> int:
	var id := Ships.safe_id(ship_id)
	var levels: Dictionary = profile.get("ship_levels", {})
	return clampi(int(levels.get(id, SHIP_MIN_LEVEL)), SHIP_MIN_LEVEL, SHIP_MAX_LEVEL)

static func ship_xp(profile: Dictionary, ship_id: String) -> int:
	var id := Ships.safe_id(ship_id)
	var xp_map: Dictionary = profile.get("ship_xp", {})
	return maxi(0, int(xp_map.get(id, 0)))

## The single stat step gained upon reaching `target_level` (1..30) for `ship_id`, scaled upward with level.
static func level_stat_step(ship_id: String, target_level: int) -> Dictionary:
	if target_level <= 0 or target_level > SHIP_MAX_LEVEL: return {}
	var id := Ships.safe_id(ship_id)
	var rot: Array = SHIP_STAT_ROTATION.get(id, SHIP_STAT_ROTATION["orion"])
	var base: Dictionary = rot[(target_level - 1) % rot.size()]
	var key := String(base.stat)
	var scaled := _round_stat_value(key, float(base.step) * level_step_scale(target_level))
	return {
		"stat": key,
		"step": scaled,
		"label": _format_stat_label(key, scaled),
	}

## Cumulative single-stat gains from Lv.1..`level` for `ship_id` (empty at Lv.0).
static func ship_level_mods(level: int, ship_id: String = "orion") -> Dictionary:
	var lv := clampi(level, SHIP_MIN_LEVEL, SHIP_MAX_LEVEL)
	if lv <= 0: return {}
	var id := Ships.safe_id(ship_id)
	var out: Dictionary = {}
	for step_lv in range(1, lv + 1):
		var item := level_stat_step(id, step_lv)
		var key := String(item.stat)
		out[key] = float(out.get(key, 0.0)) + float(item.step)
	return out

## Currency & ticket rewards granted when reaching `new_level` (1..30).
## Coins every level; Gems & Tickets strictly every 5 levels (Lv.5/10/15/20/25/30) as clear milestones.
static func level_up_reward(new_level: int, pc_mode: bool = true) -> Dictionary:
	if new_level <= 0: return {"coins": 0, "gems": 0, "tickets": 0}
	var coins := 40 + new_level * 12
	var base_gems := 0
	var tickets := 0
	if new_level % 5 == 0:
		coins += 80
		base_gems = 35 if new_level >= SHIP_MAX_LEVEL else (8 + int(new_level / 5) * 4)
		tickets = 2 if new_level >= SHIP_MAX_LEVEL else 1
	return {
		"coins": coins,
		"gems": Economy.scale_gems(base_gems, pc_mode),
		"tickets": tickets,
	}

## Pooled Skill Points: every unlocked ship contributes its current level (Lv.0 = 0 SP, Lv.30 = 30 SP -> max 420 SP).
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

static func is_xp_locked(ship_id: String) -> bool:
	var id := Ships.safe_id(ship_id)
	return String(Economy.unlock_info(id).get("kind", "")) == "grid"

static func grant_grid_ship_level(profile: Dictionary, ship_id: String, target_level: int, pc_mode: bool = true) -> Dictionary:
	var id := Ships.safe_id(ship_id)
	var levels: Dictionary = profile.get("ship_levels", {})
	var before_lv := clampi(int(levels.get(id, SHIP_MIN_LEVEL)), SHIP_MIN_LEVEL, SHIP_MAX_LEVEL)
	var lv := clampi(maxi(before_lv, target_level), SHIP_MIN_LEVEL, SHIP_MAX_LEVEL)
	var reward_coins := 0
	var reward_gems := 0
	var reward_tickets := 0
	var stat_gains: Array[String] = []
	for step_lv in range(before_lv + 1, lv + 1):
		var step_info := level_stat_step(id, step_lv)
		if not step_info.is_empty(): stat_gains.append(String(step_info.label))
		var rw := level_up_reward(step_lv, pc_mode)
		reward_coins += int(rw.coins)
		reward_gems += int(rw.gems)
		reward_tickets += int(rw.tickets)
	levels[id] = lv
	profile["ship_levels"] = levels
	if reward_coins > 0: profile["coins"] = int(profile.get("coins", 0)) + reward_coins
	if reward_gems > 0: profile["gems"] = int(profile.get("gems", 0)) + reward_gems
	if reward_tickets > 0: profile["tickets"] = int(profile.get("tickets", 0)) + reward_tickets
	return {
		"ship_id": id,
		"xp_gained": 0,
		"level_before": before_lv,
		"level_after": lv,
		"leveled_up": lv - before_lv,
		"su4_unlocked": before_lv < SU4_UNLOCK_LEVEL and lv >= SU4_UNLOCK_LEVEL,
		"su5_unlocked": before_lv < SU5_UNLOCK_LEVEL and lv >= SU5_UNLOCK_LEVEL,
		"reward_coins": reward_coins,
		"reward_gems": reward_gems,
		"reward_tickets": reward_tickets,
		"stat_gains": stat_gains,
		"from_grid": true,
	}

static func add_ship_xp(profile: Dictionary, ship_id: String, amount: int, pc_mode: bool = true) -> Dictionary:
	var id := Ships.safe_id(ship_id)
	var levels: Dictionary = profile.get("ship_levels", {})
	var xp_map: Dictionary = profile.get("ship_xp", {})
	var lv := clampi(int(levels.get(id, SHIP_MIN_LEVEL)), SHIP_MIN_LEVEL, SHIP_MAX_LEVEL)
	if is_xp_locked(id):
		return {
			"ship_id": id,
			"xp_gained": 0,
			"level_before": lv,
			"level_after": lv,
			"leveled_up": 0,
			"su4_unlocked": false,
			"su5_unlocked": false,
			"reward_coins": 0,
			"reward_gems": 0,
			"reward_tickets": 0,
			"stat_gains": [],
			"xp_locked": true,
		}
	var before_lv := lv
	var cur_xp := maxi(0, int(xp_map.get(id, 0))) + maxi(0, amount)
	var reward_coins := 0
	var reward_gems := 0
	var reward_tickets := 0
	var stat_gains: Array[String] = []
	while lv < SHIP_MAX_LEVEL:
		var need := ship_xp_need(lv)
		if cur_xp < need: break
		cur_xp -= need
		lv += 1
		var rew := level_up_reward(lv, pc_mode)
		reward_coins += int(rew.coins)
		reward_gems += int(rew.gems)
		reward_tickets += int(rew.tickets)
		var st := level_stat_step(id, lv)
		if not st.is_empty(): stat_gains.append("Lv.%d %s" % [lv, String(st.label)])
	if lv >= SHIP_MAX_LEVEL: cur_xp = 0
	levels[id] = lv
	xp_map[id] = cur_xp
	profile["ship_levels"] = levels
	profile["ship_xp"] = xp_map
	profile["coins"] = int(profile.get("coins", 0)) + reward_coins
	profile["gems"] = int(profile.get("gems", 0)) + reward_gems
	profile["tickets"] = int(profile.get("tickets", 0)) + reward_tickets
	return {
		"ship_id": id,
		"xp_gained": maxi(0, amount),
		"level_before": before_lv,
		"level_after": lv,
		"levels_gained": lv - before_lv,
		"reward_coins": reward_coins,
		"reward_gems": reward_gems,
		"reward_tickets": reward_tickets,
		"stat_gains": stat_gains,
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
