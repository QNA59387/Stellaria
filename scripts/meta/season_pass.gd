extends RefCounted
## Season Pass (Season 1: 별빛의 서막) — Unified 50-Tier Free + Pro Pass System + Daily/Weekly Quests.
##  - 2 Tracks: Free (무료) + Pro Pass (👑 프로 패스, merged Premium+Pro).
##  - Pro Pass Unlock: 2,000 Gems OR Cash ₩14,900.
##    • Grants +10 instant tiers (2,500 XP) & permanent +50% Season Pass XP from runs & quests.
##    • Unlocks all 50 Pro Track rewards (exact 1,000★ Gems total + Chests + Vouchers + Exclusive Cosmetics).
##    • Unlocks high-value Pro-Exclusive Quests (2 Daily + 4 Weekly) alongside Standard Quests (4 Daily + 6 Weekly).

const Chests = preload("res://scripts/meta/chests.gd")
const Economy = preload("res://scripts/meta/economy.gd")

const SEASON_ID := "s1_starlight_50"
const SEASON_NAME := "시즌 1 · 별빛의 서막"
const CYCLE_DAYS := 30
const CYCLE_EPOCH_DAY := 20437 # 2026-12-15 anchor; season rewards & tiers auto-reset every 30 days!
const MAX_TIER := 50
const XP_PER_TIER := 250
const PRO_GEM_COST := 2000
const PRO_KRW_PRICE := 9900
const PRO_INSTANT_TIERS := 10
const PRO_XP_MULT := 1.5

