extends RefCounted
## Card text as the player reads it (user requests 2026-10-23/24): `{slow}` becomes the cold zone's slow with the cards held now, and the
## stat a card raises and its key words get their own colours. Gold is for numbers only, so no key word is yellow; the hues are kept far
## apart (speeds, health and shield in particular). Two-word stats (최대 체력, 이동 속도, ...) are one unit in one colour.

const ATTACK := Color("ff9447")   # orange
const RATE := Color("ff8fd0")     # pink
const VELOCITY := Color("2fe0b8") # teal
const MOVE := Color("c4f04a")     # lime
const HEALTH := Color("3fd95f")   # green
const SHIELD := Color("4d8dff")   # blue
const CRIT := Color("ff4fd8")     # magenta
const FIRE := Color("ff4a3d")     # red
const POISON := Color("6bff4d")   # toxic green
const ICE := Color("6cc6ff")      # frost blue (2026-10-29 user: 빙결 reads blue; was a pale ice that looked white)
const SHOCK := Color("9f7bff")    # violet
const SUMMON := Color("36b6ff")   # azure
const GROWTH := Color("a6b8ff")   # periwinkle: experience, luck, drops
const SPECIAL := Color("f0a0ff")  # orchid: special mechanics (부활, 무적, 반중력, 유도, 해킹, 글리치); was white (2026-10-29 user)
const FOCUS := Color("55e6ff")    # cyan: ship focus/lock-on mechanics
const EXECUTE := Color("ff5a6e")  # 처형 words (2026-10-29: its words and numbers were the same gold)
const MYTHIC := Color("ff3f6c")   # [신화]
const DIVINE := Color("6ff6ff")   # [신성]
const LOCKED := Color("8a8f9c")   # an unlock line (쌍열 포신 잠금 해제)

const PHRASES := {
	"최대 체력": HEALTH, "초당 체력": HEALTH, "초당 수리": HEALTH, "체력 회복": HEALTH, "최대 보호막": SHIELD, "보호막 재충전": SHIELD,
	"쉴드 충전": SHIELD, "이동 속도": MOVE, "공격 속도": RATE, "탄환 속도": VELOCITY, "탄환 수": ATTACK, "발사 탄": ATTACK,
	"탄 크기": ATTACK, "탄 피해": ATTACK, "보스 피해": ATTACK, "경험치 획득량": GROWTH, "경험치 흡수": GROWTH, "카드 행운": GROWTH,
	"버프 드롭": GROWTH, "카드 다시": GROWTH, "냉기 지대": ICE, "치명타 확률": CRIT, "치명타 피해": CRIT, "번개 연쇄": SHOCK,
	"화상 피해": FIRE, "회전 위성": SUMMON, "호위 드론": SUMMON, "추적 소환수": SUMMON, "소환체 피해": SUMMON, "적 탄": SHIELD,
	"처형 기준": EXECUTE, "추가 탄환": ATTACK, "쌍열 포신": LOCKED, "잠금 해제": LOCKED, "운석 속도": ICE, "직선 광선": SPECIAL,
	"광역 피해": ATTACK, "잃은 체력": HEALTH, "체력 비례": HEALTH, "체력 높은 운석에게": ATTACK,
}
const WORDS := {
	"해킹": SPECIAL, "글리치": SPECIAL, "중력": SPECIAL, "어둠": SPECIAL, "빛": FOCUS, "독": POISON, "맹독": POISON, "표식": FOCUS, "스턴": SHOCK, "감속량": ICE, "재충전": SHIELD, "소환수": SUMMON, "새로고침": GROWTH, "선택지": GROWTH, "등급": GROWTH, "콤보": FOCUS, "점수": GROWTH, "연속": FOCUS, "후속": ATTACK, "수집": GROWTH, "재생": HEALTH, "궁극기": FOCUS, "공격력": ATTACK, "피해": ATTACK, "관통": ATTACK, "관통마다": ATTACK, "도탄": SHOCK, "폭발": ATTACK, "파편": ATTACK, "크기": ATTACK,
	"번개": SHOCK, "치명타": CRIT, "화상": FIRE, "불": FIRE, "불타는": FIRE, "불타던": FIRE, "유성": FIRE,
	"보호막": SHIELD, "보호막이": SHIELD, "쉴드": SHIELD, "체력": HEALTH, "회복": HEALTH, "수리": HEALTH, "흡혈": HEALTH,
	"드론": SUMMON, "위성": SUMMON, "소환체": SUMMON, "중력구": SUMMON, "냉기": ICE, "느리게": ICE, "감속": ICE,
	"부활": SPECIAL, "무적": SPECIAL, "충격파": SPECIAL, "광선": SPECIAL, "유도탄": SPECIAL, "밀쳐냄": SPECIAL, "경험치": GROWTH,
	"집중": FOCUS, "대쉬": MOVE, "대시": MOVE, "유도됨": SPECIAL, "반중력": SPECIAL, "처형": EXECUTE, "[신화]": MYTHIC, "[신성]": DIVINE,
}
const PUNCTUATION := ",.():·+"

static func _strip(word: String) -> String:
	var out := word
	for mark in [",", ".", "(", ")", ":", "·"]: out = out.replace(mark, "")
	return out

