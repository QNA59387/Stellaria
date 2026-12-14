extends RefCounted
## P8-12 / P8-14 (Rework): Unified-economy Shop featuring:
## 1) Special Deals & Passes (Starter Pack, Ad-Free, 2x Coins, 3x Speed synced with Skill Tree, All Ships, 50% Ship Flash Deal)
##    — IAP on Mobile, 100% unlockable with Nether-Star Gems on PC!
## 2) Daily 6-slot Shop (date-seeded, guaranteed 50% off slot, ZERO duplicate full-price draw, dynamically cheaper tickets).
## 3) Exchange & Ticket Bundles (consistent 1★ = 15C base rate + bulk bonuses).
## 4) 5 UI Themes.

const Ships = preload("res://scripts/core/ships.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const BaseUpgrades = preload("res://scripts/meta/base_upgrades.gd")

const DAILY_SLOT_COUNT := 6
const DISCOUNTS := [15, 25, 35, 50] # Every daily slot is a real bargain (no 0% full-price duplicates!)

const SPECIAL_DEALS := [
	{
		"id": "starter_pack",
		"name": "초급자 스타터 패키지",
		"tag": "1회 한정 · 초특가",
		"gems": 250,
		"mobile_price": "₩1,990",
		"pc_visible": true,
		"once": true,
		"desc": "코인 +2,000 · 기본 강화 뽑기권 +6장 · 기체 경험치 2배 +5회 즉시 지급!",
	},
	{
		"id": "ad_free",
		"name": "광고 제거 패스",
		"tag": "영구 적용 (모바일 전용)",
		"gems": 0,
		"mobile_price": "₩4,900",
		"pc_visible": false,
		"once": true,
		"desc": "모바일 버전에서 무료 부활 및 일일 보상을 광고 시청 없이 즉시 수령합니다.",
	},
	{
		"id": "speed_3x",
		"name": "3배속 즉시 해금 패스",
		"tag": "영구 · 스킬트리 연동",
		"gems": 600,
		"mobile_price": "₩4,900",
		"pc_visible": true,
		"once": true,
		"desc": "전투 ×2 / ×3 배속 즉시 해금! 스킬 트리의 3배속 노드가 자동 구매 완료 판정됩니다.",
	},
	{
		"id": "double_coins",
		"name": "영구 코인 2배 패스",
		"tag": "영구 적용 · 모든 출격",
		"gems": 1000,
		"mobile_price": "₩7,900",
		"pc_visible": true,
		"once": true,
		"desc": "솔로·협동·대결 등 모든 출격의 코인 획득량이 영구적으로 2배가 됩니다.",
	},
	{
		"id": "all_ships",
		"name": "기체 전체 해금 패스",
		"tag": "1회 한정 · 올인원",
		"gems": 1300,
		"mobile_price": "₩9,900",
		"pc_visible": true,
		"once": true,
		"desc": "상점 구매 가능한 모든 코인·보석 기체를 즉시 영구 해금합니다. (업적·3번 칸 기체 제외)",
	},
]

const EXCHANGE_OFFERS := [
	{"id": "tkt_1", "kind": "ticket", "name": "기본 강화 뽑기권 ×1", "gems": 18, "amount": 1, "desc": "5×5 기본 강화 무작위 1회 무료 뽑기권"},
	{"id": "tkt_5", "kind": "ticket", "name": "기본 강화 뽑기권 ×5", "gems": 80, "amount": 5, "desc": "11% 할인 묶음 (장당 16★)"},
	{"id": "tkt_10", "kind": "ticket", "name": "기본 강화 뽑기권 ×10", "gems": 150, "amount": 10, "desc": "17% 할인 대용량 묶음 (장당 15★)"},
	{"id": "ex_s", "kind": "coins", "name": "코인 환전 (소)", "gems": 50, "amount": 750, "desc": "50★ 보석 → 750 코인 (기준 환율 1★=15C)"},
	{"id": "ex_m", "kind": "coins", "name": "코인 환전 (중)", "gems": 200, "amount": 3200, "desc": "200★ 보석 → 3,200 코인 (+7% 보너스)"},
	{"id": "ex_l", "kind": "coins", "name": "코인 환전 (대)", "gems": 500, "amount": 8500, "desc": "500★ 보석 → 8,500 코인 (+13% 보너스)"},
]

## Mobile IAP Gem Packs: starts at ₩990, Galaxy Vault at ₩9,900 (anchored ₩990 = 100★ with escalating bonus %).
const MOBILE_GEM_PACKS := [
	{"id": "gem_pack_1", "name": "별빛 보석 주머니", "krw": 990, "price_text": "₩990", "base_gems": 100, "bonus_gems": 0, "tag": "입문"},
	{"id": "gem_pack_2", "name": "성운 보석 꾸러미", "krw": 2900, "price_text": "₩2,900", "base_gems": 290, "bonus_gems": 30, "tag": "+10% 보너스"},
	{"id": "gem_pack_3", "name": "항성 보석 상자", "krw": 5900, "price_text": "₩5,900", "base_gems": 590, "bonus_gems": 120, "tag": "+20% 보너스"},
	{"id": "gem_pack_4", "name": "은하 보석 금고", "krw": 9900, "price_text": "₩9,900", "base_gems": 990, "bonus_gems": 310, "tag": "+31% 인기"},
	{"id": "gem_pack_5", "name": "초신성 보석 궤짝", "krw": 29900, "price_text": "₩29,900", "base_gems": 2990, "bonus_gems": 1210, "tag": "+40% 보너스"},
	{"id": "gem_pack_6", "name": "우주 제국 보석고", "krw": 59900, "price_text": "₩59,900", "base_gems": 5990, "bonus_gems": 3010, "tag": "+50% 최고 효율"},
]

static func mobile_gem_pack_total(pack: Dictionary) -> int:
	return int(pack.get("base_gems", 0)) + int(pack.get("bonus_gems", 0))

static func grant_mobile_gem_pack(profile: Dictionary, pack_id: String, pc_mode: bool = false) -> Dictionary:
	if pc_mode:
		return {"ok": false, "gems": 0, "reason": "모바일 인앱결제 전용 상품입니다. (PC에서는 무료 일일 보석·업적·시즌 패스로 획득)"}
	for pack: Dictionary in MOBILE_GEM_PACKS:
		if String(pack.id) == pack_id:
			var total := mobile_gem_pack_total(pack)
			profile["gems"] = int(profile.get("gems", 0)) + total
			return {"ok": true, "gems": total, "pack": pack, "reason": ""}
	return {"ok": false, "gems": 0, "reason": "알 수 없는 보석 상품입니다."}

const THEMES := [
	{"id": "cyber_violet", "name": "사이버 바이올렛", "gems": 0, "atmosphere": "", "tier_tag": "기본 테마", "desc": "깊은 성운 퍼플과 네온 바이올렛/시안 기본 테마.",
		"bg": Color("0d0b21"), "panel": Color("1a163d"), "accent": Color("b85cff"), "accent2": Color("40dfe8"), "text": Color("f0ecff")},
	{"id": "nebula_cyan", "name": "딥 네뷸라 시안", "gems": 150, "atmosphere": "", "tier_tag": "컬러 테마", "desc": "차가운 심우주 네이비와 순수 네온 시안 심플 컬러 테마.",
		"bg": Color("040a14"), "panel": Color("0e1e33"), "accent": Color("40dfe8"), "accent2": Color("6cf7c5"), "text": Color("eaf8ff")},
	{"id": "solar_gold", "name": "☀ 솔라 골드", "gems": 200, "atmosphere": "solar", "tier_tag": "특수 이펙트", "desc": "태양 코로나 광선과 위로 솟아오르는 황금빛 불티 이펙트 테마.",
		"bg": Color("110d1b"), "panel": Color("241b30"), "accent": Color("ffbe47"), "accent2": Color("ff7a45"), "text": Color("fff6e3")},
	{"id": "emerald_matrix", "name": "💻 에메랄드 매트릭스", "gems": 200, "atmosphere": "matrix", "tier_tag": "특수 이펙트", "desc": "화면 전체에 네온 디지털 코드 레인이 쏟아지는 사이버 해킹 테마.",
		"bg": Color("051210"), "panel": Color("0d2622"), "accent": Color("4dffa8"), "accent2": Color("38d9ff"), "text": Color("e6fff5")},
	{"id": "aurora_prism", "name": "🌌 오로라 프리즘", "gems": 220, "atmosphere": "aurora", "tier_tag": "특수 이펙트", "desc": "물결치는 극지방 오로라 빛줄기와 반짝이는 별빛 커튼 테마.",
		"bg": Color("07111e"), "panel": Color("112338"), "accent": Color("4dffb8"), "accent2": Color("b875ff"), "text": Color("ebfff8")},
	{"id": "arctic_frost", "name": "❄ 아크틱 프로스트", "gems": 220, "atmosphere": "frost", "tier_tag": "특수 이펙트", "desc": "회전하는 6각 눈결정(빙정)과 차가운 빙하 반사광이 감도는 테마.",
		"bg": Color("061221"), "panel": Color("10263f"), "accent": Color("7ce8ff"), "accent2": Color("d9f6ff"), "text": Color("f2fbff")},
	{"id": "sakura_drift", "name": "🌸 벚꽃 성운", "gems": 240, "atmosphere": "petals", "tier_tag": "특수 이펙트", "desc": "황혼빛 보라 하늘 위로 분홍 벚꽃 잎이 바람에 흩날리는 감성 테마.",
		"bg": Color("160c1c"), "panel": Color("2a1633"), "accent": Color("ff80b5"), "accent2": Color("ffd1e6"), "text": Color("fff2f8")},
	{"id": "crimson_void", "name": "🩸 크림슨 보이드", "gems": 250, "atmosphere": "crimson", "tier_tag": "특수 이펙트", "desc": "맥동하는 블러드문 링과 붉은 공허 파편이 피어오르는 다크 테마.",
		"bg": Color("12070c"), "panel": Color("26111b"), "accent": Color("ff4778"), "accent2": Color("ff9e5e"), "text": Color("ffebf0")},
	{"id": "obsidian_royal", "name": "👑 옵시디언 로열", "gems": 280, "atmosphere": "royal", "tier_tag": "하이엔드 장식", "desc": "아르데코 황금 모서리 프레임과 샴페인 골드 다이아 별가루가 흐르는 테마.",
		"bg": Color("09090d"), "panel": Color("17161e"), "accent": Color("f5cc70"), "accent2": Color("e2b3ff"), "text": Color("faf7ef")},
	{"id": "christmas_eve", "name": "🎄 크리스마스 이브", "gems": 280, "atmosphere": "snow", "tier_tag": "시즌 스페셜 · 전용 BGM", "desc": "함박눈·상단 크리스마스 전구 줄·눈 덮인 설원 실루엣·전용 크리스마스 BGM까지 바뀌는 축제 테마!",
		"bg": Color("091716"), "panel": Color("142b26"), "accent": Color("ff475a"), "accent2": Color("ffdf6b"), "text": Color("fff9ef")},
]

static func theme_by_id(id: String) -> Dictionary:
	for t: Dictionary in THEMES:
		if String(t.id) == id: return t
	return THEMES[0]

static func active_theme(profile: Dictionary) -> Dictionary:
	return theme_by_id(String(profile.get("active_theme", "cyber_violet")))

static func owns_theme(profile: Dictionary, theme_id: String) -> bool:
	var t := theme_by_id(theme_id)
	if int(t.gems) <= 0: return true
	var owned: Variant = profile.get("owned_themes", [])
	return owned is Array and String(t.id) in (owned as Array)

static func buy_or_equip_theme(profile: Dictionary, theme_id: String) -> Dictionary:
	var t := theme_by_id(theme_id)
	var id := String(t.id)
	if owns_theme(profile, id):
		profile["active_theme"] = id
		return {"ok": true, "equipped": true, "cost": 0, "reason": ""}
	var cost := int(t.gems)
	var gems := int(profile.get("gems", 0))
	if gems < cost:
		return {"ok": false, "equipped": false, "cost": cost, "reason": "보석이 부족합니다."}
	profile["gems"] = gems - cost
	var owned: Array = profile.get("owned_themes", ["cyber_violet"])
	if id not in owned: owned.append(id)
	profile["owned_themes"] = owned
	profile["active_theme"] = id
	return {"ok": true, "equipped": true, "cost": cost, "reason": ""}

static func special_deal_by_id(deal_id: String) -> Dictionary:
	for d: Dictionary in SPECIAL_DEALS:
		if String(d.id) == deal_id: return d
	return {}

static func buy_special_deal(profile: Dictionary, deal_id: String) -> Dictionary:
	var deal := special_deal_by_id(deal_id)
	if deal.is_empty():
		return {"ok": false, "reason": "알 수 없는 특가 상품입니다."}
	if bool(deal.once) and Economy.has_pass(profile, deal_id):
		return {"ok": false, "reason": "이미 보유 중인 상품입니다."}
	var cost := int(deal.gems)
	var gems := int(profile.get("gems", 0))
	if gems < cost:
		return {"ok": false, "reason": "보석이 부족합니다. (필요: %d★)" % cost}
	profile["gems"] = gems - cost
	if profile.get("passes") is not Dictionary: profile["passes"] = {}
	(profile["passes"] as Dictionary)[deal_id] = true
	if deal_id == "starter_pack":
		profile["coins"] = int(profile.get("coins", 0)) + 3000
		profile["tickets"] = int(profile.get("tickets", 0)) + 6
		var dr := Economy.sync_daily_rewards(profile)
		dr["xp_charges"] = int(dr.get("xp_charges", 0)) + 5
	elif deal_id == "all_ships":
		for sid: String in Ships.ids():
			var kind := String(Economy.unlock_info(sid).get("kind", ""))
			if kind == "coin" or kind == "gem":
				Economy.grant_ship(profile, sid)
	return {"ok": true, "reason": "", "deal": deal, "cost": cost}

static func buy_exchange(profile: Dictionary, offer_id: String) -> Dictionary:
	for off: Dictionary in EXCHANGE_OFFERS:
		if String(off.id) == offer_id:
			var cost := int(off.gems)
			var gems := int(profile.get("gems", 0))
			if gems < cost:
				return {"ok": false, "reason": "보석이 부족합니다."}
			profile["gems"] = gems - cost
			if String(off.kind) == "ticket":
				profile["tickets"] = int(profile.get("tickets", 0)) + int(off.amount)
			else:
				profile["coins"] = int(profile.get("coins", 0)) + int(off.amount)
			return {"ok": true, "reason": "", "offer": off, "cost": cost}
	return {"ok": false, "reason": "알 수 없는 상품입니다."}

## Featured Flash Ship Deal: GEM SHIPS ONLY! PC = 400★, Mobile = ₩1,990.
static func flash_ship_deal(profile: Dictionary, date_key: String = "") -> Dictionary:
	var day := date_key if date_key != "" else Economy.today_key()
	var unowned: Array[String] = []
	for sid: String in Ships.ids():
		if Economy.is_unlocked(profile, sid, false): continue
		var kind := String(Economy.unlock_info(sid).get("kind", ""))
		if kind == "gem": unowned.append(sid)
	if unowned.is_empty(): return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = _date_seed("stellaria-flash-" + day)
	var sid := unowned[rng.randi_range(0, unowned.size() - 1)]
	var info := Economy.unlock_info(sid)
	var ship := Ships.by_id(sid)
	var base_price := int(info.gems)
	return {
		"ship_id": sid,
		"name": String(ship.name),
		"role": String(ship.role),
		"currency": "gems",
		"base_price": base_price,
		"price": 400,
		"mobile_price": "₩1,990",
		"discount": int(round((1.0 - 400.0 / maxf(1.0, float(base_price))) * 100.0)),
	}

static func buy_flash_ship(profile: Dictionary, date_key: String = "") -> Dictionary:
	var deal := flash_ship_deal(profile, date_key)
	if deal.is_empty():
		return {"ok": false, "reason": "보석 기체를 모두 보유 중입니다."}
	var cost := int(deal.price)
	var gems := int(profile.get("gems", 0))
	if gems < cost:
		return {"ok": false, "reason": "보석이 부족합니다. (필요: %d★)" % cost}
	profile["gems"] = gems - cost
	Economy.grant_ship(profile, String(deal.ship_id))
	return {"ok": true, "reason": "", "cost": cost, "ship_id": String(deal.ship_id)}

static func _date_seed(date_key: String) -> int:
	var h := 2166136261
	for i in date_key.length():
		h = int((h ^ date_key.unicode_at(i)) * 16777619) & 0x7FFFFFFF
	return maxi(1, h)

static func sync_daily(profile: Dictionary, date_key: String = "") -> Dictionary:
	var day := date_key if date_key != "" else Economy.today_key()
	var ds: Variant = profile.get("daily_shop")
	if ds is not Dictionary or String((ds as Dictionary).get("date", "")) != day:
		ds = {"date": day, "bought": []}
		profile["daily_shop"] = ds
	return ds as Dictionary

## Generates 6 deterministic daily shop items for `date_key`.
## Every slot has a genuine discount (-15%..-50%, one guaranteed -50%), and tickets are ALWAYS cheaper than direct draw!
static func daily_items(profile: Dictionary, date_key: String = "") -> Array[Dictionary]:
	var day := date_key if date_key != "" else Economy.today_key()
	var ds := sync_daily(profile, day)
	var bought: Array = ds.get("bought", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = _date_seed("stellaria-shop-" + day)

	var unowned_buyable: Array[String] = []
	for id: String in Ships.ids():
		if Economy.is_unlocked(profile, id, false): continue
		var kind := String(Economy.unlock_info(id).get("kind", ""))
		if kind == "coin" or kind == "gem": unowned_buyable.append(id)

	var owned_ships := Economy.unlocked_list(profile)
	var half_slot := rng.randi_range(0, DAILY_SLOT_COUNT - 1)
	var items: Array[Dictionary] = []
	var cur_draw_cost := maxi(150, BaseUpgrades.random_coin_cost(profile))

	for slot in DAILY_SLOT_COUNT:
		var discount := 50 if slot == half_slot else int(DISCOUNTS[rng.randi_range(0, DISCOUNTS.size() - 2)])
		var item: Dictionary = {}
		if slot == 0 and not unowned_buyable.is_empty():
			var ship_id := unowned_buyable[rng.randi_range(0, unowned_buyable.size() - 1)]
			var info := Economy.unlock_info(ship_id)
			var ship := Ships.by_id(ship_id)
			var use_coins := String(info.kind) == "coin"
			var base_price := int(info.coins) if use_coins else int(info.gems)
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "ship", "ship_id": ship_id,
				"title": "%s 기체 해금" % String(ship.name),
				"desc": "즉시 해금 (%s · 정가 %d)" % [String(ship.role), base_price],
				"currency": "coins" if use_coins else "gems",
				"base_price": base_price, "price": price, "discount": discount,
			}
		elif slot == 1 or slot == 3:
			var ship_id := owned_ships[rng.randi_range(0, owned_ships.size() - 1)]
			var ship := Ships.by_id(ship_id)
			var xp_amt := 500 if slot == 1 else 1200
			var use_coins := slot == 1
			var base_price := 250 if use_coins else 45
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "ship_xp", "ship_id": ship_id, "amount": xp_amt,
				"title": "%s 경험치 +%d" % [String(ship.name), xp_amt],
				"desc": "선택 기체 경험치 즉시 획득",
				"currency": "coins" if use_coins else "gems",
				"base_price": base_price, "price": price, "discount": discount,
			}
		elif slot == 2:
			# Discounted coin ticket (ALWAYS strictly cheaper than direct draw_random coin cost!)
			var base_price := cur_draw_cost
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "ticket", "amount": 1,
				"title": "할인 뽑기권 ×1 (코인)",
				"desc": "현재 뽑기 비용(%dC) 대비 -%d%% 할인!" % [base_price, discount],
				"currency": "coins",
				"base_price": base_price, "price": price, "discount": discount,
			}
		elif slot == 4:
			var base_price := 18
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "ticket", "amount": 1,
				"title": "기본 강화 뽑기권 ×1",
				"desc": "5×5 기본 강화 무작위 1회 무료 뽑기권",
				"currency": "gems",
				"base_price": base_price, "price": price, "discount": discount,
			}
		else:
			var base_price := 48
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "ticket", "amount": 3,
				"title": "뽑기권 3장 번들",
				"desc": "기본 강화 뽑기권 3장 묶음 특가",
				"currency": "gems",
				"base_price": base_price, "price": price, "discount": discount,
			}
		item["bought"] = slot in bought
		items.append(item)
	return items

