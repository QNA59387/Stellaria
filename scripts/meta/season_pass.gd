extends RefCounted
## Season Pass (Season 1: 별빛의 서막): 20 Tiers with 3 Tracks:
##  1. Free Track (무료)
##  2. Premium Track (✦ 프리미엄 — 350 Gems)
##  3. Pro Season Pass Track (👑 프로 — Paid Mobile ₩14,900 / PC 900 Gems; auto-unlocks Premium + +5 Tier Skip + Pro Rewards)

const Chests = preload("res://scripts/meta/chests.gd")

const SEASON_ID := "s1_starlight"
const SEASON_NAME := "시즌 1 · 별빛의 서막"
const MAX_TIER := 20
const XP_PER_TIER := 250
const PREMIUM_GEM_COST := 350
const PRO_GEM_COST := 900
const PRO_KRW_PRICE := 14900
const PRO_INSTANT_TIERS := 5

## 20 Tiers: each has free, prem, and pro reward {kind: coins|gems|tickets|voucher|chest|name_style|card, amount|id|tier, label}.
const TIERS := [
	{"tier": 1, "free": {"kind": "coins", "amount": 150, "label": "150 코인"}, "prem": {"kind": "gems", "amount": 40, "label": "40 보석 ★"}, "pro": {"kind": "gems", "amount": 120, "label": "120 보석 ★"}},
	{"tier": 2, "free": {"kind": "tickets", "amount": 1, "label": "뽑기권 ×1"}, "prem": {"kind": "coins", "amount": 400, "label": "400 코인"}, "pro": {"kind": "tickets", "amount": 4, "label": "뽑기권 ×4"}},
	{"tier": 3, "free": {"kind": "gems", "amount": 20, "label": "20 보석 ★"}, "prem": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "pro": {"kind": "coins", "amount": 1000, "label": "1,000 코인"}},
	{"tier": 4, "free": {"kind": "coins", "amount": 200, "label": "200 코인"}, "prem": {"kind": "gems", "amount": 45, "label": "45 보석 ★"}, "pro": {"kind": "chest", "tier": 3, "label": "에픽 프로 상자"}},
	{"tier": 5, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "prem": {"kind": "card", "id": "card_gold", "label": "로열 골드 프로필 카드"}, "pro": {"kind": "gems", "amount": 150, "label": "150 보석 ★"}},
	{"tier": 6, "free": {"kind": "coins", "amount": 220, "label": "220 코인"}, "prem": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "pro": {"kind": "tickets", "amount": 5, "label": "뽑기권 ×5"}},
	{"tier": 7, "free": {"kind": "gems", "amount": 25, "label": "25 보석 ★"}, "prem": {"kind": "coins", "amount": 550, "label": "550 코인"}, "pro": {"kind": "coins", "amount": 1400, "label": "1,400 코인"}},
	{"tier": 8, "free": {"kind": "tickets", "amount": 1, "label": "뽑기권 ×1"}, "prem": {"kind": "gems", "amount": 55, "label": "55 보석 ★"}, "pro": {"kind": "chest", "tier": 4, "label": "전설 프로 상자"}},
	{"tier": 9, "free": {"kind": "coins", "amount": 260, "label": "260 코인"}, "prem": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}, "pro": {"kind": "gems", "amount": 180, "label": "180 보석 ★"}},
	{"tier": 10, "free": {"kind": "gems", "amount": 40, "label": "40 보석 ★"}, "prem": {"kind": "name_style", "id": "drive_neon", "label": "✦ 네온 펄스 드라이브"}, "pro": {"kind": "card", "id": "card_pro_celestial", "label": "👑 셀레스티얼 프로 카드"}},
	{"tier": 11, "free": {"kind": "coins", "amount": 280, "label": "280 코인"}, "prem": {"kind": "gems", "amount": 55, "label": "55 보석 ★"}, "pro": {"kind": "tickets", "amount": 6, "label": "뽑기권 ×6"}},
	{"tier": 12, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "prem": {"kind": "coins", "amount": 650, "label": "650 코인"}, "pro": {"kind": "coins", "amount": 1800, "label": "1,800 코인"}},
	{"tier": 13, "free": {"kind": "gems", "amount": 30, "label": "30 보석 ★"}, "prem": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}, "pro": {"kind": "chest", "tier": 4, "label": "전설 프로 상자"}},
	{"tier": 14, "free": {"kind": "coins", "amount": 320, "label": "320 코인"}, "prem": {"kind": "gems", "amount": 60, "label": "60 보석 ★"}, "pro": {"kind": "gems", "amount": 200, "label": "200 보석 ★"}},
	{"tier": 15, "free": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}, "prem": {"kind": "voucher", "amount": 1, "label": "코인 기체 무료 획득권 ×1"}, "pro": {"kind": "voucher", "amount": 2, "label": "코인 기체 무료 획득권 ×2"}},
	{"tier": 16, "free": {"kind": "coins", "amount": 360, "label": "360 코인"}, "prem": {"kind": "gems", "amount": 65, "label": "65 보석 ★"}, "pro": {"kind": "chest", "tier": 5, "label": "신화 프로 상자"}},
	{"tier": 17, "free": {"kind": "gems", "amount": 35, "label": "35 보석 ★"}, "prem": {"kind": "tickets", "amount": 4, "label": "뽑기권 ×4"}, "pro": {"kind": "tickets", "amount": 8, "label": "뽑기권 ×8"}},
	{"tier": 18, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "prem": {"kind": "coins", "amount": 900, "label": "900 코인"}, "pro": {"kind": "coins", "amount": 2500, "label": "2,500 코인"}},
	{"tier": 19, "free": {"kind": "coins", "amount": 450, "label": "450 코인"}, "prem": {"kind": "gems", "amount": 80, "label": "80 보석 ★"}, "pro": {"kind": "chest", "tier": 6, "label": "신성 프로 상자"}},
	{"tier": 20, "free": {"kind": "gems", "amount": 80, "label": "80 보석 ★"}, "prem": {"kind": "name_style", "id": "drive_aurora", "label": "✦ 오로라 프리즘 드라이브"}, "pro": {"kind": "name_style", "id": "drive_pro_eclipse", "label": "👑 크라운 이클립스 드라이브"}},
]

