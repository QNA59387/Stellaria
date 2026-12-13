extends RefCounted
## Port of reference/arcade/badges.py and of the record assembled in main.py save().
## Badge definitions (12 families, five thresholds each) come from data/source_catalog.json.
## Pure functions: no file access, no UI.
const Difficulty = preload("res://scripts/core/difficulty.gd")
const TIME_METRICS := ["elapsed", "mid_boss_time", "final_boss_time"]
const SPECIAL_TIER := 5

static func run_metrics(s: RefCounted) -> Dictionary:
	# badges.run_metrics(game)
	return {
		"score": int(s.score), "elapsed": snappedf(s.elapsed, 0.01), "kills": int(s.kills),
		"damage": int(s.total_damage), "max_combo": int(s.max_combo),
		"mid_boss_time": s.mid_boss_time, "final_boss_time": s.final_boss_time,
		"rush_kills": int(s.rush_kills), "chests_opened": int(s.chests_opened),
		"high_cards": int(s.high_cards), "powers_collected": int(s.powers_collected), "level": int(s.level),
	}

static func tier_for(badge: Dictionary, value: Variant) -> int:
	if value == null: return 0
	var tier := 0
	var thresholds: Array = badge.thresholds
	for i in thresholds.size():
		var reached: bool = float(value) <= float(thresholds[i]) if bool(badge.lower_is_better) else float(value) >= float(thresholds[i])
		if reached: tier = i + 1
	return tier

static func evaluate(badges: Array, metrics: Dictionary) -> Dictionary:
	var result := {}
	for badge: Dictionary in badges: result[badge.id] = tier_for(badge, metrics.get(badge.metric))
	return result

static func format_value(badge: Dictionary, value: Variant) -> String:
	if value == null: return "미달성"
	if String(badge.metric) in TIME_METRICS: return fixed1(float(value)) + "초"
	return with_commas(int(value))

static func next_requirement(badge: Dictionary, tier: int) -> String:
	if tier >= SPECIAL_TIER: return "최고 등급 달성"
	var need: Variant = badge.thresholds[tier]
	return "%s초 이내" % number_text(need) if bool(badge.lower_is_better) else "%s 이상" % with_commas(int(need))

static func assign_red_orders(badges: Array, current: Dictionary, rows: Array, participant: String) -> Dictionary:
	# The special-badge ordinal is acquisition order (by save date, then id), never the metric ranking.
	var ordered := rows.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left := [String(a.get("date", "")), String(a.get("id", ""))]
		var right := [String(b.get("date", "")), String(b.get("id", ""))]
		return left < right)
	var result := {}
	for badge: Dictionary in badges:
		if int(current.get(badge.id, 0)) < SPECIAL_TIER: continue
		var prior: Array = []
		for row: Dictionary in ordered:
			var stored: Variant = row.get("badges")
			var tier := int(stored.get(badge.id, 0)) if stored is Dictionary else 0
			if tier >= SPECIAL_TIER and not prior.has(row.get("name")): prior.append(row.get("name"))
		result[badge.id] = prior.find(participant) + 1 if prior.has(participant) else prior.size() + 1
	return result

static func row_metric(row: Dictionary, badge: Dictionary) -> Variant:
	# Saved rows keep survival time under "time" (main.py row_metric).
	var key := String(badge.metric)
	return row.get("time" if key == "elapsed" else key)

static func row_badges(badges: Array, row: Dictionary) -> Dictionary:
	var stored: Variant = row.get("badges")
	if stored is Dictionary and not stored.is_empty(): return stored
	var metrics := {}
	for badge: Dictionary in badges: metrics[badge.metric] = row_metric(row, badge)
	return evaluate(badges, metrics)

static func row_has_special(badges: Array, row: Dictionary) -> bool:
	for tier: Variant in row_badges(badges, row).values():
		if int(tier) >= SPECIAL_TIER: return true
	return false

static func record_meta(s: RefCounted, run_badges: Dictionary, badge_orders: Dictionary, card_tiers: Dictionary) -> Dictionary:
	# main.py save(): everything stored next to id/name/score/time/date.
	# `card_tiers` maps card id -> tier for the cards the source knows (BY_ID).
	var counts := {4: 0, 5: 0, 6: 0}
	for id: Variant in s.owned:
		var tier := int(card_tiers.get(id, -1))
		if counts.has(tier): counts[tier] += 1
	var meta := {
		"ship": String(s.ship_id) if String(s.ship_id) != "" else "orion", "level": int(s.level), "started_at": s.started_at, "ended_at": s.ended_at,
		"damage": int(s.total_damage), "kills": int(s.kills), "healed": int(s.healed),
		"legendary": counts[4], "mythic": counts[5], "divine": counts[6],
		# P0-03: rankings are split by difficulty; a run object without one (old tests, old saves) counts as normal.
		"difficulty": Difficulty.safe_id(s.get("difficulty_id")) if s.get("difficulty_id") is String else Difficulty.DEFAULT,
	}
	var metrics := run_metrics(s)
	for key: String in ["score", "elapsed", "level", "kills", "damage"]: metrics.erase(key)
	meta.merge(metrics)
	meta["badges"] = run_badges
	meta["badge_orders"] = badge_orders
	return meta

