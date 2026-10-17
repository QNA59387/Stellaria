extends SceneTree
## The in-game perk window, folded and unfolded, with two perks taken. Run in an off-screen window.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "p"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.hp = 1e6; s.max_hp = 1e6
	s.level = 25
	s.perks["perk_dash"] = true
	s.stats["perk_dash"] = 1.0
	run.attribute_panel.set_expanded(true)
	run.perk_panel.set_expanded(true)
	for i in 12:
		if run.modal_kind == "pause": run._resume()
		await create_timer(0.05).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s-open.png" % prefix)
	run.attribute_panel.set_expanded(false)
	run.perk_panel.set_expanded(false)
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	image = root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s-folded.png" % prefix)
	print("CAPTURED")
	quit()
