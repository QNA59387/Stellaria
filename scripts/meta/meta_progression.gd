extends RefCounted
## P8-06 (User Rework): Per-ship levels starting at Lv.0 up to Lv.30.
## - Each level-up (1..30) increases EXACTLY ONE stat tailored to that ship's playstyle rotation.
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

const DIFF_XP_MULT := {
	"easy": 0.8,
	"normal": 1.0,
	"hard": 1.35,
	"impossible": 1.8,
}

## Playstyle-specific single-stat rotations per ship (data-driven dict, zero ship-id branches).
## Each level `lv` (1..30) picks entry `(lv - 1) % rotation.size()`, increasing ONLY that 1 stat.
const SHIP_STAT_ROTATION := {
	"orion": [
		{"stat": "damage", "step": 0.025, "label": "공격력 +2.5%"},
		{"stat": "hp", "step": 10.0, "label": "최대 체력 +10"},
		{"stat": "rate", "step": 0.02, "label": "공격 속도 +2.0%"},
		{"stat": "shield", "step": 8.0, "label": "보호막 +8"},
		{"stat": "ult", "step": 0.04, "label": "궁극기 충전 +4%"},
	],
	"flare": [
		{"stat": "damage", "step": 0.03, "label": "공격력 +3.0%"},
		{"stat": "rate", "step": 0.025, "label": "공격 속도 +2.5%"},
		{"stat": "crit_dmg", "step": 0.06, "label": "치명타 피해 +6%"},
		{"stat": "boss_dmg", "step": 0.035, "label": "보스 피해 +3.5%"},
	],
	"splitter": [
		{"stat": "rate", "step": 0.025, "label": "공격 속도 +2.5%"},
		{"stat": "crit", "step": 0.015, "label": "치명타 확률 +1.5%"},
		{"stat": "crit_dmg", "step": 0.06, "label": "치명타 피해 +6%"},
		{"stat": "damage", "step": 0.02, "label": "공격력 +2.0%"},
	],
	"titan": [
		{"stat": "hp", "step": 16.0, "label": "최대 체력 +16"},
		{"stat": "shield", "step": 14.0, "label": "보호막 +14"},
		{"stat": "shield_regen", "step": 0.3, "label": "보호막 재생 +0.3/s"},
		{"stat": "dmg_reduce", "step": 0.01, "label": "받는 피해 -1%"},
	],
	"swift": [
		{"stat": "speed", "step": 0.02, "label": "이동 속도 +2.0%"},
		{"stat": "dash", "step": 0.05, "label": "대시 회복 +5%"},
		{"stat": "rate", "step": 0.025, "label": "공격 속도 +2.5%"},
		{"stat": "crit", "step": 0.015, "label": "치명타 확률 +1.5%"},
	],
	"piercer": [
		{"stat": "damage", "step": 0.03, "label": "공격력 +3.0%"},
		{"stat": "crit", "step": 0.015, "label": "치명타 확률 +1.5%"},
		{"stat": "boss_dmg", "step": 0.04, "label": "보스 피해 +4%"},
		{"stat": "crit_dmg", "step": 0.06, "label": "치명타 피해 +6%"},
	],
	"swarm": [
		{"stat": "damage", "step": 0.025, "label": "공격력 +2.5%"},
		{"stat": "perk", "step": 0.04, "label": "특전 게이지 +4%"},
		{"stat": "ult", "step": 0.04, "label": "궁극기 충전 +4%"},
		{"stat": "hp", "step": 10.0, "label": "최대 체력 +10"},
	],
	"lumen": [
		{"stat": "damage", "step": 0.03, "label": "공격력 +3.0%"},
		{"stat": "boss_dmg", "step": 0.04, "label": "보스 피해 +4%"},
		{"stat": "ult", "step": 0.045, "label": "궁극기 충전 +4.5%"},
		{"stat": "rate", "step": 0.02, "label": "공격 속도 +2.0%"},
	],
	"mirror": [
		{"stat": "shield", "step": 12.0, "label": "보호막 +12"},
		{"stat": "shield_regen", "step": 0.3, "label": "보호막 재생 +0.3/s"},
		{"stat": "ult", "step": 0.04, "label": "궁극기 충전 +4%"},
		{"stat": "damage", "step": 0.025, "label": "공격력 +2.5%"},
	],
	"reaper": [
		{"stat": "damage", "step": 0.03, "label": "공격력 +3.0%"},
		{"stat": "crit_dmg", "step": 0.07, "label": "치명타 피해 +7%"},
		{"stat": "speed", "step": 0.02, "label": "이동 속도 +2.0%"},
		{"stat": "ult", "step": 0.04, "label": "궁극기 충전 +4%"},
	],
	"oracle": [
		{"stat": "ult", "step": 0.045, "label": "궁극기 충전 +4.5%"},
		{"stat": "perk", "step": 0.04, "label": "특전 게이지 +4%"},
		{"stat": "shield", "step": 10.0, "label": "보호막 +10"},
		{"stat": "damage", "step": 0.025, "label": "공격력 +2.5%"},
	],
	"phantom": [
		{"stat": "rate", "step": 0.025, "label": "공격 속도 +2.5%"},
		{"stat": "crit_dmg", "step": 0.06, "label": "치명타 피해 +6%"},
		{"stat": "dash", "step": 0.05, "label": "대시 회복 +5%"},
		{"stat": "damage", "step": 0.025, "label": "공격력 +2.5%"},
	],
	"graviton": [
		{"stat": "damage", "step": 0.03, "label": "공격력 +3.0%"},
		{"stat": "hp", "step": 12.0, "label": "최대 체력 +12"},
		{"stat": "shield", "step": 10.0, "label": "보호막 +10"},
		{"stat": "boss_dmg", "step": 0.04, "label": "보스 피해 +4%"},
	],
	"spectre": [
		{"stat": "perk", "step": 0.045, "label": "특전 게이지 +4.5%"},
		{"stat": "ult", "step": 0.045, "label": "궁극기 충전 +4.5%"},
		{"stat": "rate", "step": 0.025, "label": "공격 속도 +2.5%"},
		{"stat": "shield", "step": 10.0, "label": "보호막 +10"},
	],
}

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

