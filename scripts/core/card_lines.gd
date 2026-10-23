extends RefCounted
## Attribute card lines (user direction 2026-10-16, docs/ai/DECKBUILD_DESIGN.md). A line is one card ("화상 피해");
## drawing it rolls its rarity inside and the value comes from that rarity. Picks stack, every line has a limit, and a
## line only offers values up to the first one that reaches the room left under the limit. The old cards stay in the pool.
## This file holds the line data, the offer rules and the attribute draw odds; run_state.gd applies a picked line.

const CardRules = preload("res://scripts/core/card_rules.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")

const NEUTRAL := "무속성"
const GROUPS := ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력", "무속성"]
## 2026-10-16 (c): chosen attribute 25%, each other attribute 2% (six of them), neutral the rest (63%); a neutral choice gives neutral 79%.
const BASE_WEIGHT := 2.0
const NEUTRAL_WEIGHT := 63.0
const CHOSEN_BONUS := 23.0
const MAX_PICKS := 99 # no cap on the line as a whole any more (2026-10-24); see PER_TIER
## How many cards of each rarity one line may give (user decision 2026-10-24): 일반 5, 희귀 4, 레어 3, 에픽 2, 전설 2, 신화 1, 신성 1.
const PER_TIER := [5, 4, 3, 2, 2, 1, 1]

static func tier_key(line_id: String, index: int) -> String:
	return "line:%s@%d" % [line_id, index]
## Step lines (counts) offer +1..+4 with these weights instead of a rarity.
const STEP_WEIGHTS := [50.0, 30.0, 15.0, 5.0]