static func _word_colour(word: String) -> Variant:
	var bare := _strip(word)
	if bare.begins_with("불가"): return null # 불가 is not fire
	if WORDS.has(bare): return WORDS[bare]
	for key: String in WORDS:
		if bare.begins_with(key) and bare.length() <= key.length() + 2: return WORDS[key] # 체력이, 운석에 ...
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

## A word split into its leading marks, its body and its trailing marks, so brackets and commas keep the plain colour.
static func split_marks(word: String) -> Array[String]:
	var start := 0
	while start < word.length() and "(·,".contains(word[start]): start += 1
	var end := word.length()
	while end > start and "),.·:".contains(word[end - 1]): end -= 1
	return [word.substr(0, start), word.substr(start, end - start), word.substr(end)]

## How much of `word` takes the key word's colour: the key itself when the word is the key plus a particle (체력의, 운석에).
static func key_length(word: String) -> int:
	if WORDS.has(word): return word.length()
	for key: String in WORDS:
		if word.begins_with(key) and word.length() <= key.length() + 2: return key.length()
	return word.length()

static func keyword_colour(word: String) -> Variant:
	return _word_colour(word)

## Status words that get an underline and a hover explanation (user request 2026-10-24): the word's first token and how many
## words it spans.
const TERMS := {"화상": 1, "냉기": 2, "번개": 2, "도탄": 1, "파편": 1, "관통": 1, "처치": 0}
## 2026-10-29 (user: underline almost every key word, the details live in the hover): [first word, second word or "", term].
## Two-word terms come first so 공격 속도 wins over 공격력-like prefixes.
const MORE_TERMS := [
	# 2026-10-29 (user: every stat a card names is underlined): the remaining stats and mechanics.
	["광역", "피해", "광역 피해"],
	["경험치", "획득량", "경험치 획득량"], ["버프", "드롭", "버프 드롭"], ["카드", "행운", "카드 행운"], ["초당", "체력", "체력 회복"],
	["체력", "회복", "체력 회복"], ["수집", "반경", "수집 반경"], ["보호막", "재충전", "보호막 재충전"], ["추적", "소환수", "추적 소환수"],
	["받는", "피해", "받는 피해"], ["적", "탄", "적 탄"], ["궁극기", "충전량", "궁극기 충전량"], ["강화", "시도", "강화"], ["등급", "상승", "강화"],
	["콤보", "보호", "콤보 보호"], ["콤보", "", "콤보"], ["점수", "", "점수"], ["연속", "명중", "연속 명중"], ["후속", "발사", "후속 발사"],
	["불타는", "", "화상"], ["불타던", "", "화상"], ["감속", "", "감속"], ["느리게", "", "감속"], ["번개", "", "번개"], ["소환체", "", "소환체"],
	["소환수", "", "추적 소환수"], ["처형", "", "처형"], ["폭발", "", "폭발"], ["유성", "", "유성"], ["재충전", "", "보호막 재충전"],
	["해킹", "", "해킹"], ["글리치", "", "글리치"], ["중력", "", "중력"], ["어둠", "", "어둠"], ["빛", "", "빛"], ["독", "", "독"], ["맹독", "", "독"], ["표식", "", "표식"], ["대쉬", "", "대쉬"], ["재생", "", "체력 회복"], ["새로고침", "", "새로고침"],
	["선택지", "", "선택지"], ["스턴", "", "스턴"],
	["탄", "피해", "탄 피해"], ["드론", "", "호위 드론"], ["불이", "", "화상"], ["회복", "", "체력 회복"],
	["호위", "드론", "호위 드론"], ["회전", "위성", "회전 위성"], ["처형", "기준", "처형 기준"], ["추가", "탄환", "추가 탄환"],
	["보스", "피해", "보스 피해"], ["운석", "속도", "운석 속도"], ["직선", "광선", "직선 광선"], ["잃은", "체력", "잃은 체력"],
	["체력", "비례", "체력 비례"], ["탄", "크기", "탄 크기"], ["공격", "속도", "공격 속도"],
	["이동", "속도", "이동 속도"], ["최대", "체력", "최대 체력"], ["최대", "보호막", "최대 보호막"], ["치명타", "확률", "치명타 확률"],
	["치명타", "피해", "치명타 피해"], ["탄환", "속도", "탄환 속도"], ["경험치", "흡수", "경험치 흡수"],
	["유도됨", "", "유도"], ["반중력", "", "반중력"], ["중력구", "", "중력구"], ["충격파", "", "충격파"], ["무적", "", "무적"],
	["공격력", "", "공격력"], ["보호막", "", "보호막"], ["부활", "", "부활"],
	["체력", "", "체력"], ["피해", "", "피해"]
]

## The colour an underlined term is drawn in: the first coloured word inside it, else its phrase or first word's colour, else the attack
## colour -- an underlined term is never left white (user 2026-10-29).
static func term_colour(term: String, tints: Array, k: int, span: int) -> Color:
	for j in range(k, mini(tints.size(), k + span)):
		if tints[j] != null: return tints[j]
	for phrase: String in PHRASES:
		if phrase.begins_with(term) or term.begins_with(phrase): return PHRASES[phrase]
	var first := term.get_slice(" ", 0)
	if WORDS.has(first): return WORDS[first]
	return ATTACK

