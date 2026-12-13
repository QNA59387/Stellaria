extends RefCounted
## 글리치 (2026-10-28, user design in docs/ai/CLAUDE_FULL_HANDOFF_PROMPT_20261028.md section 11): an optional epic side system.
## Once the 글리치 회로 card is owned, about GLITCH_TARGET of the ordinary cards offered carry a glitch: the card's number is
## raised (+5..+40%, 60% of glitches) or lowered (-5..-30%, 40%). The glitch is rolled once when the card is offered and stored in
## the offered card itself (a copy), so preview, redraw, reroll of the other cards and the pick all see the same number.
## Only whole display units are used (12% -> 15%, never a hidden 12.4%), so a card whose number cannot move by a real 5..40 / 5..30
## percent in display units (ranks and counts such as 1 or 2) is not eligible: no glitch only on paper.
## Rework 2026-12-13 (user: "글리치 좀 개편해줘", the structure kept): glitches come four times as often (5% -> 20%, about one card in
## five), the upgrades are worth more (증폭기 +5% up to 40% in all, 상승 편향 +15%), and a lowered card is made up for: once one is
## picked, the glitches of the next offer that has any all rise (RunState.glitch_owed).

const Lines = preload("res://scripts/core/card_lines.gd")

const GLITCH_TARGET := 0.20 # long-run share of offered ordinary cards that carry a glitch (5% until the 2026-12-13 rework)
const UP_WEIGHT := 30.0
const DOWN_WEIGHT := 20.0 # 30 : 20 -> 60% up, 40% down
const UP_RANGE := Vector2(5.0, 40.0)
const DOWN_RANGE := Vector2(5.0, 30.0)

## The glitch family: one entry card and its upgrades, all 에픽 (tier 3). Their own numbers are never glitched.
## Upgrade values are start values chosen by Claude on the user's go-ahead (2026-10-28), to be tuned by play.
const CARDS := [
	{"id": "glitch_core", "name": "글리치 회로", "tier": 3, "effect": "glitch", "value": 1.0, "cap": 1, "glitch_family": true,
		"description": "카드 5장 중 1장꼴 글리치\n상승 60% · 하락 40%", "note": "하락을 고르면 다음은 상승"},
	{"id": "glitch_rate", "name": "글리치 증폭기", "tier": 3, "effect": "glitch_rate", "value": 0.05, "cap": 4, "glitch_family": true,
		"description": "글리치 등장 확률 +5%"},
	{"id": "glitch_up", "name": "상승 편향", "tier": 3, "effect": "glitch_up", "value": 0.15, "cap": 2, "glitch_family": true,
		"description": "글리치 상승 확률 +15%"},
	{"id": "glitch_floor", "name": "진폭 하한", "tier": 3, "effect": "glitch_floor", "value": 10.0, "cap": 2, "glitch_family": true,
		"description": "글리치 최소 변동 폭 +10%\n상승·감소 모두"},
]

static func is_family(card: Dictionary) -> bool:
	return bool(card.get("glitch_family", false))

## Family cards need the entry card first (the entry card itself only once).
static func allowed(stats: Dictionary, card: Dictionary) -> bool:
	if not is_family(card): return true
	if String(card.effect) == "glitch": return float(stats.get("glitch", 0.0)) <= 0.0
	return float(stats.get("glitch", 0.0)) > 0.0

## The share of offered cards that should carry a glitch now (0 before the entry card).
static func chance(s: RefCounted) -> float:
	if s.stat("glitch") <= 0.0: return 0.0
	return clampf(GLITCH_TARGET + s.stat("glitch_rate"), 0.0, 1.0)

static func up_chance(s: RefCounted) -> float:
	return clampf(UP_WEIGHT / (UP_WEIGHT + DOWN_WEIGHT) + s.stat("glitch_up"), 0.0, 1.0)

## A lowered glitch card was picked: the glitches of the next offer that has any all rise.
static func picked(s: RefCounted, card: Dictionary) -> void:
	if card.has("glitch") and not bool(Dictionary(card.glitch).get("up", true)): s.glitch_owed = true

## The percent ranges after 진폭 하한 (the minimum never passes the maximum).
static func ranges(s: RefCounted) -> Array[Vector2]:
	var floor_add: float = s.stat("glitch_floor")
	return [Vector2(minf(UP_RANGE.x + floor_add, UP_RANGE.y), UP_RANGE.y), Vector2(minf(DOWN_RANGE.x + floor_add, DOWN_RANGE.y), DOWN_RANGE.y)]

## How the card's number is shown: [units, scale, token] with value = units / scale, or [] when it is not a whole display number
## found in the description (then the card is not eligible).
static func _display(card: Dictionary) -> Array:
	var value := float(card.get("value", 0.0))
	if value <= 0.0: return []
	var text := String(card.get("description", ""))
	for scale: float in [1.0, 100.0]:
		var units := value * scale
		if absf(units - roundf(units)) > 0.0001: continue
		var token := "%d%s" % [roundi(units), "%" if scale == 100.0 else ""]
		if bool(card.get("line", false)): token = "%d%s" % [roundi(units), String(Lines.LINES.filter(func(l: Dictionary) -> bool: return String(l.id) == String(card.line_id))[0].unit)] if scale == 1.0 else ""
		if token != "" and text.contains("+" + token): return [roundi(units), scale, token]
	return []