## kind "rarity": `values` are the seven rarities (일반 .. 신성). kind "steps": `values` are the offered steps.
## `unit` is printed after the number; `limit` is the most the line may reach in total.
const LINES := [
	{"id": "fire_burn", "attr": "화염", "name": "화상 피해", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [5, 8, 11, 15, 20, 26, 35], "text": "화상 피해"},
	{"id": "fire_time", "attr": "화염", "name": "화상 지속", "kind": "rarity", "unit": "초", "limit": 6.0, "values": [0.5, 0.8, 1.1, 1.5, 2.0, 2.5, 3.5], "text": "화상 지속 시간"},
	{"id": "ignite_area", "attr": "화염", "name": "점화 범위", "kind": "rarity", "unit": "px", "limit": 200.0, "values": [20, 30, 40, 55, 70, 90, 120], "text": "맞은 적 주변 점화 범위"},
	{"id": "fire_chain", "attr": "화염", "name": "화상 전이 범위", "kind": "rarity", "unit": "px", "limit": 300.0, "values": [20, 30, 45, 60, 80, 100, 140], "text": "불타던 적이 죽을 때 번지는 범위"},
	{"id": "fire_blast", "attr": "화염", "name": "소각 폭발", "kind": "rarity", "unit": "%", "limit": 1000.0, "values": [30, 50, 80, 120, 180, 260, 400], "text": "불타는 적 처치 시 폭발 피해(공격력 기준)"},
	{"id": "frost_slow", "attr": "빙결", "name": "감속량", "kind": "rarity", "unit": "%p", "limit": 60.0, "values": [5, 8, 12, 16, 20, 26, 35], "text": "냉기 지대 감속량"},
	{"id": "frost_area", "attr": "빙결", "name": "냉기 범위", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 20, 30, 40, 55, 75], "text": "냉기 지대 범위"},
	{"id": "frost_time", "attr": "빙결", "name": "냉기 지속", "kind": "rarity", "unit": "초", "limit": 8.0, "values": [0.5, 0.8, 1.1, 1.5, 2.0, 2.6, 3.5], "text": "냉기 지대 지속 시간"},
	{"id": "frost_rate", "attr": "빙결", "name": "생성 간격 단축", "kind": "rarity", "unit": "%", "limit": 70.0, "values": [8, 12, 16, 22, 28, 36, 48], "text": "냉기 지대 생성 간격 단축"},
	{"id": "frost_count", "attr": "빙결", "name": "냉기 지대 수", "kind": "steps", "unit": "개", "limit": 6.0, "values": [1, 2, 3], "text": "동시에 유지되는 냉기 지대"},
	{"id": "frost_bullet", "attr": "빙결", "name": "탄 감속", "kind": "rarity", "unit": "%", "limit": 70.0, "values": [10, 15, 20, 28, 36, 46, 60], "text": "냉기 지대 안 적 탄 감속"},
	{"id": "frost_chill", "attr": "빙결", "name": "한파", "kind": "rarity", "unit": "%", "limit": 50.0, "values": [5, 8, 12, 16, 20, 26, 35], "text": "냉기 지대 안 적이 주는 피해 감소"},
	{"id": "shock_count", "attr": "전기", "name": "연쇄 적 수", "kind": "steps", "unit": "명", "limit": 8.0, "values": [1, 2, 3, 4], "text": "번개가 이어지는 적"},
	{"id": "shock_range", "attr": "전기", "name": "연쇄 거리", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 20, 30, 40, 55, 75], "text": "번개 연쇄 거리"},
	{"id": "shock_dmg", "attr": "전기", "name": "연쇄 피해", "kind": "rarity", "unit": "%", "limit": 400.0, "values": [15, 20, 30, 40, 55, 75, 100], "text": "번개 연쇄 피해"},
	{"id": "shock_stun", "attr": "전기", "name": "감전 스턴", "kind": "rarity", "unit": "초", "limit": 3.0, "values": [0.2, 0.3, 0.4, 0.5, 0.7, 0.9, 1.2], "text": "번개에 맞은 적 스턴 시간"},
	{"id": "shock_hp", "attr": "전기", "name": "번개 체력 타격", "kind": "rarity", "unit": "%", "limit": 15.0, "values": [1, 2, 3, 4, 5, 6, 8], "text": "번개에 맞은 적에게 현재 체력의 이 비율만큼 추가 피해 (일반 적 공격력 30배, 보스 3배까지)"},
	{"id": "barrier_max", "effect": "shield", "stat": "shield", "attr": "방벽", "name": "보호막 최대치", "kind": "rarity", "unit": "", "limit": 400.0, "values": [10, 16, 24, 34, 46, 62, 90], "text": "보호막 최대치"},
	{"id": "barrier_charge", "attr": "방벽", "name": "재충전 속도", "kind": "rarity", "unit": "%", "limit": 300.0, "values": [10, 15, 22, 30, 40, 55, 80], "text": "보호막 재충전 속도"},
	{"id": "barrier_wait", "attr": "방벽", "name": "재생성 대기 단축", "kind": "rarity", "unit": "초", "limit": 7.0, "values": [0.5, 0.8, 1.1, 1.5, 2.0, 2.6, 3.5], "text": "깨진 보호막이 돌아오는 시간 단축"},
	{"id": "barrier_atk", "attr": "방벽", "name": "보호막 공명", "kind": "rarity", "unit": "%", "limit": 80.0, "values": [4, 6, 9, 12, 16, 21, 28], "text": "보호막이 있는 동안 공격력"},
	{"id": "barrier_invuln", "attr": "방벽", "name": "방벽 무적", "kind": "rarity", "unit": "초", "limit": 0.6, "values": [0.04, 0.06, 0.08, 0.11, 0.14, 0.18, 0.25], "text": "보호막이 막은 뒤 무적 시간"},
	{"id": "barrier_wave", "attr": "방벽", "name": "반격 파동", "kind": "rarity", "unit": "배", "limit": 100.0, "values": [4, 6, 9, 13, 18, 25, 36], "text": "보호막이 깨질 때 충격파(공격력 배수)"},
	{"id": "hp_pct", "attr": "체력", "name": "최대 체력", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [4, 6, 9, 12, 16, 22, 30], "text": "최대 체력"},
	{"id": "full_guard", "attr": "체력", "name": "풀피 방어", "kind": "rarity", "unit": "%", "limit": 50.0, "values": [5, 8, 12, 16, 20, 26, 35], "text": "체력이 가득일 때 받는 피해 감소"},
	{"id": "full_atk", "attr": "체력", "name": "풀피 공격", "kind": "rarity", "unit": "%", "limit": 80.0, "values": [4, 6, 9, 12, 16, 21, 28], "text": "체력이 가득일 때 공격력"},
	{"id": "crisis_guard", "attr": "체력", "name": "위기 방어", "kind": "rarity", "unit": "%", "limit": 50.0, "values": [5, 8, 12, 16, 20, 26, 35], "text": "체력 30% 미만일 때 받는 피해 감소"},
	{"id": "hurt_invuln", "attr": "체력", "name": "피격 무적", "kind": "rarity", "unit": "초", "limit": 1.5, "values": [0.1, 0.15, 0.2, 0.3, 0.4, 0.55, 0.8], "text": "체력을 잃은 뒤 무적 시간"},
	{"id": "giant", "attr": "체력", "name": "거목", "kind": "rarity", "unit": "%", "limit": 60.0, "values": [3, 4, 6, 9, 12, 15, 21], "text": "최대 체력 50당 공격력"},
	{"id": "summon_count", "effect": "drone", "stat": "drone", "attr": "소환", "name": "드론 수", "kind": "steps", "unit": "기", "limit": 7.0, "values": [1, 2, 3, 4], "text": "호위 드론"},
	{"id": "summon_dmg", "attr": "소환", "name": "소환체 피해", "kind": "rarity", "unit": "%", "limit": 300.0, "values": [15, 22, 32, 45, 60, 80, 110], "text": "소환체 피해"},
	{"id": "summon_rate", "attr": "소환", "name": "소환체 발사 속도", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [8, 12, 17, 23, 30, 40, 55], "text": "드론 발사 속도"},
	{"id": "seeker_max", "attr": "소환", "name": "추적 소환수 수", "kind": "steps", "unit": "기", "limit": 8.0, "values": [1, 2, 3, 4], "text": "동시에 유지되는 추적 소환수"},
	{"id": "seeker_life", "attr": "소환", "name": "추적 지속", "kind": "rarity", "unit": "초", "limit": 8.0, "values": [0.5, 0.8, 1.1, 1.5, 2.0, 2.6, 3.5], "text": "추적 소환수 지속 시간"},
	{"id": "seeker_speed", "attr": "소환", "name": "추적 속도", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 22, 30, 40, 55, 75], "text": "추적 소환수 속도"},
	{"id": "seeker_dmg", "attr": "소환", "name": "추적 피해", "kind": "rarity", "unit": "%", "limit": 300.0, "values": [15, 22, 32, 45, 60, 80, 110], "text": "추적 소환수 피해"},
	{"id": "summon_cmd", "attr": "소환", "name": "지휘", "kind": "rarity", "unit": "%", "limit": 30.0, "values": [2, 3, 4, 5, 6, 8, 10], "text": "소환체 하나당 내 공격력"},
	{"id": "kill_heal", "attr": "흡수", "name": "처치 회복", "kind": "rarity", "unit": "", "limit": 12.0, "values": [0.3, 0.5, 0.8, 1.2, 1.8, 2.5, 4.0], "text": "적을 처치할 때 체력 회복"},
	{"id": "regen", "attr": "흡수", "name": "초당 재생", "kind": "rarity", "unit": "", "limit": 20.0, "values": [0.2, 0.3, 0.5, 0.8, 1.2, 1.8, 3.0], "text": "초당 체력 재생"},
	{"id": "lifesteal", "attr": "흡수", "name": "흡혈", "kind": "rarity", "unit": "%", "limit": 20.0, "values": [1, 1, 2, 2, 3, 4, 5], "text": "탄이 준 피해의 이 비율만큼 체력 회복 (한 발에 최대 3)"},
	{"id": "exec_pct", "attr": "흡수", "name": "처형 기준", "kind": "rarity", "unit": "%p", "limit": 40.0, "values": [3, 5, 8, 11, 15, 20, 26], "text": "체력이 이 비율 이하인 적을 즉시 처형 (보스 제외)"},
	{"id": "blood_price", "attr": "흡수", "name": "피의 대가", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [8, 12, 18, 25, 35, 50, 70], "text": "잃은 체력에 비례해 공격력 (체력 30% 이하에서 최대)"},
	{"id": "crisis_atk", "attr": "체력", "name": "위기의 힘", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 22, 30, 42, 58, 80], "text": "잃은 체력에 비례해 공격력 (체력 30% 이하에서 최대)"},
	{"id": "crisis_rate", "attr": "체력", "name": "위기의 속도", "kind": "rarity", "unit": "%", "limit": 150.0, "values": [8, 12, 18, 25, 35, 48, 65], "text": "잃은 체력에 비례해 공격 속도 (체력 30% 이하에서 최대)"},
	{"id": "target_hp", "attr": "무속성", "name": "체력 비례 타격", "kind": "rarity", "unit": "%", "limit": 12.0, "values": [1, 2, 2, 3, 4, 5, 6], "text": "탄이 적의 현재 체력의 이 비율만큼 추가 피해 (일반 적 공격력 25배, 보스 3배까지)"},
	{"id": "big_hunter", "attr": "무속성", "name": "거물 사냥", "kind": "rarity", "unit": "%", "limit": 100.0, "values": [5, 8, 12, 17, 23, 30, 40], "text": "적의 최대 체력 300마다 이 값만큼 피해 증가 (최대 체력 900 이상에서 이 값 × 3)"},
	{"id": "body_scale", "attr": "무속성", "name": "강철 환산", "kind": "rarity", "unit": "%", "limit": 120.0, "values": [4, 6, 8, 12, 16, 22, 30], "text": "최대 체력 + 최대 보호막 100마다 공격력 (예: 합 250이면 이 값 × 2.5)"},
	{"id": "shield_scale", "attr": "방벽", "name": "보호막 환산", "kind": "rarity", "unit": "%", "limit": 120.0, "values": [4, 6, 8, 12, 16, 22, 30], "text": "최대 보호막 25당 공격력"},
	# User request 2026-10-20: a status ward for 방벽 and basic gun upgrades for 무속성.
	{"id": "barrier_ward", "attr": "방벽", "name": "상태 이상 차단", "kind": "steps", "unit": "", "limit": 1.0, "values": [1], "text": "보호막이 있는 동안 화상·장판 같은 상태 이상 피해 무효"},
	{"id": "double_tap", "attr": "무속성", "name": "연속 사격", "kind": "steps", "unit": "발", "limit": 2.0, "values": [1], "text": "한 번 쏠 때 0.08초 뒤 같은 사격을 한 번 더 (이어진 탄 피해 70%)"},
	{"id": "crit_dmg", "attr": "무속성", "name": "치명 피해", "kind": "rarity", "unit": "%", "limit": 200.0, "values": [10, 15, 22, 30, 40, 55, 75], "text": "치명타 피해 (기본 200%)"},
	{"id": "focus_rate", "attr": "무속성", "name": "연속 타격 가속", "kind": "rarity", "unit": "%", "limit": 10.0, "values": [1, 2, 2, 3, 4, 5, 7], "text": "같은 적을 이어서 맞힐 때마다 공격 속도 (최대 5중첩)"},
	{"id": "focus_fire", "attr": "무속성", "name": "집중 사격", "kind": "rarity", "unit": "%", "limit": 15.0, "values": [1, 2, 3, 4, 5, 6, 8], "text": "같은 적을 이어서 맞힐 때마다 피해 (최대 5중첩)"},
	{"id": "fire_vuln", "attr": "화염", "name": "화염 취약", "kind": "rarity", "unit": "%", "limit": 80.0, "values": [5, 8, 12, 17, 23, 30, 40], "text": "불타는 적이 받는 피해"},
]