## [term, span] when the word at `k` starts a term, else [].
const TERM_TAILS := ["확률", "피해", "회복", "속도", "시간", "범위", "반경", "획득량", "재생"]

static func term_at(words: PackedStringArray, k: int) -> Array:
	# A number is glued to the words before it with no-break spaces (TextFit): look through those too, then count the span in words.
	var flat := PackedStringArray()
	var owner: Array[int] = []
	for j in range(k, mini(words.size(), k + 4)):
		for part: String in words[j].split(char(0xA0)):
			flat.append(part)
			owner.append(j)
	var found := _term_flat(flat, 0)
	if found.is_empty(): return []
	# The stat's trailing noun goes under the same line (2026-10-29 user: "초당 체력 회복", "추가 탄환 피해", "버프 드롭 확률").
	while int(found[1]) < flat.size() and _strip(flat[int(found[1])]) in TERM_TAILS: found = [found[0], int(found[1]) + 1]
	return [found[0], owner[mini(int(found[1]), owner.size()) - 1] - k + 1]

static func _term_flat(words: PackedStringArray, k: int) -> Array:
	var bare := _strip(words[k])
	if bare.begins_with("화상"): return ["화상", 1]
	if bare == "냉기" and k + 1 < words.size() and _strip(words[k + 1]).begins_with("지대"): return ["냉기 지대", 2]
	if bare == "번개" and k + 1 < words.size() and _strip(words[k + 1]).begins_with("연쇄"): return ["번개 연쇄", 2]
	if bare.begins_with("도탄"): return ["도탄", 1]
	if bare.begins_with("파편"): return ["파편", 1]
	if bare.begins_with("관통"): return ["관통", 1]
	if bare == "가까운" and k + 1 < words.size() and _strip(words[k + 1]).begins_with("운석에게"): return ["가까운", 1] # 근접 사격's reach only
	if bare.begins_with("집중"): return ["집중", 1]
	# 2026-10-29 (user): 큰 운석 is called 체력 높은 운석 (three words).
	if bare == "체력" and k + 2 < words.size() and _strip(words[k + 1]) == "높은" and _strip(words[k + 2]).begins_with("운석"): return ["체력 높은 운석", 3]
	for entry: Array in MORE_TERMS:
		if String(entry[1]) == "":
			if bare.begins_with(String(entry[0])) and bare.length() <= String(entry[0]).length() + 2: return [String(entry[2]), 1]
		elif bare == String(entry[0]) and k + 1 < words.size() and _strip(words[k + 1]).begins_with(String(entry[1])):
			return [String(entry[2]), 2]
	return []