## 50 Tiers: each has free and pro reward. Pro track gems across T1..T50 sum to EXACTLY 1,000★!
## Pro gems: T1(40)+T5(50)+T9(60)+T14(70)+T19(80)+T24(80)+T29(90)+T34(100)+T39(110)+T44(120)+T49(200) = 1,000★.
const TIERS := [
	{"tier": 1, "free": {"kind": "coins", "amount": 150, "label": "150 코인"}, "pro": {"kind": "gems", "amount": 40, "label": "40 보석 ★"}},
	{"tier": 2, "free": {"kind": "tickets", "amount": 1, "label": "뽑기권 ×1"}, "pro": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}},
	{"tier": 3, "free": {"kind": "gems", "amount": 15, "label": "15 보석 ★"}, "pro": {"kind": "coins", "amount": 600, "label": "600 코인"}},
	{"tier": 4, "free": {"kind": "coins", "amount": 180, "label": "180 코인"}, "pro": {"kind": "chest", "tier": 3, "label": "에픽 프로 상자"}},
	{"tier": 5, "free": {"kind": "tickets", "amount": 1, "label": "뽑기권 ×1"}, "pro": {"kind": "gems", "amount": 50, "label": "50 보석 ★"}},
	{"tier": 6, "free": {"kind": "coins", "amount": 200, "label": "200 코인"}, "pro": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}},
	{"tier": 7, "free": {"kind": "gems", "amount": 15, "label": "15 보석 ★"}, "pro": {"kind": "coins", "amount": 750, "label": "750 코인"}},
	{"tier": 8, "free": {"kind": "tickets", "amount": 1, "label": "뽑기권 ×1"}, "pro": {"kind": "chest", "tier": 3, "label": "에픽 프로 상자"}},
	{"tier": 9, "free": {"kind": "coins", "amount": 220, "label": "220 코인"}, "pro": {"kind": "gems", "amount": 60, "label": "60 보석 ★"}},
	{"tier": 10, "free": {"kind": "gems", "amount": 25, "label": "25 보석 ★"}, "pro": {"kind": "card", "id": "card_gold", "label": "로열 골드 프로필 카드"}},
	{"tier": 11, "free": {"kind": "coins", "amount": 240, "label": "240 코인"}, "pro": {"kind": "tickets", "amount": 4, "label": "뽑기권 ×4"}},
	{"tier": 12, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "pro": {"kind": "coins", "amount": 900, "label": "900 코인"}},
	{"tier": 13, "free": {"kind": "gems", "amount": 20, "label": "20 보석 ★"}, "pro": {"kind": "chest", "tier": 4, "label": "전설 프로 상자"}},
	{"tier": 14, "free": {"kind": "coins", "amount": 260, "label": "260 코인"}, "pro": {"kind": "gems", "amount": 70, "label": "70 보석 ★"}},
	{"tier": 15, "free": {"kind": "chest", "tier": 2, "label": "레어 보급 상자"}, "pro": {"kind": "voucher", "amount": 1, "label": "코인 기체 무료 획득권 ×1"}},
	{"tier": 16, "free": {"kind": "coins", "amount": 280, "label": "280 코인"}, "pro": {"kind": "tickets", "amount": 4, "label": "뽑기권 ×4"}},
	{"tier": 17, "free": {"kind": "gems", "amount": 20, "label": "20 보석 ★"}, "pro": {"kind": "coins", "amount": 1000, "label": "1,000 코인"}},
	{"tier": 18, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "pro": {"kind": "chest", "tier": 4, "label": "전설 프로 상자"}},
	{"tier": 19, "free": {"kind": "coins", "amount": 300, "label": "300 코인"}, "pro": {"kind": "gems", "amount": 80, "label": "80 보석 ★"}},
	{"tier": 20, "free": {"kind": "gems", "amount": 30, "label": "30 보석 ★"}, "pro": {"kind": "name_style", "id": "drive_neon", "label": "✦ 네온 펄스 드라이브"}},
	{"tier": 21, "free": {"kind": "coins", "amount": 320, "label": "320 코인"}, "pro": {"kind": "tickets", "amount": 5, "label": "뽑기권 ×5"}},
	{"tier": 22, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "pro": {"kind": "coins", "amount": 1150, "label": "1,150 코인"}},
	{"tier": 23, "free": {"kind": "gems", "amount": 25, "label": "25 보석 ★"}, "pro": {"kind": "tickets", "amount": 5, "label": "뽑기권 ×5"}},
	{"tier": 24, "free": {"kind": "coins", "amount": 340, "label": "340 코인"}, "pro": {"kind": "gems", "amount": 80, "label": "80 보석 ★"}},
	{"tier": 25, "free": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}, "pro": {"kind": "chest", "tier": 5, "label": "신화 프로 상자"}},
	{"tier": 26, "free": {"kind": "coins", "amount": 360, "label": "360 코인"}, "pro": {"kind": "coins", "amount": 1300, "label": "1,300 코인"}},
	{"tier": 27, "free": {"kind": "gems", "amount": 25, "label": "25 보석 ★"}, "pro": {"kind": "tickets", "amount": 5, "label": "뽑기권 ×5"}},
	{"tier": 28, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "pro": {"kind": "coins", "amount": 1400, "label": "1,400 코인"}},
	{"tier": 29, "free": {"kind": "coins", "amount": 380, "label": "380 코인"}, "pro": {"kind": "gems", "amount": 90, "label": "90 보석 ★"}},
	{"tier": 30, "free": {"kind": "chest", "tier": 3, "label": "에픽 보급 상자"}, "pro": {"kind": "card", "id": "card_pro_celestial", "label": "👑 셀레스티얼 프로 카드"}},
	{"tier": 31, "free": {"kind": "coins", "amount": 400, "label": "400 코인"}, "pro": {"kind": "tickets", "amount": 6, "label": "뽑기권 ×6"}},
	{"tier": 32, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "pro": {"kind": "coins", "amount": 1500, "label": "1,500 코인"}},
	{"tier": 33, "free": {"kind": "gems", "amount": 30, "label": "30 보석 ★"}, "pro": {"kind": "chest", "tier": 4, "label": "전설 프로 상자"}},
	{"tier": 34, "free": {"kind": "coins", "amount": 420, "label": "420 코인"}, "pro": {"kind": "gems", "amount": 100, "label": "100 보석 ★"}},
	{"tier": 35, "free": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}, "pro": {"kind": "voucher", "amount": 1, "label": "코인 기체 무료 획득권 ×1"}},
	{"tier": 36, "free": {"kind": "coins", "amount": 440, "label": "440 코인"}, "pro": {"kind": "tickets", "amount": 6, "label": "뽑기권 ×6"}},
	{"tier": 37, "free": {"kind": "gems", "amount": 30, "label": "30 보석 ★"}, "pro": {"kind": "coins", "amount": 1650, "label": "1,650 코인"}},
	{"tier": 38, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "pro": {"kind": "chest", "tier": 5, "label": "신화 프로 상자"}},
	{"tier": 39, "free": {"kind": "coins", "amount": 460, "label": "460 코인"}, "pro": {"kind": "gems", "amount": 110, "label": "110 보석 ★"}},
	{"tier": 40, "free": {"kind": "gems", "amount": 40, "label": "40 보석 ★"}, "pro": {"kind": "name_style", "id": "drive_aurora", "label": "✦ 오로라 프리즘 드라이브"}},
	{"tier": 41, "free": {"kind": "coins", "amount": 480, "label": "480 코인"}, "pro": {"kind": "tickets", "amount": 7, "label": "뽑기권 ×7"}},
	{"tier": 42, "free": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}, "pro": {"kind": "coins", "amount": 1800, "label": "1,800 코인"}},
	{"tier": 43, "free": {"kind": "gems", "amount": 35, "label": "35 보석 ★"}, "pro": {"kind": "tickets", "amount": 7, "label": "뽑기권 ×7"}},
	{"tier": 44, "free": {"kind": "coins", "amount": 500, "label": "500 코인"}, "pro": {"kind": "gems", "amount": 120, "label": "120 보석 ★"}},
	{"tier": 45, "free": {"kind": "chest", "tier": 4, "label": "전설 보급 상자"}, "pro": {"kind": "chest", "tier": 6, "label": "신성 프로 상자"}},
	{"tier": 46, "free": {"kind": "coins", "amount": 550, "label": "550 코인"}, "pro": {"kind": "coins", "amount": 2000, "label": "2,000 코인"}},
	{"tier": 47, "free": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}, "pro": {"kind": "tickets", "amount": 8, "label": "뽑기권 ×8"}},
	{"tier": 48, "free": {"kind": "coins", "amount": 600, "label": "600 코인"}, "pro": {"kind": "chest", "tier": 6, "label": "신성 프로 상자"}},
	{"tier": 49, "free": {"kind": "tickets", "amount": 4, "label": "뽑기권 ×4"}, "pro": {"kind": "gems", "amount": 200, "label": "200 보석 ★"}},
	{"tier": 50, "free": {"kind": "gems", "amount": 90, "label": "90 보석 ★"}, "pro": {"kind": "name_style", "id": "drive_pro_eclipse", "label": "👑 크라운 이클립스 드라이브"}},
]

