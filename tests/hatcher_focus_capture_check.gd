extends SceneTree
## 소환 focus, seen (2026-10-29): a plain and an infected 소환 out of satellites, pictured mid-focus (window-only check).
var run: Node
var frame := 0
func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func _process(_dt: float) -> bool:
	frame += 1
	var s: RefCounted = run.state
	if frame == 5:
		var app := root.get_node("App"); app.show_fps = false; app.fps_mode = "off"
		s.spawning = false; s.hp = 1e6; s.max_hp = 1e6; s.tutorial_safe = true
		var a: Dictionary = s.spawn_enemy(Vector2(460, 300), 21); a.hp = 1e7; a.max_hp = 1e7; a.hatch_count = 5
		var b: Dictionary = s.spawn_enemy(Vector2(820, 300), 21); b.hp = 1e7; b.max_hp = 1e7
		b.infected = true; s.SpecialEnemies.apply_infected(b); b.infected_hatch_charges = 0; b.infected_focus_hold = true
	if frame == 5 + 70:
		root.get_texture().get_image().save_png("res://validation/hatcher_focus.png")
		print("HATCHER_CAPTURE saved")
		return true
	return false