## What a term does, with the numbers as they stand now (`s` may be null: the base numbers).
static func explain(s: RefCounted, term: String) -> String:
	match term:
		"화상":
			var per: float = s.Synergy.burn_scale(s) if s != null else 1.0
			return "불이 붙은 운석은 0.5초마다 최대 체력의 %s%% 고정 피해를 받습니다.\n보스는 %s%%만 받습니다." % [_pct(per * 1.2), _pct(per * 0.24)]
		"독":
			var per: float = (s.Synergy.poison_dmg_scale(s) if s != null else 1.0) * 1.4
			var spd: float = s.Synergy.poison_speed_scale(s) if s != null else 1.0
			return "중첩되지 않으며 재적중 시 지속시간이 갱신됩니다.\n%.2f초마다 현재 체력의 %s%% 피해를 줍니다." % [0.15 / maxf(0.25, spd), _pct(per)]
		"냉기 지대":
			return _zone_text(s)
		"번개 연쇄":
			var links: int = int(s.stat("cascade")) if s != null else 0
			return "맞은 운석에서 가까운 운석으로 번개가 이어집니다.\n한 번 이어질 때마다 피해 55%%\n현재 %d번" % links
		"도탄":
			var bounces: int = int(s.stat("rebound")) if s != null else 0
			return "맞은 뒤 가까운 다른 운석으로 튕겨 나갑니다.\n한 번 튕길 때마다 피해 45%%\n현재 %d번" % bounces
		"파편":
			var pieces: int = mini(8, 4 * int(s.stat("shrapnel"))) if s != null else 4
			return "맞은 자리에서 사방으로 파편이 튑니다.\n파편 %d개 · 한 개마다 피해 24%%" % pieces
		"관통":
			var through: int = int(s.stat("pierce")) if s != null else 0
			return "탄이 운석을 뚫고 지나갑니다.\n+1마다 한 개 더 뚫습니다.\n현재 %d개" % through
		"집중":
			return "오리온의 특성. 3초 동안 맞지 않으면 켜지고 맞으면 꺼집니다.\n켜져 있는 동안 공격력, 최대 체력 +30%\n이동 속도 +15%"
		"가까운":
			return "기체에서 260 거리 안.\n카드를 가지면 기체 주위에 파란 원으로 보입니다."
		"호위 드론":
			var drones: int = int(s.stat("drone")) if s != null else 0
			return "기체를 따라다니며 가까운 운석을 쏘는 소환체입니다.\n현재 %d기 · 최대 7기" % drones
		"회전 위성":
			var orbs: int = int(s.stat("orbit")) if s != null else 0
			return "기체 주위를 도는 위성입니다.\n닿은 운석에 공격력 250%% 피해\n현재 %d개" % orbs
		"중력구":
			var wells: int = int(s.stat("gravity")) if s != null else 0
			return "기체 주위를 도는 구체입니다.\n가까이 온 적 탄을 흡수합니다.\n현재 %d개 · 최대 4개" % wells
		"충격파": return "기체 주위 250 거리의 운석에 공격력 200% 피해,\n그 안의 적 탄을 지웁니다."
		"처형 기준":
			var cut: float = s.Synergy.execute_threshold(s, maxf(1.0, s.stat("execute"))) if s != null else 0.25
			var boss_cut: float = s.Synergy.execute_threshold(s, maxf(1.0, s.stat("execute")), true) if s != null else 0.0
			return "체력이 이 비율 이하인 운석을 즉시 처치합니다 (지금 %d%%).\n%s" % [roundi(cut * 100.0), "보스는 %d%%에서 처형" % roundi(boss_cut * 100.0) if boss_cut > 0.0 else "보스는 제외."]
		"추가 탄환": return "쌍열 포신·이중 격발로 늘어난 탄.\n단계마다 피해 30% → 50% → 100%."
		"보스 피해":
			var boss: float = (s.stat("boss") if s != null else 0.0)
			return "보스에게 주는 피해만 늘어납니다.\n현재 +%d%%" % roundi(boss * 100.0)
		"운석 속도":
			var slow: float = (s.stat("slow") if s != null else 0.0)
			return "모든 운석이 느려집니다.\n현재 -%d%%" % roundi(slow * 100.0)
		"직선 광선":
			var width := roundi(s.Effects.SUN_HALF_WIDTH * 2.0) if s != null else 169
			return "기체가 있는 세로줄 전체(너비 %d)를 태웁니다." % width
		"잃은 체력":
			return "체력을 잃을수록 이 카드에 적힌 효과가 커집니다.\n체력 30% 이하에서 최대."
		"체력 비례": return "번개에 맞은 운석의 남은 체력에 비례한 추가 피해.\n일반 운석은 공격력 30배, 보스는 3배까지."
		"체력 높은 운석": return "운석의 최대 체력 300마다 표시 수치만큼 피해 증가.\n최대 체력 900 이상에서 최대 3배."
		"탄 크기": return "탄이 커져서 맞히기 쉬워집니다."
		"공격 속도":
			var rate: float = 1.0 + (s.stat("rate") if s != null else 0.0)
			return "1초에 공격하는 횟수가 늘어납니다.\n현재 %d%%" % roundi(rate * 100.0)
		"이동 속도":
			var speed: float = 1.0 + (s.stat("speed") if s != null else 0.0)
			return "기체가 더 빨리 움직입니다.\n현재 %d%%" % roundi(speed * 100.0)
		"최대 체력":
			var top: float = float(s.max_hp) if s != null else 100.0
			return "체력의 최대치입니다. 0이 되면 사망합니다.\n현재 %d" % roundi(top)
		"최대 보호막":
			var top: float = s.stat("shield") if s != null else 0.0
			return "보호막의 최대치입니다. 체력보다 먼저 피해를 받습니다.\n현재 %d" % roundi(top)
		"치명타 확률":
			var chance: float = minf(1.0, 0.05 + (s.stat("crit") if s != null else 0.0))
			return "공격이 치명타가 될 확률입니다.\n현재 %d%% · 최대 100%%" % roundi(chance * 100.0)
		"치명타 피해":
			var crit: float = 200.0 + (s.stat("crit_dmg") if s != null else 0.0)
			return "치명타가 주는 피해 배율입니다.\n현재 %d%%" % roundi(crit)
		"탄환 속도":
			var velocity: float = 1.0 + (s.stat("velocity") if s != null else 0.0)
			return "탄이 더 빨리 날아갑니다.\n현재 %d%%" % roundi(velocity * 100.0)
		"경험치 흡수": return "경험치를 끌어오는 거리가 늘어납니다."
		"유도": return "탄이 조준한 운석을 따라 휘어 날아갑니다."
		"반중력":
			var push: int = 260
			return "맞은 운석을 밀쳐냅니다. 무거운 운석일수록 덜 밀립니다.\n밀어내는 힘 %d" % push
		"무적": return "어떤 피해도 받지 않습니다. 즉사 공격도 막습니다."
		"공격력":
			var attack: float = s.attack_damage() if s != null else 10.0
			return "모든 공격의 기본 피해입니다.\n현재 %s" % _pct(attack)
		"보호막":
			var parts: Array = [s.stat("shield"), s.Synergy.shield_lock_time(s)] if s != null else [0.0, 10.0]
			return "체력보다 먼저 피해를 받습니다.\n깨지면 %s초 뒤 다시 찹니다.\n현재 %d" % [_pct(float(parts[1])), roundi(float(parts[0]))]
		"부활":
			var lives: int = int(s.stat("revive")) if s != null else 0
			return "격추되는 순간 체력을 가득 채우고 3초 무적이 됩니다.\n현재 %d회" % lives
		"광역 피해":
			var attack: float = s.attack_damage() if s != null else 10.0
			return "범위 안의 모든 운석이 한꺼번에 피해를 받습니다.\n광역 피해 100%%는 공격력만큼의 피해입니다.\n현재 공격력 %s" % _pct(attack)
		"경험치 획득량":
			var gain: float = 1.0 + (s.stat("xp") if s != null else 0.0)
			return "운석과 경험치 구슬에서 얻는 경험치입니다.\n현재 %d%%" % roundi(gain * 100.0)
		"버프 드롭":
			var drop: float = minf(0.08, 0.01 + (s.stat("buff_drop") if s != null else 0.0))
			return "운석을 부술 때 버프 아이템이 떨어질 확률입니다.\n(가속·다중 사격·관통 등)\n현재 %s%% · 최대 8%%" % _pct(drop * 100.0)
		"카드 행운":
			var luck: float = s.stat("luck") if s != null else 0.0
			return "레벨 업 카드에서 높은 등급이 나올 확률이 오릅니다.\n현재 +%d%%" % roundi(luck * 100.0)
		"체력 회복", "초당 체력 회복":
			var regen: float = s.hp_regen_rate() if s != null else 0.5
			return "체력이 저절로 차오릅니다. 최대 체력을 넘지는 않습니다.\n현재 초당 %s" % _pct(regen)
		"수집 반경":
			var reach: float = 1.0 + (s.stat("magnet") if s != null else 0.0)
			return "경험치 구슬을 끌어당기는 거리입니다.\n현재 %d%%" % roundi(reach * 100.0)
		"보호막 재충전":
			var refill: float = s.shield_regen_rate() if s != null else 0.5
			return "깨지거나 깎인 보호막이 다시 차오르는 속도입니다.\n현재 초당 %s" % _pct(refill)
		"추적 소환수":
			var share: float = 150.0 * (s.Synergy.summon_scale(s) * (1.0 + 0.01 * s.stat("seeker_dmg")) if s != null else 1.0)
			return "운석을 처치한 자리에서 생겨\n가까운 운석을 쫓아가 공격합니다.\n한 번에 공격력 %d%% 피해" % roundi(share)
		"소환체":
			var scale: float = s.Synergy.summon_scale(s) if s != null else 1.0
			return "기체를 돕는 모든 소환체입니다.\n(드론·회전 위성·추적 소환수 등)\n소환체 피해 현재 %d%%" % roundi(scale * 100.0)
		"받는 피해":
			var more: float = (s.stat("weakpoint") if s != null else 0.0)
			return "이 운석이 받는 피해가 늘어납니다.\n현재 +%d%%" % roundi(more * 100.0)
		"적 탄": return "운석이 쏜 탄환입니다. 보호막이나 체력을 깎습니다."
		"궁극기 충전량":
			var gain: float = (s.stat("ult_gain") if s != null else 0.0)
			return "궁극기 게이지가 차는 양입니다.\n현재 +%d%%" % roundi(gain * 100.0)
		"강화": return "레벨 업 카드 한 장의 등급을 올려 봅니다.\n등급이 높을수록 성공률이 낮고 파괴 확률이 완화되었습니다.\n일반 95% · 고급 90% · 희귀 78% · 에픽 60% · 전설 40% · 신화 25%\n에픽까지 대성공(일반 35% · 고급 25% · 희귀 15% · 에픽 8%) 시 두 등급 상승"
		"새로고침":
			var left: int = int(s.level_rerolls_left) if s != null else 0
			return "레벨 업 카드 한 장을 같은 등급의 다른 카드로 바꿉니다.\n카드에 마우스를 두고 R\n이번 레벨 남은 횟수 %d회" % left
		"선택지":
			var cards: int = s.offer_size() if s != null else 3
			return "레벨 업 때 고를 수 있는 카드 수입니다.\n현재 %d장" % cards
		"콤보 보호": return "피해를 받아도 콤보가 한 번 끊기지 않습니다."
		"콤보":
			var cur_combo: int = int(s.combo) if s != null else 0
			return "운석을 연속으로 처치하면 올라가며 피격 시 초기화됩니다.\n현재 %d콤보" % cur_combo
		"점수":
			var cur_score: int = int(s.score) if s != null else 0
			return "운석을 처치해 얻은 현재 판의 점수입니다.\n현재 %d점" % cur_score
		"연속 명중":
			var stacks: Array = [s.stat("focus_rate"), s.stat("focus_fire")] if s != null else [0.0, 0.0]
			return "같은 운석을 계속 맞힐 때마다 쌓입니다. 다른 운석을 맞히면 처음부터 다시 쌓입니다.\n1회마다 공격 속도 +%s%% · 피해 +%s%%\n각각 최대 60%%" % [_pct(float(stacks[0])), _pct(float(stacks[1]))]
		"후속 발사":
			var taps: int = int(s.stat("double_tap")) if s != null else 0
			return "공격할 때 잠시 뒤 탄환을 한 번 더 쏩니다.\n현재 %d회 · 피해 %d%%" % [taps, roundi(s.double_tap_damage_factor() * 100.0) if s != null else 30]
		"감속": return "운석이 느려집니다. 여러 감속이 겹쳐도 최대 90%까지입니다."
		"번개":
			var boost: float = (1.0 + 0.25 * s.stat("shock_power")) if s != null else 1.0
			return "맞은 운석에서 가까운 운석으로 이어집니다.\n한 번 이어질 때마다 피해 %d%%" % roundi(55.0 * boost)
		"처형":
			var limit: float = s.Synergy.execute_threshold(s, s.stat("execute")) if s != null else 0.0
			var cap: float = s.Synergy.execute_cap(s) if s != null else 0.5
			var boss_cap: float = s.Synergy.execute_cap(s, true) if s != null else 0.0
			return "체력이 이 비율 이하인 운석을 바로 처치합니다.\n%s\n현재 %d%% · 최대 %d%%" % ["(보스는 최대 %d%%)" % roundi(boss_cap * 100.0) if boss_cap > 0.0 else "(보스 제외)", roundi(limit * 100.0), roundi(cap * 100.0)]
		"폭발":
			var share: int = 35
			return "맞은 자리 둘레의 운석에게도 피해를 줍니다.\n탄 피해의 %d%%" % share
		"유성":
			var radius: float = 85.0
			return "하늘에서 떨어져 반경 %d 안에 광역 피해를 줍니다." % roundi(radius)
		"해킹":
			# 2026-12-13 (user: hacking easier to understand): how a meteor is hacked first (the hack shot, or 스펙터's grenade), then
			# what a hack is, in the same three steps for every ship.
			var parts: Array = [s.Hack.length(s), s.Hack.limit(s), roundi(s.Hack.power(s) * 100.0)] if s != null else [5, 1, 0]
			var how := "공격 %d회마다 해킹탄을 쏩니다." % (s.Hack.need(s) if s != null else 5)
			var own_how: String = String(s.ShipKits.traits(s).get("hack_how", "")) if s != null else "" # 스펙터's grenade
			if own_how != "" and s.stat("hack") <= 0.0: how = own_how
			return how + "\n① 해킹된 운석은 내 공격 %d번 동안 아군 (둘레의 고리가 남은 횟수)\n② 그동안 준 피해는 쌓였다가 0.25초마다 10%%씩 들어감\n③ 풀릴 때 남은 피해가 150%%로 폭발\n동시 %d마리 · 추가 피해 %d%% (보스·감염체 제외)" % parts
		"글리치": return "레벨 업 카드의 수치가 무작위로 바뀐 카드입니다.\n60% 확률로 5~40% 상승, 40% 확률로 5~30% 하락\n하락 카드를 고르면 다음에 나오는 글리치는 모두 상승합니다."
		"중력": return "그래비톤·슈퍼노바 전용 속성입니다.\n인력·범위·중력 압착·차징 및 붕괴 폭발 위력을 강화합니다."
		"어둠": return "이클립스 전용 속성입니다.\n표식 침식, 교차 공명, 전환 장막, 잔영·장판과 일식 수확을 강화합니다."
		"빛": return "이클립스 전용 속성입니다.\n빛 레이저 직격, 전환 가속 램프업, 태양 광휘 폭발, 레이저 관통과 보호막 회복을 강화합니다."
		"표식": return "기체의 공격으로 적에게 새겨지는 특수 표식입니다.\n이클립스의 빛·어둠·이클립스 표식 등에 연동됩니다."
		"대쉬":
			var cells: int = roundi(s.max_stamina() / 20.0) if s != null else 3
			return "짧게 돌진합니다. 칸 하나마다 한 번 쓸 수 있습니다.\n현재 %d칸" % cells
		"스턴":
			var hold: float = (s.stat("shock_stun") if s != null else 0.0)
			return "운석이 멈추고 공격하지 못합니다.\n현재 %s초" % _pct(hold)
		"체력": return "기체의 체력입니다. 0이 되면 사망합니다. 보호막이 먼저 피해를 받습니다."
		"피해":
			var attack: float = s.attack_damage() if s != null else 10.0
			return "운석에게 주는 피해입니다.\n현재 공격력 %s" % _pct(attack)
		"탄 피해":
			var shot: float = s.attack_damage() * (1.0 + 0.35 * s.stat("plasma")) if s != null else 10.0
			return "기체의 탄환 한 발이 주는 피해입니다.\n현재 %s" % _pct(shot)
	return ""

