extends RefCounted
## Port of reference/arcade/badges.py and of the record assembled in main.py save().
## Badge definitions (12 families, five thresholds each) come from data/source_catalog.json.
## Pure functions: no file access, no UI.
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
		"level": int(s.level), "started_at": s.started_at, "ended_at": s.ended_at,
		"damage": int(s.total_damage), "kills": int(s.kills), "healed": int(s.healed),
		"legendary": counts[4], "mythic": counts[5], "divine": counts[6],
	}
	var metrics := run_metrics(s)
	for key: String in ["score", "elapsed", "level", "kills", "damage"]: metrics.erase(key)
	meta.merge(metrics)
	meta["badges"] = run_badges
	meta["badge_orders"] = badge_orders
	return meta

static func participant_name(student_id: String, player_name: String) -> String:
	# main.py save(): the five-digit ID and the trimmed name, joined by one space.
	return (student_id + " " + player_name.strip_edges()).strip_edges()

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
