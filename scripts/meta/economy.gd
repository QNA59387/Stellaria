extends RefCounted
## P8-03..05 / P8-13: Two-currency economy (Coins + Nether-Star Gems), ship unlock pricing,
## run coin payout with first-run 1,000-coin guarantee, and PC free daily rewards & 1.5x gem rate.

const Ships = preload("res://scripts/core/ships.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")

const FIRST_RUN_COIN_FLOOR := 1000
const COINS_PER_MINUTE := 100.0
const MID_BOSS_COIN_BONUS := 80.0
const FINAL_BOSS_COIN_BONUS := 200.0
const PC_GEM_RATE := 1.5

const DAILY_FREE_GEMS := 25
const DAILY_DOUBLE_XP_CHARGES := 2
const REVIVE_GEM_COST := 10

const DIFF_COIN_MULT := {
	"easy": 0.7,
	"normal": 1.0,
	"hard": 1.5,
	"impossible": 2.5,
}

## Data-driven ship unlock catalog (no ship-id equality branches outside scripts/ships/).
## kind: "default" | "coin" | "gem" | "ach"
const SHIP_UNLOCK := {
	"orion": {"kind": "default", "coins": 0, "gems": 0, "ach": ""},
	"flare": {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""},
	"splitter": {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""},
	"titan": {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""},
	"swift": {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""},
	"piercer": {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""},
	"swarm": {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""},
	"lumen": {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""},
	"mirror": {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""},
	"phantom": {"kind": "gem", "coins": 0, "gems": 800, "ach": ""},
	"graviton": {"kind": "gem", "coins": 0, "gems": 800, "ach": ""},
	"spectre": {"kind": "gem", "coins": 0, "gems": 800, "ach": ""},
	"reaper": {"kind": "ach", "coins": 0, "gems": 0, "ach": "ach_unlock_reaper"},
	"oracle": {"kind": "ach", "coins": 0, "gems": 0, "ach": "ach_unlock_oracle"},
}

static func unlock_info(ship_id: String) -> Dictionary:
	var id := Ships.safe_id(ship_id)
	return SHIP_UNLOCK.get(id, {"kind": "coin", "coins": 1000, "gems": 300, "ach": ""})

static func is_unlocked(profile: Dictionary, ship_id: String, unlock_all: bool = false) -> bool:
	if unlock_all: return true
	var id := Ships.safe_id(ship_id)
	var info: Dictionary = unlock_info(id)
	if String(info.get("kind", "")) == "default": return true
	var owned: Variant = profile.get("unlocked_ships", [])
	return owned is Array and id in (owned as Array)