## Line cards whose stat sits on a base the game already has (2026-10-24: 탄 감속 read "현재 0%" while cold zones already slow
## shots): what the player really has now, the base included, in [label unit, function]. The value with the card is read by adding
## the card to the stat for a moment.
static func _zone_base(s: RefCounted) -> float:
	if s.stat("freeze") > 0: return minf(0.9, (0.30 + 0.12 * mini(3, int(s.stat("freeze")))) * 1.30)
	return 0.25 if s.stat("frost_shot") > 0 else 0.0

const LIVE := ["fire_burn", "fire_time", "frost_slow", "frost_area", "frost_time", "frost_rate", "frost_count", "frost_bullet", "shock_count",
	"shock_range", "shock_dmg", "barrier_charge", "barrier_wait", "hp_pct", "summon_dmg", "kill_heal", "regen", "giant", "body_scale"]

static func _live_value(s: RefCounted, id: String) -> Array:
	var Syn: GDScript = s.Synergy
	match id:
		"fire_burn": return [Syn.burn_scale(s) * 100.0, "%"]
		"fire_time": return [Syn.burn_time(s), "초"]
		"frost_slow": return [Syn.zone_power(s, _zone_base(s)) * 100.0, "%"]
		"frost_area": return [Syn.field_scale(s) * 100.0, "%"]
		"frost_time": return [Syn.zone_life(s, 3.4), "초"]
		"frost_rate": return [maxi(1, 4 - mini(3, int(s.stat("freeze")))) * Syn.zone_rate(s), "초마다"]
		"frost_count": return [float(Syn.zone_limit(s)), "개"]
		"frost_bullet": return [minf(0.9, Syn.zone_power(s, _zone_base(s)) + 0.01 * s.stat("frost_bullet")) * 100.0, "%"]
		"shock_count": return [float(Syn.chain_targets(s)), "명"]
		"shock_range": return [100.0 + s.stat("shock_range"), "%"]
		"shock_dmg": return [Syn.shock_scale(s) * 100.0, "%"]
		"barrier_charge": return [s.shield_regen_rate(), "/초"]
		"barrier_wait": return [Syn.shield_lock_time(s), "초"]
		"hp_pct": return [float(s.max_hp), ""]
		"summon_dmg": return [Syn.summon_scale(s) * 100.0, "%"]
		"kill_heal": return [s.stat("kill_heal"), ""]
		"regen": return [s.hp_regen_rate(), "/초"]
		# 거목 / 강철 환산: the attack both give together (they share one cap; MASTER_PLAN_V2 P2-01).
		"giant": return [minf(Syn.SIZE_BONUS_CAP, 0.01 * s.stat("giant") * maxf(0.0, s.max_hp) / 25.0) * 100.0, "%"]
		"body_scale": return [Syn.body_scale_bonus(s) * 100.0, "%"]
	return []

