extends RefCounted
## P8-03..05 / P8-13: Two-currency economy (Coins + Nether-Star Gems), ship unlock pricing,
## run coin payout with first-run 1,000-coin guarantee, and PC free daily rewards & 1.5x gem rate.

const Ships = preload("res://scripts/core/ships.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")

const FIRST_RUN_COIN_FLOOR := 250
const COINS_PER_MINUTE := 38.0
const MID_BOSS_COIN_BONUS := 45.0
const FINAL_BOSS_COIN_BONUS := 100.0
const PC_GEM_RATE := 1.2

const DAILY_FREE_GEMS := 25
const DAILY_DOUBLE_XP_CHARGES := 2
const REVIVE_GEM_COST := 10
const VOUCHER_SELL_COINS := 1500

const DIFF_COIN_MULT := {
	"easy": 0.7,
	"normal": 1.0,
	"hard": 1.5,
	"nightmare": 2.0,
	"impossible": 3.0,
}

## Data-driven ship unlock catalog (no ship-id equality branches outside scripts/ships/).
## kind: "default" | "coin" | "gem" | "ach"
const SHIP_UNLOCK := {
	"orion": {"kind": "default", "coins": 0, "gems": 0, "ach": ""},
	"flare": {"kind": "coin", "coins": 1500, "gems": 120, "ach": ""},
	"splitter": {"kind": "coin", "coins": 1500, "gems": 120, "ach": ""},
	"titan": {"kind": "coin", "coins": 1500, "gems": 120, "ach": ""},
	"swift": {"kind": "coin", "coins": 1500, "gems": 120, "ach": ""},
	"piercer": {"kind": "coin", "coins": 1500, "gems": 120, "ach": ""},
	"swarm": {"kind": "coin", "coins": 1500, "gems": 120, "ach": ""},
	"lumen": {"kind": "coin", "coins": 1500, "gems": 120, "ach": ""},
	"mirror": {"kind": "coin", "coins": 3000, "gems": 200, "ach": "", "voucher_ok": false},
	"phantom": {"kind": "gem", "coins": 0, "gems": 600, "ach": ""},
	"graviton": {"kind": "gem", "coins": 0, "gems": 600, "ach": ""},
	"spectre": {"kind": "gem", "coins": 0, "gems": 600, "ach": ""},
	"reaper": {"kind": "ach", "coins": 0, "gems": 0, "ach": "ach_unlock_reaper"},
	"oracle": {"kind": "ach", "coins": 0, "gems": 0, "ach": "ach_unlock_oracle"},
	"nova_core": {"kind": "grid", "coins": 0, "gems": 0, "ach": ""},
	"valkyrie": {"kind": "ach", "coins": 0, "gems": 0, "ach": "ach_unlock_valkyrie"},
	"eclipse": {"kind": "ach", "coins": 0, "gems": 0, "ach": "ach_unlock_eclipse"},
	"bastion": {"kind": "coin", "coins": 10000, "gems": 450, "ach": "", "voucher_ok": false},
	"virus": {"kind": "coin", "coins": 3000, "gems": 200, "ach": "", "voucher_ok": false},
	"chronos": {"kind": "gem", "coins": 0, "gems": 600, "ach": ""},
	"colossus": {"kind": "coin", "coins": 3000, "gems": 200, "ach": "", "voucher_ok": false},
	"seraphim": {"kind": "coin", "coins": 3000, "gems": 200, "ach": "", "voucher_ok": false},
	"venom": {"kind": "coin", "coins": 3000, "gems": 200, "ach": "", "voucher_ok": false},
	"flasker": {"kind": "coin", "coins": 3000, "gems": 200, "ach": "", "voucher_ok": false},
}

