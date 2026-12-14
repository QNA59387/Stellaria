extends RefCounted
## Lightweight run telemetry used by PerfRecorder.  It samples owned cards at
## the same 0.5 s cadence as the profiler, so it does not add per-frame card
## scans.  The JSON is diagnostic data, never gameplay state.

var cards: Dictionary = {}
var last_damage: Dictionary = {}
## 2026-10-28 (Claude): the owned set as time segments [{"ids": [...], "seconds": s}] -- O(cards) a sample instead of building every
## pair's string twice a second; pair times are worked out once at export.
var segments: Array[Dictionary] = []

func sample(s: RefCounted, seconds: float) -> void:
	if seconds <= 0.0: return
	var definitions := _definitions(s)
	var owned_ids: Array[String] = []
	var by_effect := {} # effect -> ids holding it, for sharing that source's damage
	for raw_id: Variant in s.owned:
		var id := String(raw_id)
		var count := int(s.owned[raw_id])
		if count <= 0: continue
		owned_ids.append(id)
		var definition: Dictionary = definitions.get(id, {"id": id, "name": id, "effect": id, "tier": -1})
		var row: Dictionary = cards.get(id, {"id": id, "name": String(definition.get("name", id)), "effect": String(definition.get("effect", id)),
			"tier": int(definition.get("tier", -1)), "copies": count, "first_seen": float(s.elapsed), "owned_seconds": 0.0,
			"condition_seconds": 0.0, "condition_strength_sum": 0.0, "samples": 0, "damage": 0.0})
		row.copies = count
		row.owned_seconds = float(row.owned_seconds) + seconds
		row.samples = int(row.samples) + 1
		var condition := condition_state(s, String(row.effect))
		row.condition_kind = String(condition.kind)
		if bool(condition.active): row.condition_seconds = float(row.condition_seconds) + seconds
		row.condition_strength_sum = float(row.condition_strength_sum) + float(condition.strength)
		cards[id] = row
		var holders: Array = by_effect.get(String(row.effect), [])
		holders.append(id)
		by_effect[String(row.effect)] = holders
	# Damage (2026-10-28 fix): the damage book is keyed by the source of each hit (main, seeker, incendiary, chain ...). A card whose
	# effect is such a source gets that source's new damage, shared by copies among every owned card with the same effect (it all
	# went to the first one before). A plain stat card (공격력, 공속 ...) has no source of its own: it is marked "stat", not 0 damage.
	for effect: String in by_effect:
		var holders: Array = by_effect[effect]
		var measured: bool = s.damage_book.has(effect)
		var source_total := float(s.damage_book.get(effect, 0.0))
		var delta := maxf(0.0, source_total - float(last_damage.get(effect, 0.0)))
		last_damage[effect] = source_total
		var copies := 0
		for id: String in holders: copies += int(cards[id].copies)
		for id: String in holders:
			var row: Dictionary = cards[id]
			if measured: row.damage_kind = "source"
			elif not row.has("damage_kind"): row.damage_kind = "stat"
			row.damage = float(row.damage) + delta * float(row.copies) / float(maxi(1, copies))
	owned_ids.sort()
	if segments.is_empty() or segments[segments.size() - 1].ids != owned_ids:
		segments.append({"ids": owned_ids, "from": float(s.elapsed), "seconds": 0.0})
	segments[segments.size() - 1].seconds = float(segments[segments.size() - 1].seconds) + seconds

func export() -> Dictionary:
	var rows: Array[Dictionary] = []
	for id: String in cards:
		var row: Dictionary = cards[id].duplicate(true)
		var owned_time := maxf(0.001, float(row.owned_seconds))
		row.condition_pct = snappedf(100.0 * float(row.condition_seconds) / owned_time, 0.01)
		row.average_condition_strength = snappedf(float(row.condition_strength_sum) / maxf(1.0, float(row.samples)), 0.001)
		row.damage = snappedf(float(row.damage), 0.01)
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.first_seen) < float(b.first_seen))
	return {"cards": rows, "combination_seconds": combinations(), "owned_segments": segments.duplicate(true)}

## Seconds each pair of cards was owned together, worked out from the segments.
func combinations() -> Dictionary:
	var result := {}
	for segment: Dictionary in segments:
		var ids: Array = segment.ids
		for i in ids.size():
			for j in range(i + 1, ids.size()):
				var key := "%s + %s" % [ids[i], ids[j]]
				result[key] = float(result.get(key, 0.0)) + float(segment.seconds)
	return result

