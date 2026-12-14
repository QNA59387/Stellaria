extends RefCounted
## P8-10: 7-tier Boss & Elite Rift Chests (일반..신성). Earned during a run (mid boss, final boss,
## elite invasion rift), saved to profile pending_chests, and opened on the result screen or lobby.

const Difficulty = preload("res://scripts/core/difficulty.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

const TIER_NAMES := ["일반", "희귀", "레어", "에픽", "전설", "신화", "신성"]
const TIER_COLORS := [
	Color("b4c3d5"), Color("5ae597"), Color("479fff"),
	Color("b373ff"), Color("ffbd47"), Color("ff5d82"), Color("a1fff9"),
]

## Base rewards per tier [coins_min, coins_max, gems_min, gems_max, xp_min, xp_max, ticket_prob].
## Rebalanced gem drops so chests feel rewarding without flooding premium currency (100★ = ₩990 anchor).
const TIER_TABLE := [
	{"coins": [60, 100], "gems": [1, 2], "xp": [60, 100], "ticket_prob": 0.05},
	{"coins": [110, 170], "gems": [2, 4], "xp": [110, 170], "ticket_prob": 0.12},
	{"coins": [180, 270], "gems": [4, 6], "xp": [180, 260], "ticket_prob": 0.22},
	{"coins": [290, 420], "gems": [6, 10], "xp": [280, 400], "ticket_prob": 0.35},
	{"coins": [460, 660], "gems": [10, 16], "xp": [430, 620], "ticket_prob": 0.55},
	{"coins": [720, 1000], "gems": [16, 24], "xp": [680, 950], "ticket_prob": 1.00},
	{"coins": [1100, 1500], "gems": [25, 38], "xp": [1050, 1450], "ticket_prob": 1.00},
]

const MID_BOSS_TIER := {"easy": [0, 2], "normal": [1, 3], "hard": [2, 4], "nightmare": [3, 5], "impossible": [4, 6]}
const FINAL_BOSS_TIER := {"easy": [2, 4], "normal": [3, 5], "hard": [4, 6], "nightmare": [4, 6], "impossible": [5, 6]}
const ELITE_RIFT_TIER := {"easy": [0, 2], "normal": [1, 3], "hard": [2, 4], "nightmare": [3, 5], "impossible": [4, 6]}

static func _roll_tier(bounds: Array, rng: RandomNumberGenerator) -> int:
	var lo := clampi(int(bounds[0]), 0, 6)
	var hi := clampi(int(bounds[1]), lo, 6)
	if lo == hi: return lo
	var r := rng.randf() if rng != null else randf()
	# Weighted toward lower tiers within the range (55% lo, 32% mid, 13% hi).
	if hi - lo == 1: return lo if r < 0.65 else hi
	if r < 0.55: return lo
	if r < 0.87: return lo + 1
	return hi

static func run_drops(state: Variant, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var diff_id := Difficulty.safe_id(String(state.get("difficulty_id")))
	if state.get("mid_boss_time") != null:
		var t := _roll_tier(MID_BOSS_TIER.get(diff_id, [1, 3]), rng)
		out.append({"tier": t, "source": "중간 보스", "name": "%s 보스 상자" % TIER_NAMES[t]})
	if state.get("final_boss_time") != null:
		var t := _roll_tier(FINAL_BOSS_TIER.get(diff_id, [3, 5]), rng)
		out.append({"tier": t, "source": "최종 보스", "name": "%s 최종 보스 상자" % TIER_NAMES[t]})
	var elite_count := 0
	var rr: Variant = state.get("rift_rewards")
	if rr is Dictionary:
		elite_count = maxi(0, int((rr as Dictionary).get("elite_chests", 0)))
	elif rr is Array:
		for reward: Variant in (rr as Array):
			if reward is Dictionary and String((reward as Dictionary).get("kind", "")) == "elite_chest":
				elite_count += 1
	for i in elite_count:
		var t := _roll_tier(ELITE_RIFT_TIER.get(diff_id, [1, 3]), rng)
		out.append({"tier": t, "source": "엘리트 침공", "name": "%s 엘리트 상자" % TIER_NAMES[t]})
	return out

static func enqueue(profile: Dictionary, drops: Array) -> void:
	var list: Array = profile.get("pending_chests", [])
	for drop: Variant in drops:
		if drop is Dictionary: list.append((drop as Dictionary).duplicate())
	profile["pending_chests"] = list

static func pending(profile: Dictionary) -> Array:
	var list: Variant = profile.get("pending_chests", [])
	return list if list is Array else []

static func open_at(profile: Dictionary, index: int, ship_id: String = "", pc_mode: bool = true, rng: RandomNumberGenerator = null) -> Dictionary:
	var list := pending(profile)
	if index < 0 or index >= list.size():
		return {"ok": false, "reason": "열 수 있는 상자가 없습니다."}
	var chest: Dictionary = list[index]
	list.remove_at(index)
	profile["pending_chests"] = list
	var tier := clampi(int(chest.get("tier", 0)), 0, TIER_TABLE.size() - 1)
	var spec: Dictionary = TIER_TABLE[tier]
	var coins := _rand_range(int(spec.coins[0]), int(spec.coins[1]), rng)
	var base_gems := _rand_range(int(spec.gems[0]), int(spec.gems[1]), rng)
	var gems := Economy.scale_gems(base_gems, pc_mode)
	var xp := _rand_range(int(spec.xp[0]), int(spec.xp[1]), rng)
	var roll := rng.randf() if rng != null else randf()
	var tickets := 1 if roll < float(spec.ticket_prob) else 0
	profile["coins"] = int(profile.get("coins", 0)) + coins
	profile["gems"] = int(profile.get("gems", 0)) + gems
	profile["tickets"] = int(profile.get("tickets", 0)) + tickets
	var target_ship := ship_id if ship_id != "" else String(profile.get("ship", "orion"))
	var xp_res := MetaProgression.add_ship_xp(profile, target_ship, xp, pc_mode)
	return {
		"ok": true,
		"tier": tier,
		"tier_name": TIER_NAMES[tier],
		"color": TIER_COLORS[tier],
		"source": String(chest.get("source", "보스")),
		"coins": coins,
		"gems": gems,
		"xp": xp,
		"tickets": tickets,
		"ship_xp_result": xp_res,
	}

static func _rand_range(lo: int, hi: int, rng: RandomNumberGenerator) -> int:
	if hi <= lo: return lo
	return rng.randi_range(lo, hi) if rng != null else randi_range(lo, hi)
