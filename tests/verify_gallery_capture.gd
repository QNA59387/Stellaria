extends SceneTree
## The display settings with the gallery of enemy bars. Prints CAPTURED.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "g"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var menu: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.open_display()
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s-gallery.png" % prefix)
	print("CAPTURED gallery ", image != null)
	quit()