## Daily Quests: 4 Standard + 2 High-Value Pro-Exclusive (effort-to-reward ratio is super generous!).
const DAILY_QUESTS := [
	{"id": "dq_runs_2", "scope": "daily", "pro": false, "name": "일일 출격", "desc": "전투 출격을 2회 완료하세요.", "stat": "runs", "target": 2, "xp": 120},
	{"id": "dq_kills_250", "scope": "daily", "pro": false, "name": "운석 소탕", "desc": "운석을 누적 250기 파괴하세요.", "stat": "kills", "target": 250, "xp": 130},
	{"id": "dq_mid_1", "scope": "daily", "pro": false, "name": "파쇄자 사냥", "desc": "중간 보스를 1회 처치하세요.", "stat": "mid_boss", "target": 1, "xp": 140},
	{"id": "dq_survive_5", "scope": "daily", "pro": false, "name": "우주 순찰", "desc": "누적 5분(300초) 동안 생존하세요.", "stat": "seconds", "target": 300, "xp": 130},
	{"id": "dq_pro_run_1", "scope": "daily", "pro": true, "name": "👑 [프로] 빠른 출격", "desc": "출격 1회만 완료해도 대량 패스 XP 지급!", "stat": "runs", "target": 1, "xp": 220},
	{"id": "dq_pro_kills_80", "scope": "daily", "pro": true, "name": "👑 [프로] 가벼운 사냥", "desc": "운석 80기만 파괴해도 대량 패스 XP 지급!", "stat": "kills", "target": 80, "xp": 240},
]

