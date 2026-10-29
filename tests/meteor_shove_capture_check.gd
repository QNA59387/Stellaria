extends SceneTree
## Shoves, seen (2026-10-29): a 돌진 charging through a row of meteors near the right edge; pictures as it passes and as they hit
## the wall (window-only check). validation/shove_N.png
var run: Node
var frame := 0
var ram: Dictionary
var shot := 0
var t0 := 0
func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func _process(_dt: float) -> bool:
	frame += 1
	var s: RefCounted = run.state
	if frame == 5:
		var app := root.get_node("App"); app.show_fps = false; app.fps_mode = "off"
		s.spawning = false; s.hp = 1e6; s.max_hp = 1e6; s.tutorial_safe = true; s.invincible = 1e9
		s.player = Vector2(640, 600)
		for i in 5:
			var r: Dictionary = s.spawn_enemy(Vector2(820 + i * 70, 260 + (i % 2) * 40), 0); r.entered = true; r.speed = 0.0; r.attack = 999.0
		ram = s.spawn_enemy(Vector2(500, 280), 4); ram.entered = true; ram.hp = 1e7; ram.max_hp = 1e7
		ram.dash = 0.6; ram.velocity = Vector2(1100, 0); ram.warning = 0.0; ram.attack = 999.0
		t0 = Time.get_ticks_msec()
	if frame > 5:
		var t := Time.get_ticks_msec() - t0
		if (shot == 0 and t > 180) or (shot == 1 and t > 420) or (shot == 2 and t > 700):
			root.get_texture().get_image().save_png("res://validation/shove_%d.png" % shot)
			shot += 1
		if shot >= 3:
			print("SHOVE_CAPTURE done")
			return true
	return false
