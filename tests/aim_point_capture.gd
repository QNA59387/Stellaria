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
	quit()
