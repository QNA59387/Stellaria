extends SceneTree
## P5-04 hidden capture (not in the suite): one crystal of each of the seven grades on the field, left to right 일반 … 신성
## (validation/xp_grades_field.png). Needs a renderer: xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tests/xp_grades_capture.gd
const XpArt = preload("res://scripts/ui/xp_art.gd")
func _initialize() -> void: call_deferred("go")
func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var app := root.get_node("App"); app.ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 10: await process_frame
	var s = run.state
	s.spawning = false; s.invincible = 1e9; s.enemies.clear(); s.treasure_next = INF
	s.player = Vector2(640, 640)
	for k in XpArt.GRADES:
		s.gems.append({"pos": Vector2(220 + k * 140, 330), "value": 10, "units": float(XpArt.UNIT_CUTS[k]) + 1.0, "age": 0.0, "velocity": Vector2.ZERO, "attract": 0.0})
	for i in 20: await process_frame
	for gem: Dictionary in s.gems: gem.velocity = Vector2.ZERO
	await RenderingServer.frame_post_draw
	var size := root.get_texture().get_size()
	var scale := float(size.x) / 1280.0
	root.get_texture().get_image().get_region(Rect2i(Vector2i(Vector2(120, 250) * scale), Vector2i(Vector2(1040, 160) * scale))).save_png("res://validation/xp_grades_field.png")
	print("XP_GRADES_CAPTURE saved")
	quit()
