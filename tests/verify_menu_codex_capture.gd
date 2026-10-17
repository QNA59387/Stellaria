extends SceneTree
## The codex as the main menu shows it (card tab and meteor tab). Run in an off-screen window.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "mc"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.open_codex()
	for tab in [4, 3]:
		menu._show_codex_tab(tab)
		for i in 3: await process_frame
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_viewport().get_texture().get_image()
		if image != null: image.save_png("res://validation/%s-tab%d.png" % [prefix, tab])
	print("CAPTURED")
	quit()