## Weekly Quests: 6 Standard + 4 High-Value Pro-Exclusive.
const WEEKLY_QUESTS := [
	{"id": "wq_runs_10", "scope": "weekly", "pro": false, "name": "주간 출격 임무", "desc": "전투 출격을 누적 10회 완료하세요.", "stat": "runs", "target": 10, "xp": 350},
	{"id": "wq_kills_2000", "scope": "weekly", "pro": false, "name": "성계 정화", "desc": "운석을 누적 2,000기 파괴하세요.", "stat": "kills", "target": 2000, "xp": 400},
	{"id": "wq_mid_5", "scope": "weekly", "pro": false, "name": "중간 보스 사냥꾼", "desc": "중간 보스를 누적 5회 처치하세요.", "stat": "mid_boss", "target": 5, "xp": 400},
	{"id": "wq_final_3", "scope": "weekly", "pro": false, "name": "최종 보스 토벌", "desc": "최종 보스를 누적 3회 처치하세요.", "stat": "final_boss", "target": 3, "xp": 450},
	{"id": "wq_score_300k", "scope": "weekly", "pro": false, "name": "고득점 기록", "desc": "단일 판 300,000점을 달성하세요.", "stat": "best_score", "target": 300000, "xp": 400},
	{"id": "wq_combo_200", "scope": "weekly", "pro": false, "name": "연쇄 달인", "desc": "단일 판 200콤보를 달성하세요.", "stat": "best_combo", "target": 200, "xp": 350},
	{"id": "wq_pro_runs_3", "scope": "weekly", "pro": true, "name": "👑 [프로] 주간 출격 보너스", "desc": "단 3회 출격으로 대량 주간 XP 획득!", "stat": "runs", "target": 3, "xp": 500},
	{"id": "wq_pro_kills_500", "scope": "weekly", "pro": true, "name": "👑 [프로] 정예 운석 정리", "desc": "운석 500기만 파괴해도 대량 주간 XP 획득!", "stat": "kills", "target": 500, "xp": 550},
	{"id": "wq_pro_boss_1", "scope": "weekly", "pro": true, "name": "👑 [프로] 보스 첫 격파", "desc": "중간 보스 1회만 처치해도 대량 주간 XP 획득!", "stat": "mid_boss", "target": 1, "xp": 550},
	{"id": "wq_pro_survive_10", "scope": "weekly", "pro": true, "name": "👑 [프로] 성간 항해", "desc": "누적 10분(600초)만 생존해도 대량 주간 XP 획득!", "stat": "seconds", "target": 600, "xp": 600},
]

static func _today_key(date_override: String = "") -> String:
	if date_override != "": return date_override
	return Time.get_date_string_from_system()

static func _week_key(week_override: String = "") -> String:
	if week_override != "": return week_override
	var dt := Time.get_date_dict_from_system()
	var y := int(dt.get("year", 2026))
	var m := int(dt.get("month", 1))
	var day := int(dt.get("day", 1))
	var doy := (m - 1) * 30 + day
	return "%04d-W%02d" % [y, int(doy / 7) + 1]

static func _unix_day(day_override: int = -1) -> int:
	if day_override >= 0: return day_override
	return int(Time.get_unix_time_from_system() / 86400.0)

## 1-based 30-day rolling season cycle number. Advances every 30 days and auto-resets pass rewards/tiers.
static func current_cycle(day_override: int = -1) -> int:
	var delta := _unix_day(day_override) - CYCLE_EPOCH_DAY
	return maxi(1, int(floor(float(delta) / float(CYCLE_DAYS))) + 1)

## Days remaining in the current 30-day season pass cycle (1..30).
static func days_remaining(day_override: int = -1) -> int:
	var delta := maxi(0, _unix_day(day_override) - CYCLE_EPOCH_DAY)
	return CYCLE_DAYS - (delta % CYCLE_DAYS)

