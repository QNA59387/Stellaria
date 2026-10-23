extends RefCounted
## Card text as the player reads it (user requests 2026-10-23): `{slow}` becomes the cold zone's slow with the cards held now, and the
## stat a card raises and its key words get their own colours next to the gold numbers. Two-word stats (최대 체력, 이동 속도, ...) are one
## unit: both words share the colour.

const HEALTH := Color("7dff9c")
const SHIELD := Color("6fc8ff")
const ATTACK := Color("ff9f7a")
const SPEED := Color("ffe17a")
const GROWTH := Color("c9f27a")
const ICE := Color("8fe3ff")
const SHOCK := Color("c9a6ff")
const FIRE := Color("ff9a48")
const CRIT := Color("ff7a7a")
const SUMMON := Color("b8d4ff")
const SPECIAL := Color("fff1a0")

const PHRASES := {
	"최대 체력": HEALTH, "초당 체력": HEALTH, "최대 보호막": SHIELD, "보호막 재충전": SHIELD, "이동 속도": SPEED, "공격 속도": SPEED,
	"탄환 속도": SPEED, "탄환 수": ATTACK, "초당 수리": HEALTH, "쉴드 충전": SHIELD, "경험치 획득량": GROWTH, "경험치 흡수": GROWTH, "카드 행운": GROWTH, "냉기 지대": ICE, "치명타 확률": CRIT,
	"치명타 피해": CRIT, "발사 탄": ATTACK, "탄 크기": ATTACK, "탄 피해": ATTACK, "보스 피해": ATTACK, "연쇄 피해": SHOCK, "소환체 피해": SUMMON,
	"화상 피해": FIRE, "회전 위성": SUMMON, "호위 드론": SUMMON, "추적 소환수": SUMMON,
}
const WORDS := {
	"공격력": ATTACK, "피해": ATTACK, "관통": Color("7dffb0"), "관통마다": Color("7dffb0"), "도탄": Color("7dffb0"), "폭발": Color("ffb35c"),
	"번개": SHOCK, "치명타": CRIT, "화상": FIRE, "불": FIRE, "불타는": FIRE, "불타던": FIRE, "보호막": SHIELD, "쉴드": SHIELD, "체력": HEALTH, "수리": HEALTH, "흡혈": HEALTH, "관통력": Color("7dffb0"), "회복": HEALTH,
	"드론": SUMMON, "위성": SUMMON, "소환체": SUMMON, "중력구": SUMMON, "부활": SPECIAL, "무적": SPECIAL, "보스": Color("ff8c8c"),
	"유성": FIRE, "광선": SPECIAL, "충격파": SPECIAL, "파편": ATTACK, "크기": ATTACK, "냉기": ICE, "감속": ICE, "느리게": ICE, "밀쳐냄": SPECIAL,
	"유도탄": SPECIAL, "따라감": SPECIAL,
}

static func _strip(word: String) -> String:
	var out := word
	for mark in [",", ".", "(", ")", ":", "·"]: out = out.replace(mark, "")
	return out

static func _word_colour(word: String) -> Variant:
	var bare := _strip(word)
	if WORDS.has(bare): return WORDS[bare]
	for key: String in WORDS:
		if bare.begins_with(key) and bare.length() <= key.length() + 2: return WORDS[key] # 체력이, 보호막이, 번개가 ...
	return null

## One colour (or null) per word: phrases first, then single words.
static func colours(words: PackedStringArray) -> Array:
	var out: Array = []
	out.resize(words.size())
	var i := 0
	while i < words.size():
		if i + 1 < words.size():
			var pair := _strip(words[i]) + " " + _strip(words[i + 1])
			var hit: Variant = null
			for phrase: String in PHRASES:
				if pair.begins_with(phrase): hit = PHRASES[phrase]; break
			if hit != null:
				out[i] = hit; out[i + 1] = hit
				i += 2
				continue
		out[i] = _word_colour(words[i])
		i += 1
	return out

static func keyword_colour(word: String) -> Variant:
	return _word_colour(word)

## The grey line under a stat card: where that stat stands now (2026-10-24), or the card's own note.
static func note(s: RefCounted, card: Dictionary) -> String:
	if String(card.get("note", "")) != "": return String(card.note)
	if s == null: return ""
	var pct := func(v: float) -> String: return "현재 +%d%%" % roundi(v * 100.0)
	match String(card.get("effect", "")):
		"damage": return pct.call(s.stat("damage"))
		"rate": return pct.call(s.stat("rate"))
		"speed": return pct.call(s.stat("speed"))
		"velocity": return pct.call(s.stat("velocity"))
		"xp": return pct.call(s.stat("xp"))
		"magnet": return pct.call(s.stat("magnet"))
		"crit": return "현재 %d%%" % roundi(minf(0.8, 0.05 + s.stat("crit")) * 100.0)
		"crit_dmg": return "현재 %d%%" % roundi(200.0 + s.stat("crit_dmg"))
		"fire_power": return "현재 화상 +%d%%" % roundi((s.Synergy.burn_scale(s) - 1.0) * 100.0)
		"hp": return "현재 %d" % roundi(float(s.max_hp))
		"shield": return "현재 %d" % roundi(s.stat("shield"))
		"regen": return "현재 초당 %s" % ("%.1f" % s.hp_regen_rate())
		"buff_drop": return "현재 %s%%" % ("%.1f" % ((0.01 + s.stat("buff_drop")) * 100.0))
	return ""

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