## Each difficulty awards 3 Stars (★1 Mid Boss / ★2 Final Boss / ★3 1,000,000 Score) with escalating gem milestones starting at 30/50/100.
const DIFF_MILESTONES := {
	"easy": [
		{"id": "easy_mid", "star": 1, "kind": "mid_boss", "label": "★1 중간 보스", "reward_text": "코인 기체 획득권 ×1 · 30★", "vouchers": 1, "gems": 30, "tickets": 0, "ship": ""},
		{"id": "easy_final", "star": 2, "kind": "final_boss", "label": "★2 최종 보스", "reward_text": "코인 기체 획득권 ×1 · 50★", "vouchers": 1, "gems": 50, "tickets": 0, "ship": ""},
		{"id": "easy_1m", "star": 3, "kind": "score_1m", "label": "★3 100만점", "reward_text": "보석 100★ · 뽑기권 3장", "vouchers": 0, "gems": 100, "tickets": 3, "ship": ""},
	],
	"normal": [
		{"id": "normal_mid", "star": 1, "kind": "mid_boss", "label": "★1 중간 보스", "reward_text": "발키리 해금 · 35★", "vouchers": 0, "gems": 35, "tickets": 0, "ship": "valkyrie"},
		{"id": "normal_final", "star": 2, "kind": "final_boss", "label": "★2 최종 보스", "reward_text": "오라클 해금 · 60★", "vouchers": 0, "gems": 60, "tickets": 0, "ship": "oracle"},
		{"id": "normal_1m", "star": 3, "kind": "score_1m", "label": "★3 100만점", "reward_text": "보석 115★ · 뽑기권 5장", "vouchers": 0, "gems": 115, "tickets": 5, "ship": ""},
	],
	"hard": [
		{"id": "hard_mid", "star": 1, "kind": "mid_boss", "label": "★1 중간 보스", "reward_text": "보석 40★ · 뽑기권 3장", "vouchers": 0, "gems": 40, "tickets": 3, "ship": ""},
		{"id": "hard_final", "star": 2, "kind": "final_boss", "label": "★2 최종 보스", "reward_text": "보석 70★ · 뽑기권 5장", "vouchers": 0, "gems": 70, "tickets": 5, "ship": ""},
		{"id": "hard_1m", "star": 3, "kind": "score_1m", "label": "★3 100만점", "reward_text": "보석 130★ · 뽑기권 8장", "vouchers": 0, "gems": 130, "tickets": 8, "ship": ""},
	],
	"nightmare": [
		{"id": "nm_mid", "star": 1, "kind": "mid_boss", "label": "★1 중간 보스", "reward_text": "보석 50★ · 뽑기권 4장", "vouchers": 0, "gems": 50, "tickets": 4, "ship": ""},
		{"id": "nm_final", "star": 2, "kind": "final_boss", "label": "★2 최종 보스", "reward_text": "보석 85★ · 뽑기권 6장", "vouchers": 0, "gems": 85, "tickets": 6, "ship": ""},
		{"id": "nm_1m", "star": 3, "kind": "score_1m", "label": "★3 100만점", "reward_text": "보석 150★ · 뽑기권 10장", "vouchers": 0, "gems": 150, "tickets": 10, "ship": ""},
	],
	"impossible": [
		{"id": "imp_mid", "star": 1, "kind": "mid_boss", "label": "★1 중간 보스", "reward_text": "보석 60★ · 뽑기권 5장", "vouchers": 0, "gems": 60, "tickets": 5, "ship": ""},
		{"id": "imp_final", "star": 2, "kind": "final_boss", "label": "★2 최종 보스", "reward_text": "이클립스 해금 · 100★", "vouchers": 0, "gems": 100, "tickets": 0, "ship": "eclipse"},
		{"id": "imp_1m", "star": 3, "kind": "score_1m", "label": "★3 100만점", "reward_text": "보석 180★ · 뽑기권 12장", "vouchers": 0, "gems": 180, "tickets": 12, "ship": ""},
	],
}

static func difficulty_stars(profile: Dictionary, diff_id: String) -> int:
	var claimed: Dictionary = profile.get("diff_milestones", {})
	var stars := 0
	for m: Dictionary in DIFF_MILESTONES.get(Difficulty.safe_id(diff_id), []):
		if bool(claimed.get(String(m.id), false)): stars += 1
	return stars

static func total_stars(profile: Dictionary) -> int:
	var sum := 0
	for id: String in Difficulty.IDS:
		sum += difficulty_stars(profile, id)
	return sum

static func milestones_for(profile: Dictionary, diff_id: String) -> Array[Dictionary]:
	var d := Difficulty.safe_id(diff_id)
	var claimed: Dictionary = profile.get("diff_milestones", {})
	var out: Array[Dictionary] = []
	for m: Dictionary in DIFF_MILESTONES.get(d, []):
		var copy := m.duplicate(true)
		copy["done"] = bool(claimed.get(String(m.id), false))
		out.append(copy)
	return out

