extends SceneTree
## Looks at the damage indicators in a real window. Run with a timeout.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/damage_capture.gd -- <prefix>

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "dmg"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "flare"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.hp = 1e6; s.max_hp = 1e6
	s.stats["crit"] = 0.5
	s.stats["shock_shot"] = 1.0
	s.stats["incendiary"] = 1.0
	s.stats["damage"] = 2.0
	for k in 9: s.spawn_enemy(Vector2(560 + (k % 3) * 120, 250 + int(k / 3) * 90), 2).hp = 400.0
	Input.warp_mouse(Vector2(800, 330))
	await create_timer(0.55).timeout
	await shot(prefix + "-a")
	await create_timer(0.25).timeout
	await shot(prefix + "-b")
	await create_timer(0.5).timeout
	await shot(prefix + "-c")
	quit()
