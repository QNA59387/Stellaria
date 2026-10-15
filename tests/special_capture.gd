extends SceneTree
## Special draw look in a real window: mid drum roll and after the reveal. Run with a timeout.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/special_capture.gd -- <prefix>

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "special"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	run.state.spawning = false
	run.state.queue_special_draw()
	await create_timer(1.0).timeout
	for i in 3: run.reveal_card(i)
	await create_timer(2.0).timeout
	await shot(prefix + "-drumroll")
	await create_timer(3.2).timeout
	await shot(prefix + "-burst")
	await create_timer(2.5).timeout
	await shot(prefix + "-faces")
	quit()