static func evaluate_milestones(profile: Dictionary, state: Variant, pc_mode: bool = true) -> Array[Dictionary]:
	if profile.get("diff_milestones") is not Dictionary: profile["diff_milestones"] = {}
	var claimed: Dictionary = profile["diff_milestones"]
	var diff_id := Difficulty.safe_id(String(state.get("difficulty_id")))
	var rank := Difficulty.IDS.find(diff_id)
	var mid_ok: bool = state.get("mid_boss_time") != null
	var fin_ok: bool = state.get("final_boss_time") != null
	var m1_ok: bool = int(state.get("score")) >= 1000000
	var newly: Array[Dictionary] = []
	# Higher difficulties also satisfy lower difficulties' Easy coin-ship voucher milestones if not yet claimed!
	for di in range(0, rank + 1):
		var d_key: String = Difficulty.IDS[di]
		if di < rank and d_key != "easy": continue
		for m: Dictionary in DIFF_MILESTONES.get(d_key, []):
			var mid := String(m.id)
			if bool(claimed.get(mid, false)): continue
			var kind := String(m.kind)
			var ok := (kind == "mid_boss" and mid_ok) or (kind == "final_boss" and fin_ok) or (kind == "score_1m" and m1_ok)
			if not ok: continue
			claimed[mid] = true
			var v_add := int(m.vouchers)
			var g_add := scale_gems(int(m.gems), pc_mode)
			var t_add := int(m.tickets)
			var v_conv := add_ship_vouchers(profile, v_add)
			profile["gems"] = int(profile.get("gems", 0)) + g_add
			profile["tickets"] = int(profile.get("tickets", 0)) + t_add
			var ship_unlock := String(m.ship)
			if ship_unlock != "" and Ships.by_id(ship_unlock).get("id", "") == ship_unlock:
				grant_ship(profile, ship_unlock)
			newly.append({"id": mid, "label": String(m.label), "reward_text": String(m.reward_text), "vouchers": v_add, "voucher_coins": int(v_conv.coins), "gems": g_add, "tickets": t_add, "ship": ship_unlock})
	return newly

static func is_voucher_eligible(ship_id: String) -> bool:
	var info := unlock_info(ship_id)
	return String(info.get("kind", "")) == "coin" and int(info.get("coins", 0)) == VOUCHER_SELL_COINS and bool(info.get("voucher_ok", true))

static func all_voucher_ships_owned(profile: Dictionary) -> bool:
	for sid: String in Ships.ids():
		if is_voucher_eligible(sid) and not is_unlocked(profile, sid, false):
			return false
	return true

## If all 1,500C coin ships are already owned, automatically sell any ship vouchers for 1,500 coins each!
static func auto_convert_excess_vouchers(profile: Dictionary) -> Dictionary:
	var v := int(profile.get("ship_vouchers", 0))
	if v <= 0 or not all_voucher_ships_owned(profile):
		return {"converted": 0, "coins": 0}
	var gain := v * VOUCHER_SELL_COINS
	profile["ship_vouchers"] = 0
	profile["coins"] = int(profile.get("coins", 0)) + gain
	return {"converted": v, "coins": gain}

static func add_ship_vouchers(profile: Dictionary, count: int) -> Dictionary:
	if count <= 0: return {"converted": 0, "coins": 0}
	profile["ship_vouchers"] = int(profile.get("ship_vouchers", 0)) + count
	return auto_convert_excess_vouchers(profile)

static func use_ship_voucher(profile: Dictionary, ship_id: String) -> Dictionary:
	var id := Ships.safe_id(ship_id)
	if is_unlocked(profile, id, false):
		return {"ok": false, "reason": "이미 보유 중인 기체입니다."}
	if not is_voucher_eligible(id):
		return {"ok": false, "reason": "코인 기체 구매권은 1,500 코인 기체에만 사용할 수 있습니다."}
	var v := int(profile.get("ship_vouchers", 0))
	if v <= 0:
		return {"ok": false, "reason": "코인 기체 구매권이 없습니다."}
	profile["ship_vouchers"] = v - 1
	grant_ship(profile, id)
	var conv := auto_convert_excess_vouchers(profile)
	return {"ok": true, "reason": "", "ship_id": id, "vouchers_left": int(profile.get("ship_vouchers", 0)), "auto_sold_coins": int(conv.coins)}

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
	auto_convert_excess_vouchers(profile)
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

static func has_pass(profile: Dictionary, pass_id: String) -> bool:
	var passes: Variant = profile.get("passes", {})
	return passes is Dictionary and bool((passes as Dictionary).get(pass_id, false))

static func run_coins(state: Variant, coin_bonus_pct: float = 0.0, double_coins_pass: bool = false) -> Dictionary:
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
	var pass_mult := 2.0 if double_coins_pass else 1.0
	var bonus_mult := (1.0 + maxf(0.0, coin_bonus_pct)) * pass_mult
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
