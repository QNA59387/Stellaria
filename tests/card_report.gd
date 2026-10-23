extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const CardValue = preload("res://scripts/core/card_value.gd")
func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	var ships := ["orion","flare","splitter","titan","swift","piercer"]
	var rows := {}
	for ship in ships:
		var s = State.new(); s.setup(catalog, 1); s.apply_ship(ship); s.elapsed = 240.0; s.level = 10
		for card in s.pool:
			var r := CardValue.evaluate(s, card)
			if not rows.has(card.id): rows[card.id] = {"card": card, "scores": []}
			rows[card.id].scores.append(float(r.score))
	var ids: Array = rows.keys()
	ids.sort_custom(func(a, b): return int(rows[a].card.tier) * 1000 - roundi(_avg(rows[a].scores)) < int(rows[b].card.tier) * 1000 - roundi(_avg(rows[b].scores)))
	for id in ids:
		var row = rows[id]
		var parts := PackedStringArray()
		for v in row.scores: parts.append("%5.1f" % v)
		print("T%d %-20s %-10s avg=%6.1f  [%s]" % [int(row.card.tier), id, row.card.name, _avg(row.scores), " ".join(parts)])
	quit()
func _avg(a: Array) -> float:
	var t := 0.0
	for v in a: t += v
	return t / maxf(1, a.size())