static func _num(v: float) -> String:
	return ("%d" % roundi(v)) if absf(v - roundf(v)) < 0.05 or absf(v) >= 20.0 else ("%.1f" % v)

static func line_note(s: RefCounted, card: Dictionary) -> String:
	var id := String(card.get("line_id", ""))
	if s == null or id not in LIVE: return String(card.get("note", ""))
	var stat_key := String(card.get("effect", id))
	var now: Array = _live_value(s, id)
	var before: float = float(s.stats.get(stat_key, 0.0))
	s.stats[stat_key] = before + float(card.value)
	var hp_gain: float = float(s.max_hp) * float(card.value) / 100.0
	if id == "hp_pct": s.max_hp = float(s.max_hp) + hp_gain
	var after: Array = _live_value(s, id)
	if id == "hp_pct": s.max_hp = float(s.max_hp) - hp_gain
	s.stats[stat_key] = before
	var text := "현재 %s%s → %s%s" % [_num(float(now[0])), now[1], _num(float(after[0])), after[1]]
	if id in ["giant", "body_scale"]: text = "현재 합계 +%s%% → +%s%%" % [_num(float(now[0])), _num(float(after[0]))]
	var old := String(card.get("note", ""))
	if old.contains("\n"): text += old.substr(old.find("\n")) # keep the cap line
	return text

