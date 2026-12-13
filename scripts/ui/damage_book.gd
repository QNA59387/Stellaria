extends RefCounted
## Reads RunState.damage_book for the pause panel (user request 2026-10-21): every source key gets its attribute and its card name,
## the cards are gathered under their attribute and sorted by damage. A card offered in several rarities is one entry (the key is its
## effect, which every rarity shares); cards of different names that raise the same effect are shown together ("궤도 위성 · 영원의 궤도").

const Synergy = preload("res://scripts/combat/synergy.gd")
const Ships = preload("res://scripts/core/ships.gd")

## The order of the groups when they deal the same damage, and the groups that are not card attributes.
const ORDER := ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력", "무속성", "궁극기"]
## Keys that no card carries.
const FIXED := {
	"main": ["무속성", "주포 사격"], "ram": ["무속성", "충돌"], "chain": ["전기", "연쇄 번개"],
	"buff_explosion": ["무속성", "폭발 버프"], "rebound": ["전기", "도탄"], "shrapnel": ["무속성", "파편탄"],
	"ice_shatter": ["빙결", "얼음 파쇄"], "perk_frost_parry": ["빙결", "빙결 반사탄"], "wall": ["무속성", "벽 충돌"],
	# The original ships' own perks whose damage belongs to an attribute (the names come from Synergy.all_perks).
	"perk_fire_field": ["화염", "불길 지대"], "perk_wildfire": ["화염", "들불"], "perk_phoenix": ["화염", "불사조"],
	"perk_chain_bolt": ["전기", "연쇄 번개탄"], "perk_discharge": ["전기", "비상 방전"],
	"perk_life_siphon": ["흡수", "생명 착취"],
	"rift_shower": ["무속성", "균열 유성우"], # the 유성우 rift's rocks also hit meteors (P6-03)
}

## [attribute, name] of a source key in this run.
static func describe(s: RefCounted, key: String) -> Array:
	if key == "ult":
		var ship: Dictionary = Ships.by_id(s.ship_id)
		return ["궁극기", String(ship.get("ultimate", {}).get("name", "궁극기"))]
	var names: Array[String] = []
	for card: Dictionary in s.pool + s.special_pool:
		if String(card.get("effect", "")) == key and int(s.owned.get(card.id, 0)) > 0 and not names.has(String(card.name)): names.append(String(card.name))
	if names.is_empty():
		for card: Dictionary in s.pool + s.special_pool:
			if String(card.get("effect", "")) == key and not names.has(String(card.name)):
				names.append(String(card.name))
				break
	for line: Dictionary in s.CardLines.LINES:
		if names.is_empty() and (String(line.id) == key or String(line.get("stat", "")) == key): names.append(String(line.name))
	for perk: Dictionary in Synergy.all_perks():
		if names.is_empty() and String(perk.id) == key: names.append(String(perk.name))
	var attr := "무속성"
	if FIXED.has(key):
		attr = String(FIXED[key][0])
		if names.is_empty(): names.append(String(FIXED[key][1]))
	elif Synergy.TAGS.has(key): attr = String(Synergy.TAGS[key][0])
	if names.is_empty(): names.append(key)
	return [attr, " · ".join(names)]

## The record grouped: [{attr, total, cards: [{name, amount}]}], groups and cards by damage, largest first. Only what dealt damage.
static func groups(s: RefCounted) -> Array:
	var by_attr := {}
	for key: String in s.damage_book:
		var amount := float(s.damage_book[key])
		if amount <= 0.0: continue
		var info := describe(s, key)
		var attr := String(info[0])
		if not by_attr.has(attr): by_attr[attr] = {"attr": attr, "total": 0.0, "cards": {}}
		var group: Dictionary = by_attr[attr]
		group.total = float(group.total) + amount
		group.cards[info[1]] = float(group.cards.get(info[1], 0.0)) + amount # same name, one entry
	var out: Array = []
	for attr: String in by_attr:
		var group: Dictionary = by_attr[attr]
		var cards: Array = []
		for name: String in group.cards: cards.append({"name": name, "amount": float(group.cards[name])})
		cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.amount) > float(b.amount))
		out.append({"attr": attr, "total": float(group.total), "cards": cards})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a.total), float(b.total)): return float(a.total) > float(b.total)
		return ORDER.find(String(a.attr)) < ORDER.find(String(b.attr)))
	return out

## Damage in a short form: 1,234 / 12.3K / 4.56M.
static func short(value: float) -> String:
	if value >= 1.0e6: return "%.2fM" % (value / 1.0e6)
	if value >= 1.0e4: return "%.1fK" % (value / 1.0e3)
	var text := str(int(round(value)))
	var out := ""
	for i in text.length():
		if i > 0 and (text.length() - i) % 3 == 0: out += ","
		out += text[i]
	return out

static func total(s: RefCounted) -> float:
	var sum := 0.0
	for key: String in s.damage_book: sum += float(s.damage_book[key])
	return sum