static func line_by_id(id: String) -> Dictionary:
	for line: Dictionary in LINES:
		if line.id == id: return line
	return {}

static func number_text(value: float) -> String:
	return "%d" % int(value) if is_equal_approx(value, roundf(value)) else "%.1f" % value

## Rarity indexes (steps for step lines) the line may offer, given the total it already has.
static func allowed(line: Dictionary, current: float, level: int, owned: Dictionary = {}) -> Array[int]:
	var result: Array[int] = []
	var room := limit_of(line) - current
	if room <= 0.0001: return result
	var values: Array = line.values
	for i in values.size():
		if String(line.kind) == "rarity" and i == 6 and level < CardRules.DIVINE_LEVEL: break
		if int(owned.get(tier_key(String(line.id), i), 0)) >= int(PER_TIER[i]): # steps lines use the same counts by step
			if float(values[i]) >= room: break
			continue
		result.append(i)
		if float(values[i]) >= room: break
	return result

static func available(line: Dictionary, stats: Dictionary, owned: Dictionary, level: int) -> bool:
	if not Synergy.active(stats, String(line.attr)): return false
	return not allowed(line, float(stats.get(String(line.get("stat", line.id)), 0.0)), level, owned).is_empty()

## Rolls the rarity (or step) of `line`; `lucky` is the usual luck multiplier of the draw.
static func roll(line: Dictionary, current: float, level: int, lucky: float, rng: RandomNumberGenerator, owned: Dictionary = {}) -> int:
	var options := allowed(line, current, level, owned)
	if options.is_empty(): return -1
	var weights: Array[float] = []
	var total := 0.0
	for index: int in options:
		var weight: float
		if String(line.kind) == "rarity": weight = float(CardRules.WEIGHTS[index]) * (1.0 + maxf(0.0, lucky - 1.0) * index * 0.75)
		else: weight = float(STEP_WEIGHTS[index])
		weights.append(weight)
		total += weight
	var pick := rng.randf() * total
	for i in options.size():
		pick -= weights[i]
		if pick <= 0.0: return options[i]
	return options[options.size() - 1]

