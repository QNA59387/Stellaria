extends SceneTree
## The cutter's dash and the trail behind it. Run without a window.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "rs"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6; s.spawning = false; s.shield = 1e6
	s.player = Vector2(640, 420)
	var e: Dictionary = s.spawn_enemy(Vector2.INF, 26)
	var saved := 0
	var waited := 0.0
	while saved < 5 and waited < 14.0:
		if run.modal_kind == "pause": run._resume()
		s.invincible = 9.0; s.fire_timer = 1e9
		s.player = Vector2(640, 420)
		await create_timer(0.05).timeout
		waited += 0.05
		if String(e.get("rush_stage", "")) in ["dash", "approach"] and Rect2(60, 60, 1160, 600).has_point(e.pos) and Vector2(e.velocity).length() > 1000.0:
			await RenderingServer.frame_post_draw
			var image := root.get_viewport().get_texture().get_image()
			if image != null: image.save_png("res://validation/%s-dash%d.png" % [prefix, saved])
			saved += 1
			await create_timer(0.02).timeout
	print("CAPTURED ", saved, " stage ", e.get("rush_stage"))
	quit()
