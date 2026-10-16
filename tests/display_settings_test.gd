extends SceneTree
## Display settings (2026-10-16): the menu offers window sizes, the choice is kept, 16:9 stays.
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func verify() -> void:
	var app: Node = root.get_node("App")
	for size: Vector2i in app.RESOLUTIONS: check(size.x * 9 == size.y * 16, "%s is 16:9" % size)
	check(app.available_resolutions().has(0) and app.available_resolutions().size() >= 1, "at least the base size is offered")
	var menu: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.open_display()
	await process_frame
	check(menu.display_panel != null and not menu.entries.visible, "the display panel replaces the menu")
	check(menu.display_panel.find_child("Resolution_0", true, false) != null and menu.display_panel.find_child("FullScreen", true, false) != null and menu.display_panel.find_child("Back", true, false) != null, "sizes, full screen and back are there")
	app.settings_path = "user://display_test_settings.json"
	app.set_resolution(2)
	check(app.resolution_index == 2, "the choice is applied")
	app.resolution_index = 0
	app.load_settings()
	check(app.resolution_index == 2, "and remembered in the settings file")
	DirAccess.remove_absolute("user://display_test_settings.json")
	menu.close_display()
	await process_frame
	check(menu.display_panel == null and menu.entries.visible, "closing brings the menu back")
	app.settings_path = ""
	print("DISPLAY_SETTINGS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