## The whole display values a glitch of this polarity may give, honouring the range in real (shown) percent.
static func _choices(units: int, up: bool, span: Vector2) -> Array[int]:
	var result: Array[int] = []
	var low := float(units) * (1.0 + span.x / 100.0) if up else float(units) * (1.0 - span.y / 100.0)
	var high := float(units) * (1.0 + span.y / 100.0) if up else float(units) * (1.0 - span.x / 100.0)
	for n in range(ceili(low - 0.0001), floori(high + 0.0001) + 1):
		if n > 0 and n != units: result.append(n)
	return result

static func eligible(s: RefCounted, card: Dictionary) -> bool:
	if is_family(card) or card.has("glitch") or bool(card.get("special", false)): return false
	if String(card.get("line_id", "")) == "double_tap": return false # a staged line with its own wording
	var shown := _display(card)
	if shown.is_empty(): return false
	var spans := ranges(s)
	return not _choices(int(shown[0]), true, spans[0]).is_empty() and not _choices(int(shown[0]), false, spans[1]).is_empty() and _fits(s, card, int(shown[0]))

## A line card never passes its line's limit through a glitch.
static func _fits(s: RefCounted, card: Dictionary, _units: int) -> bool:
	if not bool(card.get("line", false)): return true
	for line: Dictionary in Lines.LINES:
		if String(line.id) == String(card.line_id):
			# A card already cut short by the limit has no room to rise.
			return float(card.value) >= float(line.values[int(card.line_index)]) - 0.0001
	return true

## Rolls the glitches of one offer in place: each eligible card is glitched with q = chance / E, where E is the eligible share of
## the offer, so on average `chance` of the offered cards carry one whatever mix of cards the offer has.
static func roll_offer(s: RefCounted, offer: Array[Dictionary]) -> void:
	var p := chance(s)
	if p <= 0.0 or offer.is_empty(): return
	var counted := 0
	var candidates: Array[int] = []
	for i in offer.size():
		if is_family(offer[i]): continue
		counted += 1
		if eligible(s, offer[i]): candidates.append(i)
	if candidates.is_empty(): return
	var q := clampf(p * float(counted) / float(candidates.size()), 0.0, 1.0)
	var owed: bool = s.glitch_owed
	var made := false
	for i: int in candidates:
		if s.rng.randf() < q:
			var glitched := make(s, offer[i], owed)
			made = made or glitched.has("glitch")
			offer[i] = glitched
	if made: s.glitch_owed = false # made up for

## A glitched copy of `card` (polarity once per card; the original pool card is never changed).
static func make(s: RefCounted, card: Dictionary, rise: bool = false) -> Dictionary:
	var shown := _display(card)
	if shown.is_empty(): return card
	var roll := float(s.rng.randf()) # rolled either way: the draws after it stay as they were
	var up: bool = rise or roll < up_chance(s)
	var spans := ranges(s)
	var options := _choices(int(shown[0]), up, spans[0] if up else spans[1])
	if options.is_empty(): return card
	var units: int = options[s.rng.randi_range(0, options.size() - 1)]
	var copy := card.duplicate(true)
	var old_value := float(card.value)
	var new_value := float(units) / float(shown[1])
	if bool(card.get("line", false)):
		for line: Dictionary in Lines.LINES:
			if String(line.id) == String(card.line_id):
				var current := float(s.stats.get(String(line.get("stat", line.id)), 0.0))
				new_value = minf(new_value, Lines.limit_of(line) - current)
				units = roundi(new_value * float(shown[1]))
				if units == int(shown[0]): return card
				var base := 200.0 if String(line.id) == "crit_dmg" else 0.0
				var unit := String(line.unit)
				copy.note = String(card.get("note", "")).replace("→ %s%s" % [Lines.number_text(base + current + old_value), unit], "→ %s%s" % [Lines.number_text(base + current + new_value), unit])
	var token := String(shown[2])
	var new_token := token.replace(str(int(shown[0])), str(units))
	copy.description = String(card.description).replace("+" + token, "+" + new_token)
	copy.value = new_value
	# "change": what the glitch really adds or takes in the card's own unit (10% -> 12% is "+2%"), shown before the percent (user 2026-10-29).
	var suffix := token.trim_prefix(str(int(shown[0])))
	copy.glitch = {"up": up, "pct": roundi((float(units) / float(shown[0]) - 1.0) * 100.0), "from": old_value, "change": "%+d%s" % [units - int(shown[0]), suffix]}
	return copy

## Two offered cards are the same card (a glitched copy is a different Dictionary).
static func same(a: Dictionary, b: Dictionary) -> bool:
	return String(a.get("id", "")) == String(b.get("id", ""))