static func ensure(profile: Dictionary) -> Dictionary:
	var sp: Variant = profile.get("season_pass")
	if sp is not Dictionary or String((sp as Dictionary).get("season_id", "")) != SEASON_ID:
		sp = {"season_id": SEASON_ID, "xp": 0, "premium": false, "pro": false, "claimed_free": [], "claimed_prem": [], "claimed_pro": []}
		profile["season_pass"] = sp
	var d: Dictionary = sp
	if not d.has("pro"): d["pro"] = false
	if d.get("claimed_free") is not Array: d["claimed_free"] = []
	if d.get("claimed_prem") is not Array: d["claimed_prem"] = []
	if d.get("claimed_pro") is not Array: d["claimed_pro"] = []
	return d

static func current_tier(profile: Dictionary) -> int:
	var d := ensure(profile)
	return clampi(int(int(d.get("xp", 0)) / XP_PER_TIER), 0, MAX_TIER)

static func tier_progress_xp(profile: Dictionary) -> int:
	var d := ensure(profile)
	if current_tier(profile) >= MAX_TIER: return XP_PER_TIER
	return int(d.get("xp", 0)) % XP_PER_TIER

static func add_xp(profile: Dictionary, amount: int) -> Dictionary:
	var d := ensure(profile)
	var before := current_tier(profile)
	d["xp"] = mini(MAX_TIER * XP_PER_TIER, int(d.get("xp", 0)) + maxi(0, amount))
	var after := current_tier(profile)
	return {"xp_gained": maxi(0, amount), "tier_before": before, "tier_after": after, "tiered_up": after - before}

static func unlock_premium(profile: Dictionary) -> Dictionary:
	var d := ensure(profile)
	if bool(d.get("premium", false)):
		return {"ok": false, "reason": "이미 프리미엄 시즌 패스를 보유 중입니다."}
	var gems := int(profile.get("gems", 0))
	if gems < PREMIUM_GEM_COST:
		return {"ok": false, "reason": "보석이 부족합니다 (%d★ 필요)." % PREMIUM_GEM_COST}
	profile["gems"] = gems - PREMIUM_GEM_COST
	d["premium"] = true
	return {"ok": true, "cost": PREMIUM_GEM_COST, "reason": ""}

## Pro Season Pass: Paid cash on mobile (₩14,900) or Gems on PC (900★; 550★ upgrade if Premium already owned).
## Automatically unlocks Premium track AND grants +5 instant Season Tiers!
static func pro_gem_cost_for(profile: Dictionary) -> int:
	var d := ensure(profile)
	return (PRO_GEM_COST - PREMIUM_GEM_COST) if bool(d.get("premium", false)) else PRO_GEM_COST