## The grey line under a stat card: where that stat stands now (2026-10-24), or the card's own note.
static func note(s: RefCounted, card: Dictionary) -> String:
	if card.has("line_id"): return line_note(s, card)
	var own := String(card.get("note", ""))
	if s == null: return own
	var live := _catalog_live(s, card)
	if live == "": return own
	return live + ("\n" + own if own != "" else "")

## Where a catalog card's stat stands now and with the card (2026-10-24: 버프 드롭 확률 showed only its cap).
static func _catalog_live(s: RefCounted, card: Dictionary) -> String:
	# Totals from 100% (no plus sign): the cards alone, so every ship starts at 100% (2026-12-11 user: the ship's own rate and attack,
	# its trait and its starting upgrade showed 68% / 132% before any card was taken).
	var value := float(card.get("value", 0.0))

	var pct := func(now: float, after: float) -> String: return "현재 %d%% → %d%%" % [roundi(now * 100.0), roundi(after * 100.0)]
	match String(card.get("effect", "")):
		"damage": return pct.call(1.0 + s.stat("damage"), 1.0 + s.stat("damage") + value)
		"rate": return pct.call(1.0 + s.stat("rate"), 1.0 + s.stat("rate") + value)
		"speed": return pct.call(1.0 + s.stat("speed"), 1.0 + s.stat("speed") + value)
		"velocity": return pct.call(1.0 + s.stat("velocity"), 1.0 + s.stat("velocity") + value)
		"xp": return pct.call(1.0 + s.stat("xp"), 1.0 + s.stat("xp") + value)
		"magnet": return pct.call(1.0 + s.stat("magnet"), 1.0 + s.stat("magnet") + value)
		"crit": return pct.call(minf(1.0, 0.05 + s.stat("crit")), minf(1.0, 0.05 + s.stat("crit") + value))
		"crit_dmg": return "현재 %d%% → %d%%" % [roundi(200.0 + s.stat("crit_dmg")), roundi(200.0 + s.stat("crit_dmg") + value)]
		"fire_power": return "현재 화상 %d%% → %d%%" % [roundi(s.Synergy.burn_scale(s) * 100.0), roundi((s.Synergy.burn_scale(s) + 0.15 * value) * 100.0)]
		"hp": return "현재 %d → %d" % [roundi(float(s.max_hp)), roundi(float(s.max_hp) + value)]
		"vital_power": return "체력·보호막 환산 공격력 합계 현재 +%d%%\n합계 최대 +100%%" % roundi(s.Synergy.size_bonus(s) * 100.0)
		"shield": return "현재 %d → %d" % [roundi(s.stat("shield")), roundi(s.stat("shield") + value)]
		"regen": return "현재 초당 %s → %s" % ["%.1f" % s.hp_regen_rate(), "%.1f" % (s.hp_regen_rate() + value)]
		"buff_drop": return "현재 %s%% → %s%%" % ["%.1f" % (minf(0.08, 0.01 + s.stat("buff_drop")) * 100.0), "%.1f" % (minf(0.08, 0.01 + s.stat("buff_drop") + value) * 100.0)]
		# 2026-10-29 (user: every stat card says where it stands, for consistency).
		"execute": return pct.call(s.Synergy.execute_threshold(s, s.stat("execute")), s.Synergy.execute_threshold(s, s.stat("execute") + value))
		"hack_power": return pct.call(s.Hack.POWER[clampi(int(s.stat("hack_power")), 0, 2)], s.Hack.POWER[clampi(int(s.stat("hack_power") + value), 0, 2)])
		"glitch": return pct.call(0.0, s.Glitch.GLITCH_TARGET)
		"glitch_rate": return pct.call(maxf(s.Glitch.chance(s), s.Glitch.GLITCH_TARGET), maxf(s.Glitch.chance(s), s.Glitch.GLITCH_TARGET) + value) # offered only after 글리치 회로 (20%)
		"glitch_up": return pct.call(s.Glitch.up_chance(s), minf(1.0, s.Glitch.up_chance(s) + value))
		"glitch_floor": return "현재 %d%% → %d%%" % [roundi(s.Glitch.ranges(s)[0].x), roundi(minf(40.0, s.Glitch.ranges(s)[0].x + value))]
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

