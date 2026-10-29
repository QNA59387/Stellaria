extends SceneTree
## Meteor steering, seen (2026-10-29): a crowd with a 강화 and a 방패 meteor and ranged ones, pictured at 0, 4 and 8 s to
## validation/meteor_ai_N.png (window-only check).
var run: Node
var frame := 0
var shot := 0
var started := 0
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
		s.player = Vector2(640, 560)
		for k in [10, 23, 6, 7, 8, 22, 0, 0, 1, 2, 0, 1]:
			var e: Dictionary = s.spawn_enemy(Vector2(400 + randf() * 480, 120 + randf() * 120), k)
			e.hp = 1e7; e.max_hp = 1e7
		started = Time.get_ticks_msec()
	if frame > 5:
		for e: Dictionary in s.enemies: e.attack = maxf(float(e.get("attack", 0.0)), 0.5)
		var t := Time.get_ticks_msec() - started
		if t >= shot * 4000:
			root.get_texture().get_image().save_png("res://validation/meteor_ai_%d.png" % shot)
			shot += 1
			if shot == 3:
				print("METEOR_AI_CAPTURE done")
				return true
	return false
