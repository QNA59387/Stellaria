extends SceneTree
## The death sequence at several moments. Run without a window (see TEST_PROTOCOL section 9).
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "dt"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	for k in [0, 1, 2, 4, 6, 10]: s.spawn_enemy(Vector2(300 + 120 * k % 700, 180 + 70 * (k % 4)), k)
	s.player = Vector2(640, 380)
	await process_frame
	s.hp = 1.0
	s.shield = 0.0
	s.hurt(500.0, true)
	var marks := [0.04, 0.2, 0.45, 0.8, 1.3, 1.9, 2.4]
	var begun := Time.get_ticks_msec()
	for mark: float in marks:
		while float(Time.get_ticks_msec() - begun) / 1000.0 < mark: await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_viewport().get_texture().get_image()
		if image != null: image.save_png("res://validation/%s-t%d.png" % [prefix, int(mark * 100)])
	print("CAPTURED dying=", s.dying)
	quit()