static func ensure(profile: Dictionary, date_override: String = "", week_override: String = "", day_override: int = -1) -> Dictionary:
	var sp: Variant = profile.get("season_pass")
	var cyc := current_cycle(day_override)
	var migrated_pro := false
	var migrated_xp := 0
	if sp is Dictionary and String((sp as Dictionary).get("season_id", "")) != SEASON_ID:
		# Smoothly carry over existing Pro/Premium ownership and XP when upgrading to the unified 50-tier pass.
		migrated_pro = bool((sp as Dictionary).get("pro", false)) or bool((sp as Dictionary).get("premium", false))
		migrated_xp = int((sp as Dictionary).get("xp", 0))
		sp = null
	if sp is not Dictionary:
		sp = {
			"season_id": SEASON_ID,
			"cycle": cyc,
			"xp": migrated_xp,
			"pro": migrated_pro,
			"claimed_free": [],
			"claimed_pro": [],
			"daily_date": "",
			"daily_stats": {},
			"daily_claimed": [],
			"weekly_key": "",
			"weekly_stats": {},
			"weekly_claimed": [],
		}
		profile["season_pass"] = sp
	var d: Dictionary = sp
	# Automatic 30-day season cycle reset!
	if not d.has("cycle"): d["cycle"] = cyc
	if int(d.get("cycle", cyc)) != cyc:
		d["cycle"] = cyc
		d["xp"] = 0
		d["pro"] = false
		d["claimed_free"] = []
		d["claimed_pro"] = []
	if bool(d.get("premium", false)):
		d["pro"] = true
		d.erase("premium")
	if not d.has("pro"): d["pro"] = false
	if d.get("claimed_free") is not Array: d["claimed_free"] = []
	if d.get("claimed_pro") is not Array: d["claimed_pro"] = []
	var today := _today_key(date_override)
	if String(d.get("daily_date", "")) != today:
		d["daily_date"] = today
		d["daily_stats"] = {}
		d["daily_claimed"] = []
	var wk := _week_key(week_override)
	if String(d.get("weekly_key", "")) != wk:
		d["weekly_key"] = wk
		d["weekly_stats"] = {}
		d["weekly_claimed"] = []
	if d.get("daily_stats") is not Dictionary: d["daily_stats"] = {}
	if d.get("daily_claimed") is not Array: d["daily_claimed"] = []
	if d.get("weekly_stats") is not Dictionary: d["weekly_stats"] = {}
	if d.get("weekly_claimed") is not Array: d["weekly_claimed"] = []
	return d

static func is_pro(profile: Dictionary) -> bool:
	return bool(ensure(profile).get("pro", false))

static func current_tier(profile: Dictionary) -> int:
	var d := ensure(profile)
	return clampi(int(int(d.get("xp", 0)) / XP_PER_TIER), 0, MAX_TIER)

static func tier_progress_xp(profile: Dictionary) -> int:
	var d := ensure(profile)
	if current_tier(profile) >= MAX_TIER: return XP_PER_TIER
	return int(d.get("xp", 0)) % XP_PER_TIER

static func add_xp(profile: Dictionary, amount: int, apply_pro_bonus: bool = true) -> Dictionary:
	var d := ensure(profile)
	var before := current_tier(profile)
	var raw := maxi(0, amount)
	var mult := PRO_XP_MULT if (apply_pro_bonus and bool(d.get("pro", false))) else 1.0
	var gained := int(round(float(raw) * mult))
	d["xp"] = mini(MAX_TIER * XP_PER_TIER, int(d.get("xp", 0)) + gained)
	var after := current_tier(profile)
	return {"xp_gained": gained, "raw_xp": raw, "pro_bonus": mult > 1.0, "tier_before": before, "tier_after": after, "tiered_up": after - before}

## Unlock Pro Pass with 2,000 Gems (use_gems=true) OR Cash ₩14,900 (use_gems=false).
## Immediately grants +10 Tiers and enables permanent +50% Pass XP & Pro Quests!
static func unlock_pro(profile: Dictionary, use_gems: bool = true) -> Dictionary:
	var d := ensure(profile)
	if bool(d.get("pro", false)):
		return {"ok": false, "reason": "이미 프로 패스를 보유 중입니다."}
	var cost := 0
	if use_gems:
		cost = PRO_GEM_COST
		var gems := int(profile.get("gems", 0))
		if gems < cost:
			return {"ok": false, "reason": "보석이 부족합니다 (%d★ 필요)." % cost}
		profile["gems"] = gems - cost
	d["pro"] = true
	var skip := add_xp(profile, PRO_INSTANT_TIERS * XP_PER_TIER, false)
	return {"ok": true, "cost": cost, "krw": 0 if use_gems else PRO_KRW_PRICE, "tiered_up": int(skip.tiered_up), "reason": ""}

