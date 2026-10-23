extends SceneTree
## The starting-upgrade picker, off screen: godot --path . --no-window --resolution 1920x1080 -s tests/start_upgrade_capture.gd
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var picker: Control = load("res://scripts/ui/ship_select.gd").new()
	root.add_child(picker)
	picker.setup(root.get_node("App").source_catalog, "orion")
	await process_frame
	picker._ask_upgrade()
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/start-upgrade-picker.png")
	print("CAPTURED")
	quit()