static func condition_state(s: RefCounted, effect: String) -> Dictionary:
	var hp_ratio: float = clampf(float(s.hp) / maxf(1.0, float(s.max_hp)), 0.0, 1.0)
	match effect:
		"full_atk", "full_guard": return {"kind": "full_health", "active": hp_ratio >= 0.999, "strength": 1.0 if hp_ratio >= 0.999 else 0.0}
		"crisis_guard": return {"kind": "health_below_30", "active": hp_ratio < 0.3, "strength": 1.0 if hp_ratio < 0.3 else 0.0}
		"crisis_atk", "crisis_rate", "blood_price":
			var strength: float = s.Synergy.missing_part(s)
			return {"kind": "missing_health", "active": strength > 0.001, "strength": strength}
		"combo_atk":
			var strength: float = s.Synergy.combo_part(s)
			return {"kind": "combo_scaling", "active": strength > 0.001, "strength": strength}
		"score_rate":
			var strength: float = s.Synergy.score_part(s)
			return {"kind": "score_scaling", "active": strength > 0.001, "strength": strength}
		"barrier_power", "barrier_atk", "barrier_ward":
			var up: bool = float(s.shield) > 0.0 and float(s.shield_lock) <= 0.0
			return {"kind": "shield_up", "active": up, "strength": 1.0 if up else 0.0}
		"focus_fire", "focus_rate":
			var stacks: float = float(s.focus_stacks)
			return {"kind": "same_target_stacks", "active": stacks > 0.0, "strength": stacks / maxf(1.0, float(s.Synergy.FOCUS_MAX))}
		"closeshot":
			var close := false
			for e: Dictionary in s.enemies:
				if e.hp > 0.0 and s.player.distance_to(e.pos) < 260.0: close = true; break
			return {"kind": "enemy_within_260", "active": close, "strength": 1.0 if close else 0.0}
		"boss":
			var boss_up: bool = not s.BossFlow.current(s).is_empty()
			return {"kind": "boss_present", "active": boss_up, "strength": 1.0 if boss_up else 0.0}
		"fire_blast", "fire_spread", "fire_chain":
			var burning := false
			for e: Dictionary in s.enemies:
				if e.hp > 0.0 and float(e.get("burn_time", 0.0)) > 0.0: burning = true; break
			return {"kind": "burning_enemy_present", "active": burning, "strength": 1.0 if burning else 0.0}
		"frost_shatter", "frost_brittle":
			var chilled: bool = not s.fields.is_empty()
			return {"kind": "frost_field_present", "active": chilled, "strength": 1.0 if chilled else 0.0}
		# 2026-10-28: conditions that were counted as always on.
		"weakpoint":
			var exposed := false
			for e: Dictionary in s.enemies:
				if e.hp > 0.0 and float(e.get("exposed_until", 0.0)) > float(s.elapsed): exposed = true; break
			return {"kind": "marked_target_present", "active": exposed, "strength": 1.0 if exposed else 0.0}
		"big_hunter":
			var biggest := 0.0
			for e: Dictionary in s.enemies:
				if e.hp > 0.0: biggest = maxf(biggest, float(e.max_hp))
			var scale: float = clampf(biggest / 300.0, 0.0, 3.0) / 3.0
			return {"kind": "large_enemy_present", "active": scale > 0.0, "strength": scale}
		"target_hp", "shock_hp":
			var healthy := false
			for e: Dictionary in s.enemies:
				if e.hp > 0.0 and float(e.hp) > float(e.max_hp) * 0.5: healthy = true; break
			return {"kind": "healthy_enemy_present", "active": healthy, "strength": 1.0 if healthy else 0.0}
		"exec_pct", "execute":
			var low := false
			for e: Dictionary in s.enemies:
				if e.hp > 0.0 and float(e.hp) < float(e.max_hp) * 0.3: low = true; break
			return {"kind": "low_enemy_present", "active": low, "strength": 1.0 if low else 0.0}
		"hack", "hack_time", "hack_power", "hack_max", "hack_bounce", "hack_blast", "hack_need":
			var hacked := 0
			for e: Dictionary in s.enemies:
				if e.hp > 0.0 and int(e.get("hacked_left", 0)) > 0: hacked += 1
			return {"kind": "hacked_enemy_present", "active": hacked > 0, "strength": minf(1.0, float(hacked) / maxf(1.0, 1.0 + s.stat("hack_max")))}
	return {"kind": "unconditional_or_event", "active": true, "strength": 1.0}

static func _definitions(s: RefCounted) -> Dictionary:
	var result := {}
	for card: Dictionary in s.pool + s.special_pool: result[String(card.id)] = card
	for line: Dictionary in s.CardLines.LINES:
		result["line:" + String(line.id)] = {"id": "line:" + String(line.id), "name": String(line.name), "effect": String(line.get("effect", line.id)), "tier": -1}
	return result
