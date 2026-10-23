extends RefCounted
## Card text as the player reads it (user request 2026-10-23): `{slow}` becomes the cold zone's slow with the cards held now, and key
## words (냉기 지대, 번개, 치명타, ...) get their own colours next to the gold numbers.

## Each key word and its colour; a word containing one is drawn in it.
const KEYWORDS := {
	"냉기": Color("8fe3ff"), "지대": Color("8fe3ff"), "번개": Color("c9a6ff"), "치명타": Color("ff7a7a"),
	"화상": Color("ff9a48"), "불": Color("ff9a48"), "불타는": Color("ff9a48"), "불타던": Color("ff9a48"),
	"관통": Color("7dffb0"), "보호막": Color("6fc8ff"), "체력": Color("7dff9c"), "폭발": Color("ffb35c"),
	"드론": Color("b8d4ff"), "위성": Color("b8d4ff"), "소환체": Color("b8d4ff"), "도탄": Color("7dffb0"),
	"부활": Color("fff1a0"), "무적": Color("fff1a0"), "보스": Color("ff8c8c"),
}

static func keyword_colour(word: String) -> Variant:
	for key: String in KEYWORDS:
		if word.begins_with(key): return KEYWORDS[key]
	return null

## The description with its live numbers filled in. `s` may be null (the codex outside a run): then the first pick is shown.
static func live(s: RefCounted, card: Dictionary) -> String:
	var text := String(card.get("description", ""))
	if not text.contains("{slow}"): return text
	var slow := 0.0
	var extra: float = 0.01 * float(s.stat("frost_slow")) if s != null else 0.0
	match String(card.get("effect", card.get("id", ""))):
		"freeze":
			var rank := mini(3, (int(s.stat("freeze")) if s != null else 0) + 1)
			slow = minf(0.9, minf(0.9, (0.30 + 0.12 * rank) * 1.30) + extra)
		_: slow = minf(0.9, 0.25 + extra)
	return text.replace("{slow}", "%d%%" % roundi(slow * 100.0))