## Record combat run progress into both Daily & Weekly pass quests.
static func record_run_quests(profile: Dictionary, state: Variant, date_override: String = "", week_override: String = "") -> void:
	var d := ensure(profile, date_override, week_override)
	var kills := maxi(0, int(state.get("kills")))
	var secs := maxi(0, int(floorf(float(state.get("elapsed")))))
	var score := maxi(0, int(state.get("score")))
	var combo := maxi(0, int(state.get("max_combo")))
	var mid := 1 if state.get("mid_boss_time") != null else 0
	var fin := 1 if state.get("final_boss_time") != null else 0
	for key: String in ["daily_stats", "weekly_stats"]:
		var st: Dictionary = d[key]
		st["runs"] = int(st.get("runs", 0)) + 1
		st["kills"] = int(st.get("kills", 0)) + kills
		st["seconds"] = int(st.get("seconds", 0)) + secs
		st["mid_boss"] = int(st.get("mid_boss", 0)) + mid
		st["final_boss"] = int(st.get("final_boss", 0)) + fin
		st["best_score"] = maxi(int(st.get("best_score", 0)), score)
		st["best_combo"] = maxi(int(st.get("best_combo", 0)), combo)

static func _quest_by_id(qid: String) -> Dictionary:
	for q: Dictionary in DAILY_QUESTS:
		if String(q.id) == qid: return q
	for q: Dictionary in WEEKLY_QUESTS:
		if String(q.id) == qid: return q
	return {}

static func quest_progress(profile: Dictionary, q: Dictionary, date_override: String = "", week_override: String = "") -> int:
	var d := ensure(profile, date_override, week_override)
	var st: Dictionary = d.daily_stats if String(q.scope) == "daily" else d.weekly_stats
	return mini(int(q.target), int(st.get(String(q.stat), 0)))

static func quest_claimed(profile: Dictionary, q: Dictionary, date_override: String = "", week_override: String = "") -> bool:
	var d := ensure(profile, date_override, week_override)
	var arr: Array = d.daily_claimed if String(q.scope) == "daily" else d.weekly_claimed
	return String(q.id) in arr

static func quest_ready(profile: Dictionary, q: Dictionary, date_override: String = "", week_override: String = "") -> bool:
	if bool(q.pro) and not is_pro(profile): return false
	if quest_claimed(profile, q, date_override, week_override): return false
	return quest_progress(profile, q, date_override, week_override) >= int(q.target)

static func claim_quest(profile: Dictionary, qid: String, date_override: String = "", week_override: String = "") -> Dictionary:
	var d := ensure(profile, date_override, week_override)
	var q := _quest_by_id(qid)
	if q.is_empty():
		return {"ok": false, "reason": "알 수 없는 퀘스트입니다."}
	if bool(q.pro) and not bool(d.get("pro", false)):
		return {"ok": false, "reason": "프로 패스 해금이 필요합니다."}
	var arr: Array = d.daily_claimed if String(q.scope) == "daily" else d.weekly_claimed
	if qid in arr:
		return {"ok": false, "reason": "이미 수령한 퀘스트입니다."}
	if quest_progress(profile, q, date_override, week_override) < int(q.target):
		return {"ok": false, "reason": "퀘스트 목표를 아직 달성하지 못했습니다."}
	arr.append(qid)
	var prog := add_xp(profile, int(q.xp), true)
	return {"ok": true, "xp_gained": int(prog.xp_gained), "tiered_up": int(prog.tiered_up), "name": String(q.name), "reason": ""}

static func claim_all_quests(profile: Dictionary, date_override: String = "", week_override: String = "") -> Dictionary:
	var count := 0
	var total_xp := 0
	for q: Dictionary in DAILY_QUESTS + WEEKLY_QUESTS:
		if quest_ready(profile, q, date_override, week_override):
			var r := claim_quest(profile, String(q.id), date_override, week_override)
			if bool(r.ok):
				count += 1
				total_xp += int(r.xp_gained)
	return {"count": count, "xp_gained": total_xp}