## Lines that keep their cap (2026-10-23: the rest have none -- hard to reach and harmless): damage taken, slows, invulnerability,
## execution, lifesteal and per-enemy percentages, and counts that cost frame time.
const KEEP_LIMIT := ["fire_burn", "frost_slow", "frost_chill", "frost_bullet", "frost_rate", "full_guard", "crisis_guard", "hurt_invuln", "barrier_invuln",
	"exec_pct", "lifesteal", "shock_hp", "target_hp", "focus_rate", "focus_fire", "double_tap", "barrier_ward", "frost_count", "seeker_max", "summon_count"]

static func short_text(line: Dictionary) -> String:
	var text := String(line.text)
	if text.contains(" ("): text = text.substr(0, text.find(" ("))
	return text.replace("적", "운석").replace("운석 탄", "적 탄")

static func limit_of(line: Dictionary) -> float:
	return float(line.limit) if String(line.id) in KEEP_LIMIT else INF

## The card (a Dictionary like the catalog's) for `line` at rarity/step `index`.
static func make_card(line: Dictionary, index: int, current: float) -> Dictionary:
	var value := minf(float(line.values[index]), limit_of(line) - current)
	var after := current + value
	var unit := String(line.unit)
	# Short effect; the stacking and the cap go in the grey note (user request 2026-10-23).
	var text := short_text(line)
	var description := "%s +%s%s" % [text, number_text(value), unit]
	var note := "현재 +%s → +%s" % [number_text(current), number_text(after)]
	if String(line.id) in KEEP_LIMIT: note += "  ·  최대 %s%s" % [number_text(float(line.limit)), unit]
	return {"id": "line:" + String(line.id), "name": line.name, "tier": index if String(line.kind) == "rarity" else mini(3, index),
		"effect": line.get("effect", line.id), "value": value, "description": description, "note": note, "cap": MAX_PICKS, "line": true, "attr": line.attr, "line_id": line.id, "line_index": index}

