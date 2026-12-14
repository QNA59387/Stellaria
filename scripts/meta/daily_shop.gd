extends RefCounted
## P8-12 / P8-14: Daily 6-slot Shop (date-seeded, guaranteed 50% off slot, coin & gem items,
## discounted ships excluding achievement-only ships) + purchasable UI Themes.

const Ships = preload("res://scripts/core/ships.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const BaseUpgrades = preload("res://scripts/meta/base_upgrades.gd")

const DAILY_SLOT_COUNT := 6
const DISCOUNTS := [0, 15, 25, 35, 50]

## P8-14: Purchasable UI themes (applied across lobby & HUD).
const THEMES := [
	{"id": "cyber_violet", "name": "사이버 바이올렛", "gems": 0, "desc": "깊은 성운 퍼플과 네온 바이올렛/시안 기본 테마.",
		"bg": Color("0d0b21"), "panel": Color("1a163d"), "accent": Color("b85cff"), "accent2": Color("40dfe8"), "text": Color("f0ecff")},
	{"id": "nebula_cyan", "name": "딥 네뷸라 시안", "gems": 150, "desc": "차가운 심우주 네이비와 순수 네온 시안 테마.",
		"bg": Color("040a14"), "panel": Color("0e1e33"), "accent": Color("40dfe8"), "accent2": Color("6cf7c5"), "text": Color("eaf8ff")},
	{"id": "solar_gold", "name": "솔라 골드", "gems": 200, "desc": "항성 코어의 황금빛과 딥 인디고 테마.",
		"bg": Color("110d1b"), "panel": Color("241b30"), "accent": Color("ffbe47"), "accent2": Color("ff7a45"), "text": Color("fff6e3")},
	{"id": "crimson_void", "name": "크림슨 보이드", "gems": 250, "desc": "옵시디언 블랙과 강렬한 크림슨 네온 테마.",
		"bg": Color("12070c"), "panel": Color("26111b"), "accent": Color("ff4778"), "accent2": Color("ff9e5e"), "text": Color("ffebf0")},
	{"id": "emerald_matrix", "name": "에메랄드 매트릭스", "gems": 200, "desc": "해킹 데이터 스트림과 네온 에메랄드 테마.",
		"bg": Color("051210"), "panel": Color("0d2622"), "accent": Color("4dffa8"), "accent2": Color("38d9ff"), "text": Color("e6fff5")},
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

## Generates 6 deterministic daily shop items for `date_key`. Exactly one slot is guaranteed 50% off.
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
				"desc": "즉시 해금 (%s)" % String(ship.role),
				"currency": "coins" if use_coins else "gems",
				"base_price": base_price, "price": price, "discount": discount,
			}
		elif slot == 1 or slot == 3:
			var ship_id := owned_ships[rng.randi_range(0, owned_ships.size() - 1)]
			var ship := Ships.by_id(ship_id)
			var xp_amt := 450 if slot == 1 else 900
			var use_coins := slot == 1
			var base_price := 320 if use_coins else 80
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "ship_xp", "ship_id": ship_id, "amount": xp_amt,
				"title": "%s 경험치 +%d" % [String(ship.name), xp_amt],
				"desc": "선택 기체 경험치 즉시 획득",
				"currency": "coins" if use_coins else "gems",
				"base_price": base_price, "price": price, "discount": discount,
			}
		elif slot == 2:
			var base_price := maxi(30, BaseUpgrades.random_coin_cost(profile))
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "random_upgrade", "amount": 1,
				"title": "무작위 기본 강화 +1",
				"desc": "미완성 기본 성능 업그레이드 1종 무작위 강화",
				"currency": "coins",
				"base_price": base_price, "price": price, "discount": discount,
			}
		elif slot == 4:
			var base_price := 70
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "ticket", "amount": 1,
				"title": "기본 강화 뽑기권 ×1",
				"desc": "기본 강화 무작위 1회 무료 뽑기권",
				"currency": "gems",
				"base_price": base_price, "price": price, "discount": discount,
			}
		else:
			var base_price := 500
			var price := maxi(1, int(round(float(base_price) * (1.0 - float(discount) / 100.0))))
			item = {
				"slot": slot, "kind": "ticket", "amount": 1,
				"title": "코인 특가 뽑기권 ×1",
				"desc": "코인으로 구매하는 기본 강화 뽑기권",
				"currency": "coins",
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
	elif kind == "random_upgrade":
		if BaseUpgrades.eligible_ids(profile).is_empty():
			return {"ok": false, "reason": "모든 기본 강화가 최대 레벨입니다."}
		profile[currency] = balance - price
		var elig := BaseUpgrades.eligible_ids(profile)
		var pick := elig[rng.randi_range(0, elig.size() - 1) if rng != null else randi_range(0, elig.size() - 1)]
		var levels: Dictionary = profile.get("base_upgrades", {})
		levels[pick] = BaseUpgrades.level_of(profile, pick) + 1
		profile["base_upgrades"] = levels
		detail = {"upgrade_id": pick, "level": int(levels[pick])}
	elif kind == "ticket":
		profile[currency] = balance - price
		profile["tickets"] = int(profile.get("tickets", 0)) + int(item.amount)
		detail = {"tickets": int(item.amount)}
	var ds := sync_daily(profile, day)
	var bought: Array = ds.get("bought", [])
	if slot not in bought: bought.append(slot)
	ds["bought"] = bought
	return {"ok": true, "reason": "", "item": item, "detail": detail}
