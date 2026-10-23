extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	for id in ["orion","flare","splitter","titan","swift","piercer"]:
		var s = State.new(); s.setup(catalog, 1); s.apply_ship(id)
		print("%s hp=%d/%d shield=%d stat_shield=%d atk=%.2f" % [id, s.hp, s.max_hp, s.shield, s.stat("shield"), s.attack_damage()])
	quit()