## The attribute group of a catalog card: its first family mark, or neutral.
static func group_of(card: Dictionary) -> String:
	var tags := Synergy.tags_of(card)
	return NEUTRAL if tags.is_empty() else String(tags[0])

## Draw odds in percent for every group, for the chosen attribute. Seven attributes at 5, neutral at 40, the chosen one +25.
static func odds(chosen: String) -> Dictionary:
	var weights := {}
	var total := 0.0
	for group: String in GROUPS:
		var weight: float = NEUTRAL_WEIGHT if group == NEUTRAL else BASE_WEIGHT
		if group == chosen: weight += CHOSEN_BONUS
		weights[group] = weight
		total += weight
	for group: String in GROUPS: weights[group] = weights[group] / total * 100.0
	return weights

## Draws `count` distinct cards: first an attribute group by the odds (groups without anything to offer drop out),
## then an entry inside it. Old cards keep their rarity weights inside the group; a line weighs as much as an average
## old card and rolls its rarity when chosen.
static func draw(pool: Array[Dictionary], stats: Dictionary, owned: Dictionary, level: int, chosen: String, lucky: float, count: int, rng: RandomNumberGenerator, with_lines: bool = true) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var taken := {}
	var group_odds := odds(chosen)
	while result.size() < count:
		var entries := {}
		for group: String in GROUPS: entries[group] = []
		for card: Dictionary in pool:
			if not taken.has(card.id) and Synergy.card_allowed(stats, card): entries[group_of(card)].append({"card": card})
		if with_lines:
			for line: Dictionary in LINES:
				if not taken.has("line:" + String(line.id)) and available(line, stats, owned, level): entries[line.attr].append({"line": line})
		var weights := {}
		var total := 0.0
		for group: String in GROUPS:
			var list: Array = entries[group]
			if list.is_empty(): continue
			weights[group] = float(group_odds[group])
			total += float(weights[group])
		if total <= 0.0: break
		var roll_value := rng.randf() * total
		var group_pick := ""
		for group: String in weights:
			group_pick = group
			roll_value -= float(weights[group])
			if roll_value <= 0.0: break
		var list: Array = entries[group_pick]
		var old: Array[Dictionary] = []
		for entry: Dictionary in list:
			if entry.has("card"): old.append(entry.card)
		var counts := CardRules.counts_for(old)
		var tier_weights := CardRules.distribution(counts, lucky)
		var entry_weights: Array[float] = []
		var entry_total := 0.0
		for entry: Dictionary in list:
			var weight := 1.0
			if entry.has("card"):
				var tier := int(entry.card.tier)
				weight = float(old.size()) * tier_weights[tier] / maxf(1.0, float(counts[tier]))
			entry_weights.append(weight)
			entry_total += weight
		var pick := rng.randf() * entry_total
		var chosen_entry: Dictionary = list[list.size() - 1]
		for i in list.size():
			pick -= entry_weights[i]
			if pick <= 0.0:
				chosen_entry = list[i]
				break
		if chosen_entry.has("card"):
			result.append(chosen_entry.card)
			taken[chosen_entry.card.id] = true
		else:
			var line: Dictionary = chosen_entry.line
			var current := float(stats.get(String(line.get("stat", line.id)), 0.0))
			var index := roll(line, current, level, lucky, rng, owned)
			taken["line:" + String(line.id)] = true
			if index < 0: continue
			result.append(make_card(line, index, current))
	return result