## The cold zone as it is now (the 빙결탄 zone, or what the first card makes): slow, radius and time.
static func _zone_text(s: RefCounted) -> String:
	var Syn: GDScript = load("res://scripts/combat/synergy.gd")
	var scale: float = Syn.field_scale(s) if s != null else 1.0
	var rank: float = maxf(1.0, s.stat("frost_shot") if s != null else 1.0)
	var slow: float = Syn.zone_power(s, 0.25) if s != null else 0.25
	var life: float = Syn.zone_life(s, 2.0) if s != null else 2.0
	return "안에 들어온 운석이 느려집니다.\n감속 %d%% · 반경 %d · %s초" % [roundi(slow * 100.0), roundi((62.0 + 8.0 * rank) * scale), _pct(life)]

## A term's text on a given card (CardView): 광역 피해 there works out the card's own percent with the attack now.
static func explain_on(s: RefCounted, term: String, card: Dictionary) -> String:
	if term == "잃은 체력" and String(card.get("line_id", "")) in ["crisis_atk", "crisis_rate"]:
		var stat_name := "공격력" if String(card.line_id) == "crisis_atk" else "공격 속도"
		var value := float(card.get("value", 0.0))
		var per_missing := ("%.2f" % (value / 70.0)).trim_suffix("0").trim_suffix(".")
		return "이 카드 선택 시 잃은 체력 1%%마다 %s +%s%%.\n체력 30%% 이하에서 최대 +%s%%." % [stat_name, per_missing, _pct(value)]
	if term == "콤보" and String(card.get("line_id", "")) == "combo_atk":
		var Syn: GDScript = load("res://scripts/combat/synergy.gd")
		var value := float(card.get("value", 0.0))
		var max_combo: float = float(Syn.COMBO_ATK_MAX_COMBO)
		var per_combo := ("%.2f" % (value / max_combo)).trim_suffix("0").trim_suffix(".")
		return "이 카드 선택 시 콤보 1마다 공격력 +%s%%.\n콤보 %d에서 최대 +%s%%." % [per_combo, int(max_combo), _pct(value)]
	if term == "점수" and String(card.get("line_id", "")) == "score_rate":
		var Syn: GDScript = load("res://scripts/combat/synergy.gd")
		var value := float(card.get("value", 0.0))
		var max_score: int = int(Syn.SCORE_RATE_MAX_SCORE)
		return "이 카드 선택 시 점수가 오를수록 공격 속도 증가(로그 곡선).\n%d점에서 최대 +%s%%." % [max_score, _pct(value)]
	if term == "광역 피해":
		var found := RegEx.create_from_string("광역 피해 (\\d+)%").search(String(card.get("description", "")))
		if found != null:
			var share := float(found.get_string(1)) / 100.0
			var attack: float = s.attack_damage() if s != null else 10.0
			return "범위 안의 모든 운석이 한꺼번에 피해를 받습니다.\n광역 피해 %s" % _pct(attack * share)
	return explain(s, term)

## A percent without trailing zeros (1.0 -> "1", 0.2 -> "0.2").
static func _pct(v: float) -> String:
	return ("%.1f" % v).trim_suffix(".0")
