extends SceneTree
## The cutter alone with the aim on it (outline check). Run without a window.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "ro"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "splitter"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6; s.spawning = false; s.shield = 1e6
	s.player = Vector2(260, 600)
	var e: Dictionary = s.spawn_enemy(Vector2(640, 300), 26)
	e.rush_entry = Vector2.ZERO; e.rush_stage = "chase"; e.rush_timer = 1e9
	e.pos = Vector2(640, 300); e.velocity = Vector2(-40, 20) * 0.5; e.warning = 0.0
	for i in 20:
		if run.modal_kind == "pause": run._resume()
		s.invincible = 5.0; s.fire_timer = 1e9
		s.player = Vector2(260, 600)
		e.pos = Vector2(640, 300); e.velocity = Vector2(-30, 14)
		await create_timer(0.03).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://validation/%s-cutter.png" % prefix)
	print("CAPTURED target ", s.target_id, " id ", e.id)
	quit()
