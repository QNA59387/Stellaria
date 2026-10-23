extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const CardValue = preload("res://scripts/core/card_value.gd")
func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	for ship in ["orion","flare","splitter","titan","swift","piercer"]:
		var s = State.new(); s.setup(catalog, 1); s.apply_ship(ship)
		var m := CardValue.metrics(s)
		print("SHIP %-9s single=%6.1f crowd=%6.1f ehp=%6.0f speed=%.2f dash=%d" % [ship, m.single, m.crowd, m.ehp, 1.0 + s.stat("speed"), int(s.max_stamina() / 20.0)])
	quit()