static func buy_daily(profile: Dictionary, slot: int, date_key: String = "", rng: RandomNumberGenerator = null) -> Dictionary:
	var day := date_key if date_key != "" else Economy.today_key()
	var items := daily_items(profile, day)
	if slot < 0 or slot >= items.size():
		return {"ok": false, "reason": "잘못된 상점 슬롯입니다."}
	var item: Dictionary = items[slot]
	if bool(item.bought):
		return {"ok": false, "reason": "이미 구매한 상품입니다."}
	var currency := String(item.currency)
	var price := int(item.price)
	var balance := int(profile.get(currency, 0))
	if balance < price:
		return {"ok": false, "reason": "코인이 부족합니다." if currency == "coins" else "보석이 부족합니다."}
	var kind := String(item.kind)
	var detail: Dictionary = {}
	if kind == "ship":
		if Economy.is_unlocked(profile, String(item.ship_id), false):
			return {"ok": false, "reason": "이미 보유 중인 기체입니다."}
		profile[currency] = balance - price
		Economy.grant_ship(profile, String(item.ship_id))
		detail = {"ship_id": String(item.ship_id)}
	elif kind == "ship_xp":
		profile[currency] = balance - price
		detail = MetaProgression.add_ship_xp(profile, String(item.ship_id), int(item.amount))
	elif kind == "ticket":
		profile[currency] = balance - price
		profile["tickets"] = int(profile.get("tickets", 0)) + int(item.amount)
		detail = {"tickets": int(item.amount)}
	var ds := sync_daily(profile, day)
	var bought: Array = ds.get("bought", [])
	if slot not in bought: bought.append(slot)
	ds["bought"] = bought
	return {"ok": true, "reason": "", "item": item, "detail": detail}