static func unlock_pro(profile: Dictionary, pc_mode: bool = true) -> Dictionary:
	var d := ensure(profile)
	if bool(d.get("pro", false)):
		return {"ok": false, "reason": "이미 프로 시즌 패스를 보유 중입니다."}
	var cost := 0
	if pc_mode:
		cost = pro_gem_cost_for(profile)
		var gems := int(profile.get("gems", 0))
		if gems < cost:
			return {"ok": false, "reason": "보석이 부족합니다 (%d★ 필요)." % cost}
		profile["gems"] = gems - cost
	d["premium"] = true
	d["pro"] = true
	var skip := add_xp(profile, PRO_INSTANT_TIERS * XP_PER_TIER)
	return {"ok": true, "cost": cost, "krw": 0 if pc_mode else PRO_KRW_PRICE, "tiered_up": int(skip.tiered_up), "reason": ""}

static func _grant_reward(profile: Dictionary, rw: Dictionary) -> void:
	var k := String(rw.kind)
	if k == "coins":
		profile["coins"] = int(profile.get("coins", 0)) + int(rw.amount)
	elif k == "gems":
		profile["gems"] = int(profile.get("gems", 0)) + int(rw.amount)
	elif k == "tickets":
		profile["tickets"] = int(profile.get("tickets", 0)) + int(rw.amount)
	elif k == "voucher":
		profile["ship_vouchers"] = int(profile.get("ship_vouchers", 0)) + int(rw.amount)
	elif k == "chest":
		Chests.enqueue(profile, [{"tier": int(rw.get("tier", 3)), "source": "프로 시즌 패스", "name": String(rw.label)}])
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

## Claim a reward on track: "free" | "prem" | "pro".
static func claim_track(profile: Dictionary, tier: int, track: String) -> Dictionary:
	var d := ensure(profile)
	if tier < 1 or tier > MAX_TIER:
		return {"ok": false, "reason": "유효하지 않은 티어입니다."}
	if current_tier(profile) < tier:
		return {"ok": false, "reason": "티어 %d 달성 후 수령할 수 있습니다." % tier}
	if track == "prem" and not bool(d.get("premium", false)):
		return {"ok": false, "reason": "프리미엄 시즌 패스 해금이 필요합니다."}
	if track == "pro" and not bool(d.get("pro", false)):
		return {"ok": false, "reason": "프로 시즌 패스 해금이 필요합니다."}
	var key := "claimed_pro" if track == "pro" else ("claimed_prem" if track == "prem" else "claimed_free")
	var claimed: Array = d[key]
	if tier in claimed:
		return {"ok": false, "reason": "이미 수령한 보상입니다."}
	var entry: Dictionary = TIERS[tier - 1]
	var rw: Dictionary = entry.pro if track == "pro" else (entry.prem if track == "prem" else entry.free)
	_grant_reward(profile, rw)
	claimed.append(tier)
	return {"ok": true, "label": String(rw.label), "reason": ""}

## Backwards-compatible wrapper for free / premium track claims.
static func claim_tier(profile: Dictionary, tier: int, is_premium: bool) -> Dictionary:
	return claim_track(profile, tier, "prem" if is_premium else "free")

static func unclaimed_count(profile: Dictionary) -> int:
	var d := ensure(profile)
	var cur := current_tier(profile)
	var prem := bool(d.get("premium", false))
	var pro := bool(d.get("pro", false))
	var cf: Array = d.claimed_free
	var cp: Array = d.claimed_prem
	var cpro: Array = d.claimed_pro
	var cnt := 0
	for t in range(1, cur + 1):
		if t not in cf: cnt += 1
		if prem and t not in cp: cnt += 1
		if pro and t not in cpro: cnt += 1
	return cnt

static func claim_all(profile: Dictionary) -> int:
	var d := ensure(profile)
	var cur := current_tier(profile)
	var prem := bool(d.get("premium", false))
	var pro := bool(d.get("pro", false))
	var count := 0
	for t in range(1, cur + 1):
		if bool(claim_track(profile, t, "free").ok): count += 1
		if prem and bool(claim_track(profile, t, "prem").ok): count += 1
		if pro and bool(claim_track(profile, t, "pro").ok): count += 1
	return count
