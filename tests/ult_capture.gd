extends SceneTree
## Looks at the ultimates in a real window. Run with a timeout.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/ult_capture.gd -- <prefix>

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "ult"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	for id: String in (["titan"] if prefix == "fortressmax" else ["orion", "flare", "splitter", "titan", "swift", "piercer"]):
		root.get_node("App").selected_ship = id
		var run: Node = load("res://scenes/run.tscn").instantiate()
		root.add_child(run)
		await process_frame
		var s: RefCounted = run.state
		s.spawning = false
		s.hp = 1e6; s.max_hp = 1e6
		for k in 8: s.spawn_enemy(Vector2(480 + (k % 4) * 110, 250 + int(k / 4) * 110), 2).hp = 5000.0
		await create_timer(0.3).timeout
		s.add_ult(1000.0) # charge rates differ per ship
		s.try_ultimate()
		if prefix == "fortressmax": s.ult_absorbed = 1.0e9 # 철벽 요새 at 1000%
		await create_timer(0.35).timeout
		await shot("%s-%s" % [prefix, id])
		run.queue_free()
		await process_frame
	quit()