## The single stat step gained upon reaching `target_level` (1..30) for `ship_id`.
static func level_stat_step(ship_id: String, target_level: int) -> Dictionary:
	if target_level <= 0 or target_level > SHIP_MAX_LEVEL: return {}
	var id := Ships.safe_id(ship_id)
	var rot: Array = SHIP_STAT_ROTATION.get(id, SHIP_STAT_ROTATION["orion"])
	return rot[(target_level - 1) % rot.size()]

## Cumulative single-stat gains from Lv.1..`level` for `ship_id` (empty at Lv.0).
static func ship_level_mods(level: int, ship_id: String = "orion") -> Dictionary:
	var lv := clampi(level, SHIP_MIN_LEVEL, SHIP_MAX_LEVEL)
	if lv <= 0: return {}
	var id := Ships.safe_id(ship_id)
	var rot: Array = SHIP_STAT_ROTATION.get(id, SHIP_STAT_ROTATION["orion"])
	var out: Dictionary = {}
	for step_lv in range(1, lv + 1):
		var item: Dictionary = rot[(step_lv - 1) % rot.size()]
		var key := String(item.stat)
		out[key] = float(out.get(key, 0.0)) + float(item.step)
	return out

## Currency & ticket rewards granted when reaching `new_level` (1..30).
static func level_up_reward(new_level: int, pc_mode: bool = true) -> Dictionary:
	if new_level <= 0: return {"coins": 0, "gems": 0, "tickets": 0}
	var coins := 40 + new_level * 12
	var base_gems := 5 + int(new_level / 5) * 3
	var tickets := 0
	if new_level % 5 == 0:
		coins += 80
		base_gems += 10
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

static func add_ship_xp(profile: Dictionary, ship_id: String, amount: int, pc_mode: bool = true) -> Dictionary:
	var id := Ships.safe_id(ship_id)
	var levels: Dictionary = profile.get("ship_levels", {})
	var xp_map: Dictionary = profile.get("ship_xp", {})
	var lv := clampi(int(levels.get(id, SHIP_MIN_LEVEL)), SHIP_MIN_LEVEL, SHIP_MAX_LEVEL)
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
