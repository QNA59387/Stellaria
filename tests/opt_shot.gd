extends SceneTree
## Optimisation check (2026-10-29): one frame of ordinary play -- a comet's trail, an aimed meteor's outline, a hit flash and an
## infected meteor -- saved to validation/opt_shot.png.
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
		s.spawning = false
		s.hp = 1e6; s.max_hp = 1e6
		for k in [20, 0, 1, 23, 16]:
			var e: Dictionary = s.spawn_enemy(Vector2(300 + 180 * s.enemies.size(), 260), k, k == 23)
			e.hp = 1e9; e.max_hp = 1e9
	if frame > 5 and frame % 30 == 0 and s.enemies.size() > 1:
		run.get_node("World").hit_glow[int(s.enemies[1].id)] = 0.24
	if frame == 160:
		root.get_texture().get_image().save_png("res://validation/opt_shot.png")
		print("OPT_SHOT saved")
		return true
	return false