# ---------------------------------------------------------------------------------------
# Event badge set (user decision 2026-10-13). The twelve source families above stay for the
# source comparisons; the game shows these five with bronze, silver and gold only. Gold
# carries its acquisition order (#n), as the source's special grade did.
const BOSS_GOLD_SECONDS := 150.0 # 120 until 2026-10-29: the final boss has 30000 HP since
const GOLD := 3
const EVENT_TIER_NAMES := ["미획득", "동", "은", "금"]
## Eased 2026-10-29 (user: "조건이 너무 빡세"): from the recent records, kills gold (900) and combo silver / gold (300 / 700) were out of
## reach and survival gold (600) nearly so; score was already within reach and stays.
const EVENT_BADGES := [
	{"id": "score", "name": "최고 점수", "metric": "score", "thresholds": [10000, 70000, 140000], "lower_is_better": false, "description": "한 번의 출격에서 획득한 최종 점수입니다."},
	{"id": "survival", "name": "생존 시간", "metric": "elapsed", "thresholds": [150, 360, 480], "lower_is_better": false, "description": "출격해서 버틴 시간입니다."},
	{"id": "kills", "name": "운석 파괴", "metric": "kills", "thresholds": [100, 350, 600], "lower_is_better": false, "description": "파괴한 운석의 수입니다."},
	{"id": "combo", "name": "최고 콤보", "metric": "max_combo", "thresholds": [40, 150, 300], "lower_is_better": false, "description": "피해 없이 이어 간 가장 긴 연속 처치입니다."},
	{"id": "boss", "name": "보스 격파", "metric": "boss_stage", "thresholds": [1, 2, 3], "lower_is_better": false, "description": "중간 보스, 최종 보스, 그리고 최종 보스 신속 격파입니다."},
]
const BOSS_STAGE_TEXT := ["미격파", "중간 보스 격파", "최종 보스 격파", "최종 보스 신속 격파"]

## 0 none, 1 mid boss defeated, 2 final boss defeated, 3 final boss defeated within the limit.
static func boss_stage(mid_time: Variant, final_time: Variant) -> int:
	if final_time != null: return 3 if float(final_time) <= BOSS_GOLD_SECONDS else 2
	return 1 if mid_time != null else 0

static func event_run_metrics(s: RefCounted) -> Dictionary:
	var metrics := run_metrics(s)
	metrics["boss_stage"] = boss_stage(metrics.mid_boss_time, metrics.final_boss_time)
	return metrics

## Saved rows keep survival time under "time"; grades are always computed from the numbers.
static func event_row_metrics(row: Dictionary) -> Dictionary:
	return {"score": int(row.get("score", 0)), "elapsed": float(row.get("time", 0)), "kills": int(row.get("kills", 0)),
		"max_combo": int(row.get("max_combo", 0)), "mid_boss_time": row.get("mid_boss_time"), "final_boss_time": row.get("final_boss_time"),
		"boss_stage": boss_stage(row.get("mid_boss_time"), row.get("final_boss_time"))}

static func event_run_badges(s: RefCounted) -> Dictionary:
	return evaluate(EVENT_BADGES, event_run_metrics(s))

static func event_row_badges(row: Dictionary) -> Dictionary:
	return evaluate(EVENT_BADGES, event_row_metrics(row))

static func event_value(badge: Dictionary, metrics: Dictionary) -> String:
	if String(badge.metric) == "boss_stage":
		var stage := int(metrics.get("boss_stage", 0))
		return BOSS_STAGE_TEXT[stage] + ("" if stage < 2 else " (%s초)" % fixed1(float(metrics.final_boss_time)))
	return format_value(badge, metrics.get(badge.metric))

static func event_condition(badge: Dictionary, index: int) -> String:
	if String(badge.metric) == "boss_stage":
		return ["중간 보스 격파", "최종 보스 격파", "최종 보스를 %s초 안에 격파" % number_text(BOSS_GOLD_SECONDS)][index]
	if String(badge.metric) == "elapsed": return "%s초 이상" % number_text(badge.thresholds[index])
	return "%s 이상" % with_commas(int(badge.thresholds[index]))

static func event_next(badge: Dictionary, tier: int) -> String:
	return "최고 등급 달성" if tier >= GOLD else event_condition(badge, tier)

## Gold ordinal per badge: the participant's place among the distinct names that hold gold in
## that badge, in order of saving (date, then id). A new holder gets the next number.
static func gold_orders(current: Dictionary, rows: Array, participant: String) -> Dictionary:
	var ordered := rows.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [String(a.get("date", "")), String(a.get("id", ""))] < [String(b.get("date", "")), String(b.get("id", ""))])
	var result := {}
	for badge: Dictionary in EVENT_BADGES:
		if int(current.get(badge.id, 0)) < GOLD: continue
		var prior: Array = []
		for row: Dictionary in ordered:
			if int(event_row_badges(row).get(badge.id, 0)) >= GOLD and not prior.has(row.get("name")): prior.append(row.get("name"))
		result[badge.id] = prior.find(participant) + 1 if prior.has(participant) else prior.size() + 1
	return result

static func fixed1(value: float) -> String:
	# Python f"{value:.1f}": an exact half (11.25) goes to the even digit (11.2); Godot's %.1f rounds it up.
	var scaled := value * 10.0
	var tenths := roundf(scaled)
	if absf(scaled - floorf(scaled)) == 0.5: tenths = floorf(scaled) if int(floorf(scaled)) % 2 == 0 else floorf(scaled) + 1.0
	return "%.1f" % (tenths / 10.0)

static func with_commas(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

static func number_text(value: Variant) -> String:
	# Python "{:g}" for the whole numbers used as thresholds.
	return str(int(value)) if float(value) == floorf(float(value)) else str(float(value))
