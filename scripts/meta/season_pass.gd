extends RefCounted
## Season Pass (Season 1: 별빛의 서막): 20 Tiers with Free Track + Gem-Unlockable Premium Track.
## Earns Season XP from every run; rewards Coins, Nether-Star Gems, Base Upgrade Tickets,
## Coin-Ship Vouchers, and Exclusive Profile Cosmetics.

const SEASON_ID := "s1_starlight"
const SEASON_NAME := "시즌 1 · 별빛의 서막"
const MAX_TIER := 20
const XP_PER_TIER := 250
const PREMIUM_GEM_COST := 350

## 20 Tiers: each has free reward & premium reward {kind: coins|gems|tickets|voucher|name_style|card, amount|id, label}.
const TIERS := [
	{"tier": 1, "free": {"kind": "coins", "amount": 150, "label": "150 코인"}, "prem": {"kind": "gems", "amount": 40, "label": "40 보석 ★"}},
	{"tier": 2, "free": {"kind": "tickets", "amount": 1, "label": "뽑기권 ×1"}, "prem": {"kind": "coins", "amount": 400, "label": "400 코인"}},
	{"tier": 3, "free": {"kind": "gems", "amount": 20, "label": "20 보석 ★"}, "prem": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}},
	{"tier": 4, "free": {"kind": "coins", "amount": 200, "label": "200 코인"}, "prem": {"kind": "gems", "amount": 45, "label": "45 보석 ★"}},
	{"tier": 5, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "prem": {"kind": "card", "id": "card_gold", "label": "로열 골드 프로필 카드"}},
	{"tier": 6, "free": {"kind": "coins", "amount": 220, "label": "220 코인"}, "prem": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}},
	{"tier": 7, "free": {"kind": "gems", "amount": 25, "label": "25 보석 ★"}, "prem": {"kind": "coins", "amount": 550, "label": "550 코인"}},
	{"tier": 8, "free": {"kind": "tickets", "amount": 1, "label": "뽑기권 ×1"}, "prem": {"kind": "gems", "amount": 55, "label": "55 보석 ★"}},
	{"tier": 9, "free": {"kind": "coins", "amount": 260, "label": "260 코인"}, "prem": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}},
	{"tier": 10, "free": {"kind": "gems", "amount": 40, "label": "40 보석 ★"}, "prem": {"kind": "name_style", "id": "drive_neon", "label": "✦ 네온 펄스 드라이브"}},
	{"tier": 11, "free": {"kind": "coins", "amount": 280, "label": "280 코인"}, "prem": {"kind": "gems", "amount": 55, "label": "55 보석 ★"}},
	{"tier": 12, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "prem": {"kind": "coins", "amount": 650, "label": "650 코인"}},
	{"tier": 13, "free": {"kind": "gems", "amount": 30, "label": "30 보석 ★"}, "prem": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}},
	{"tier": 14, "free": {"kind": "coins", "amount": 320, "label": "320 코인"}, "prem": {"kind": "gems", "amount": 60, "label": "60 보석 ★"}},
	{"tier": 15, "free": {"kind": "tickets", "amount": 3, "label": "뽑기권 ×3"}, "prem": {"kind": "voucher", "amount": 1, "label": "코인 기체 무료 획득권 ×1"}},
	{"tier": 16, "free": {"kind": "coins", "amount": 360, "label": "360 코인"}, "prem": {"kind": "gems", "amount": 65, "label": "65 보석 ★"}},
	{"tier": 17, "free": {"kind": "gems", "amount": 35, "label": "35 보석 ★"}, "prem": {"kind": "tickets", "amount": 4, "label": "뽑기권 ×4"}},
	{"tier": 18, "free": {"kind": "tickets", "amount": 2, "label": "뽑기권 ×2"}, "prem": {"kind": "coins", "amount": 900, "label": "900 코인"}},
	{"tier": 19, "free": {"kind": "coins", "amount": 450, "label": "450 코인"}, "prem": {"kind": "gems", "amount": 80, "label": "80 보석 ★"}},
	{"tier": 20, "free": {"kind": "gems", "amount": 80, "label": "80 보석 ★"}, "prem": {"kind": "name_style", "id": "drive_aurora", "label": "✦ 오로라 프리즘 드라이브"}},
]

static func ensure(profile: Dictionary) -> Dictionary:
	var sp: Variant = profile.get("season_pass")
	if sp is not Dictionary or String((sp as Dictionary).get("season_id", "")) != SEASON_ID:
		sp = {"season_id": SEASON_ID, "xp": 0, "premium": false, "claimed_free": [], "claimed_prem": []}
		profile["season_pass"] = sp
	var d: Dictionary = sp
	if d.get("claimed_free") is not Array: d["claimed_free"] = []
	if d.get("claimed_prem") is not Array: d["claimed_prem"] = []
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

static func claim_tier(profile: Dictionary, tier: int, is_premium: bool) -> Dictionary:
	var d := ensure(profile)
	if tier < 1 or tier > MAX_TIER:
		return {"ok": false, "reason": "유효하지 않은 티어입니다."}
	if current_tier(profile) < tier:
		return {"ok": false, "reason": "티어 %d 달성 후 수령할 수 있습니다." % tier}
	if is_premium and not bool(d.get("premium", false)):
		return {"ok": false, "reason": "프리미엄 시즌 패스 해금이 필요합니다."}
	var key := "claimed_prem" if is_premium else "claimed_free"
	var claimed: Array = d[key]
	if tier in claimed:
		return {"ok": false, "reason": "이미 수령한 보상입니다."}
	var entry: Dictionary = TIERS[tier - 1]
	var rw: Dictionary = entry.prem if is_premium else entry.free
	_grant_reward(profile, rw)
	claimed.append(tier)
	return {"ok": true, "label": String(rw.label), "reason": ""}

static func unclaimed_count(profile: Dictionary) -> int:
	var d := ensure(profile)
	var cur := current_tier(profile)
	var prem := bool(d.get("premium", false))
	var cf: Array = d.claimed_free
	var cp: Array = d.claimed_prem
	var cnt := 0
	for t in range(1, cur + 1):
		if t not in cf: cnt += 1
		if prem and t not in cp: cnt += 1
	return cnt

static func claim_all(profile: Dictionary) -> int:
	var d := ensure(profile)
	var cur := current_tier(profile)
	var prem := bool(d.get("premium", false))
	var count := 0
	for t in range(1, cur + 1):
		if bool(claim_tier(profile, t, false).ok): count += 1
		if prem and bool(claim_tier(profile, t, true).ok): count += 1
	return count
