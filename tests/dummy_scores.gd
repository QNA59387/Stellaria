extends SceneTree
## Adds five clearly named dummy records to this PC's ranking (user request 2026-10-24, to see the list filled).
##   godot --headless --path . -s tests/dummy_scores.gd
const Store = preload("res://scripts/meta/score_store.gd")

func _initialize() -> void:
	var store := Store.new("user://scores.json")
	var ships := ["orion", "flare", "splitter", "titan", "swift"]
	for i in 5:
		var result: Dictionary = store.save("PC더미%d" % (i + 1), 52000 - i * 9000, 420.0 - i * 55.0, "dummy-local-%d" % (i + 1),
			{"level": 22 - i * 3, "kills": 640 - i * 90, "max_combo": 310 - i * 45, "ship": ships[i], "mid_boss_kills": 1 if i < 3 else 0, "final_boss_kills": 1 if i == 0 else 0})
		print("LOCAL ", i + 1, " ", result.ok)
	quit()
