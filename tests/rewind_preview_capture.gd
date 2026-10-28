extends SceneTree
## Hidden capture of Orion's ready-ultimate rewind preview (2026-10-28: fixed long dashes, no 5초 전 label).
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.ult_charge = 100.0
	for i in 330:
		var t := float(i) / 60.0
		s.player = Vector2(640, 420) + Vector2(cos(t * 1.4) * 260.0, sin(t * 2.2) * 130.0)
		if run.modal_kind == "pause": run._resume() # a hidden window loses focus and the run pauses itself
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/20261028-rewind-preview.png")
	print("CAPTURED")
	quit()