static func unclaimed_quest_count(profile: Dictionary, date_override: String = "", week_override: String = "") -> int:
	var cnt := 0
	for q: Dictionary in DAILY_QUESTS + WEEKLY_QUESTS:
		if quest_ready(profile, q, date_override, week_override): cnt += 1
	return cnt

static func _grant_reward(profile: Dictionary, rw: Dictionary) -> void:
	var k := String(rw.kind)
	if k == "coins":
		profile["coins"] = int(profile.get("coins", 0)) + int(rw.amount)
	elif k == "gems":
		profile["gems"] = int(profile.get("gems", 0)) + int(rw.amount)
	elif k == "tickets":
		profile["tickets"] = int(profile.get("tickets", 0)) + int(rw.amount)
	elif k == "voucher":
		Economy.add_ship_vouchers(profile, int(rw.amount))
	elif k == "chest":
		Chests.enqueue(profile, [{"tier": int(rw.get("tier", 3)), "source": "시즌 패스", "name": String(rw.label)}])
	elif k == "name_style":
		var cos: Dictionary = profile.get("cosmetics", {})
		var owned: Array = cos.get("owned_name_styles", ["plain_white"])
		var sid := String(rw.id)
		if sid not in owned: owned.append(sid)
		cos["owned_name_styles"] = owned
		profile["cosmetics"] = cos
	elif k == "card":
		var cos: Dictionary = profile.get("cosmetics", {})
		var owned: Array = cos.get("owned_cards", ["card_default"])
		var cid := String(rw.id)
		if cid not in owned: owned.append(cid)
		cos["owned_cards"] = owned
		profile["cosmetics"] = cos

## Claim a tier reward on track: "free" | "pro".
static func claim_track(profile: Dictionary, tier: int, track: String) -> Dictionary:
	var d := ensure(profile)
	if tier < 1 or tier > MAX_TIER:
		return {"ok": false, "reason": "유효하지 않은 티어입니다."}
	if current_tier(profile) < tier:
		return {"ok": false, "reason": "티어 %d 달성 후 수령할 수 있습니다." % tier}
	var want_pro := (track == "pro" or track == "prem")
	if want_pro and not bool(d.get("pro", false)):
		return {"ok": false, "reason": "프로 패스 해금이 필요합니다."}
	var key := "claimed_pro" if want_pro else "claimed_free"
	var claimed: Array = d[key]
	if tier in claimed:
		return {"ok": false, "reason": "이미 수령한 보상입니다."}
	var entry: Dictionary = TIERS[tier - 1]
	var rw: Dictionary = entry.pro if want_pro else entry.free
	_grant_reward(profile, rw)
	claimed.append(tier)
	return {"ok": true, "label": String(rw.label), "reason": ""}

## Backwards-compatible wrapper for free / pro track claims.
static func claim_tier(profile: Dictionary, tier: int, is_pro_track: bool) -> Dictionary:
	return claim_track(profile, tier, "pro" if is_pro_track else "free")

static func unclaimed_reward_count(profile: Dictionary) -> int:
	var d := ensure(profile)
	var cur := current_tier(profile)
	var pro := bool(d.get("pro", false))
	var cf: Array = d.claimed_free
	var cpro: Array = d.claimed_pro
	var cnt := 0
	for t in range(1, cur + 1):
		if t not in cf: cnt += 1
		if pro and t not in cpro: cnt += 1
	return cnt

static func unclaimed_count(profile: Dictionary) -> int:
	return unclaimed_reward_count(profile) + unclaimed_quest_count(profile)

static func claim_all(profile: Dictionary) -> int:
	var d := ensure(profile)
	var cur := current_tier(profile)
	var pro := bool(d.get("pro", false))
	var count := 0
	for t in range(1, cur + 1):
		if bool(claim_track(profile, t, "free").ok): count += 1
		if pro and bool(claim_track(profile, t, "pro").ok): count += 1
	return count

static func total_pro_gems() -> int:
	var s := 0
	for entry: Dictionary in TIERS:
		if String(entry.pro.kind) == "gems": s += int(entry.pro.amount)
	return s
