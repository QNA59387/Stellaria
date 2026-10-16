extends SceneTree
## The experience gem grades, the new ships in play and the ultimate gauge, in a real window. Run with a timeout.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/gem_capture.gd -- <prefix>

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "gem"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "swift"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.hp = 1e6; s.max_hp = 1e6
	var values := [4, 9, 20, 45, 150]
	for i in values.size(): s.gems.append({"pos": Vector2(500 + i * 70, 300), "value": values[i], "velocity": Vector2.ZERO, "attract": 0.0})
	s.add_ult(100.0)
	s.xp = int(s.next_xp * 0.6)
	await create_timer(0.9).timeout
	await shot(prefix + "-gems")
	run.queue_free()
	await process_frame
	for id: String in ["flare", "titan", "piercer"]:
		root.get_node("App").selected_ship = id
		var r2: Node = load("res://scenes/run.tscn").instantiate()
		root.add_child(r2)
		await process_frame
		r2.state.spawning = false
		await create_timer(0.5).timeout
		await shot("%s-play-%s" % [prefix, id])
		r2.queue_free()
		await process_frame
	quit()