static func unlocked_list(profile: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var owned: Variant = profile.get("unlocked_ships", [])
	for id: String in Ships.ids():
		var info: Dictionary = unlock_info(id)
		if String(info.get("kind", "")) == "default" or (owned is Array and id in (owned as Array)):
			out.append(id)
	return out

static func grant_ship(profile: Dictionary, ship_id: String) -> bool:
	var id := Ships.safe_id(ship_id)
	var owned: Array = profile.get("unlocked_ships", [])
	if id in owned: return false
	owned.append(id)
	profile["unlocked_ships"] = owned
	var levels: Dictionary = profile.get("ship_levels", {})
	if not levels.has(id): levels[id] = 0
	profile["ship_levels"] = levels
	var xp: Dictionary = profile.get("ship_xp", {})
	if not xp.has(id): xp[id] = 0
	profile["ship_xp"] = xp
	return true

static func can_buy_ship(profile: Dictionary, ship_id: String, currency: String, discount_pct: int = 0) -> Dictionary:
	var id := Ships.safe_id(ship_id)
	if is_unlocked(profile, id, false):
		return {"ok": false, "reason": "이미 보유 중인 기체입니다.", "cost": 0}
	var info: Dictionary = unlock_info(id)
	var kind := String(info.get("kind", ""))
	if kind == "ach":
		return {"ok": false, "reason": "업적 달성으로만 해금할 수 있습니다.", "cost": 0}
	if currency == "coins":
		var raw_coins := int(info.get("coins", 0))
		if raw_coins <= 0:
			return {"ok": false, "reason": "보석으로만 해금할 수 있는 특수 기체입니다.", "cost": 0}
		var cost := maxi(1, int(round(float(raw_coins) * (1.0 - clampf(float(discount_pct), 0.0, 90.0) / 100.0))))
		if int(profile.get("coins", 0)) < cost:
			return {"ok": false, "reason": "코인이 부족합니다.", "cost": cost}
		return {"ok": true, "reason": "", "cost": cost}
	if currency == "gems":
		var raw_gems := int(info.get("gems", 0))
		if raw_gems <= 0:
			return {"ok": false, "reason": "보석으로 구매할 수 없는 기체입니다.", "cost": 0}
		var cost := maxi(1, int(round(float(raw_gems) * (1.0 - clampf(float(discount_pct), 0.0, 90.0) / 100.0))))
		if int(profile.get("gems", 0)) < cost:
			return {"ok": false, "reason": "보석이 부족합니다.", "cost": cost}
		return {"ok": true, "reason": "", "cost": cost}
	return {"ok": false, "reason": "잘못된 재화입니다.", "cost": 0}

static func buy_ship(profile: Dictionary, ship_id: String, currency: String, discount_pct: int = 0) -> Dictionary:
	var check := can_buy_ship(profile, ship_id, currency, discount_pct)
	if not bool(check.ok): return check
	var cost := int(check.cost)
	if currency == "coins": profile["coins"] = int(profile.get("coins", 0)) - cost
	else: profile["gems"] = int(profile.get("gems", 0)) - cost
	grant_ship(profile, ship_id)
	return {"ok": true, "reason": "", "cost": cost, "ship_id": Ships.safe_id(ship_id)}

static func difficulty_coin_mult(diff_id: String) -> float:
	return float(DIFF_COIN_MULT.get(Difficulty.safe_id(diff_id), 1.0))

static func scale_gems(base_gems: int, pc_mode: bool = true) -> int:
	if base_gems <= 0: return 0
	return int(ceil(float(base_gems) * (PC_GEM_RATE if pc_mode else 1.0)))

static func run_coins(state: Variant, coin_bonus_pct: float = 0.0) -> Dictionary:
	var elapsed := maxf(0.0, float(state.get("elapsed")))
	var diff_id := Difficulty.safe_id(String(state.get("difficulty_id")))
	var mult := difficulty_coin_mult(diff_id)
	var time_coins := (elapsed / 60.0) * COINS_PER_MINUTE
	var boss_coins := 0.0
	if state.get("mid_boss_time") != null: boss_coins += MID_BOSS_COIN_BONUS
	if state.get("final_boss_time") != null: boss_coins += FINAL_BOSS_COIN_BONUS
	var rift_coins := 0
	var rr: Variant = state.get("rift_rewards")
	if rr is Dictionary:
		rift_coins = int((rr as Dictionary).get("coins", 0))
	elif rr is Array:
		for reward: Variant in (rr as Array):
			if reward is Dictionary and String((reward as Dictionary).get("kind", "")) == "bounty_coins":
				rift_coins += int((reward as Dictionary).get("amount", 0))
	var bonus_mult := 1.0 + maxf(0.0, coin_bonus_pct)
	var total := int(round((time_coins + boss_coins + float(rift_coins)) * mult * bonus_mult))
	return {
		"total": maxi(0, total),
		"time_coins": int(round(time_coins * mult)),
		"boss_coins": int(round(boss_coins * mult)),
		"rift_coins": rift_coins,
		"diff_mult": mult,
		"bonus_mult": bonus_mult,
	}

static func apply_first_run_floor(profile: Dictionary) -> int:
	if bool(profile.get("first_run_bonus_claimed", false)): return 0
	profile["first_run_bonus_claimed"] = true
	var current := int(profile.get("coins", 0))
	if current >= FIRST_RUN_COIN_FLOOR: return 0
	var added := FIRST_RUN_COIN_FLOOR - current
	profile["coins"] = FIRST_RUN_COIN_FLOOR
	return added

static func today_key(unix_time: int = -1) -> String:
	var t := unix_time if unix_time >= 0 else int(Time.get_unix_time_from_system())
	var dt: Dictionary = Time.get_datetime_dict_from_unix_time(t)
	return "%04d-%02d-%02d" % [int(dt.year), int(dt.month), int(dt.day)]

static func sync_daily_rewards(profile: Dictionary, date_key: String = "") -> Dictionary:
	var day := date_key if date_key != "" else today_key()
	var dr: Dictionary = profile.get("daily_rewards", {})
	if String(dr.get("date", "")) != day:
		dr = {"date": day, "gems_claimed": false, "xp_charges": DAILY_DOUBLE_XP_CHARGES, "xp_active": bool(dr.get("xp_active", false))}
		profile["daily_rewards"] = dr
	return dr

static func claim_daily_free_gems(profile: Dictionary, pc_mode: bool = true, date_key: String = "") -> Dictionary:
	var dr := sync_daily_rewards(profile, date_key)
	if bool(dr.get("gems_claimed", false)):
		return {"ok": false, "gems": 0, "reason": "오늘의 무료 보석을 이미 받았습니다."}
	var amount := scale_gems(DAILY_FREE_GEMS, pc_mode)
	dr["gems_claimed"] = true
	profile["daily_rewards"] = dr
	profile["gems"] = int(profile.get("gems", 0)) + amount
	return {"ok": true, "gems": amount, "reason": ""}

static func activate_double_xp(profile: Dictionary, date_key: String = "") -> Dictionary:
	var dr := sync_daily_rewards(profile, date_key)
	if bool(dr.get("xp_active", false)):
		return {"ok": false, "reason": "이미 다음 판 기체 경험치 2배가 활성화되어 있습니다."}
	var charges := int(dr.get("xp_charges", 0))
	if charges <= 0:
		return {"ok": false, "reason": "오늘의 경험치 2배 횟수를 모두 사용했습니다."}
	dr["xp_charges"] = charges - 1
	dr["xp_active"] = true
	profile["daily_rewards"] = dr
	return {"ok": true, "charges_left": charges - 1, "reason": ""}

## Solo run revive with Nether-Star Gems (10 gems; never allowed in Co-op or Versus).
static func buy_revive(profile: Dictionary) -> Dictionary:
	var gems := int(profile.get("gems", 0))
	if gems < REVIVE_GEM_COST:
		return {"ok": false, "cost": REVIVE_GEM_COST, "gems": gems, "reason": "보석이 부족합니다."}
	profile["gems"] = gems - REVIVE_GEM_COST
	return {"ok": true, "cost": REVIVE_GEM_COST, "gems": int(profile["gems"]), "reason": ""}
