extends SceneTree
## Hidden, silent capture of the aim point: <prefix>-aim-a.png over empty space, -b.png over an enemy.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/aim_point_capture.gd -- <prefix>

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func _motion(at: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	return event

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "aim"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	var enemy: Dictionary = s.spawn_enemy(Vector2(800, 330), 2)
	enemy.velocity = Vector2.ZERO
	for i in 20: await physics_frame
	root.warp_mouse(Vector2(450, 400)); Input.parse_input_event(_motion(Vector2(450, 400)))
	for i in 6: await process_frame
	await shot(prefix + "-aim-a")
	root.warp_mouse(Vector2(800, 330)); Input.parse_input_event(_motion(Vector2(800, 330)))
	for i in 6: await process_frame
	await shot(prefix + "-aim-b")
	# 2026-10-28 review: over a purple infected enemy and over a white impact flash; plus one enlarged sheet of all four.
	var infected: Dictionary = s.spawn_enemy(Vector2(400, 200), 2)
	infected.velocity = Vector2.ZERO; infected.infected = true
	for i in 4: await physics_frame
	root.warp_mouse(Vector2(400, 200)); Input.parse_input_event(_motion(Vector2(400, 200)))
	for i in 6: await process_frame
	await shot(prefix + "-aim-c")
	s.effect.emit("star_impact", Vector2(600, 500), Vector2.ZERO, 85.0)
	root.warp_mouse(Vector2(600, 500)); Input.parse_input_event(_motion(Vector2(600, 500)))
	await process_frame
	await shot(prefix + "-aim-d")
	var sheet := Image.create(4 * 192, 192, false, Image.FORMAT_RGBA8)
	var spots := [Vector2(450, 400), Vector2(800, 330), Vector2(400, 200), Vector2(600, 500)]
	for k in 4:
		var image := Image.load_from_file(ProjectSettings.globalize_path("res://validation/%s-aim-%s.png" % [prefix, "abcd"[k]]))
		var scale := float(image.get_width()) / float(root.get_visible_rect().size.x)
		var crop := image.get_region(Rect2i(Vector2i(spots[k] * scale) - Vector2i(32, 32), Vector2i(64, 64)))
		crop.resize(192, 192, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(crop, Rect2i(0, 0, 192, 192), Vector2i(192 * k, 0))
	sheet.save_png("res://validation/%s-aim-sheet.png" % prefix)
	quit()
