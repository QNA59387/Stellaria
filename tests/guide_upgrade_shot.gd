extends SceneTree
## The game guide's 기본 업그레이드 picture (2026-10-29): the ship choice's starting-upgrade picker, saved to assets/guide/upgrade.png.
var select: Control
var frame := 0
func _initialize() -> void:
	select = load("res://scripts/ui/ship_select.gd").new()
	root.add_child(select)
func _process(_dt: float) -> bool:
	frame += 1
	if frame == 3:
		var app := root.get_node("App")
		app.show_fps = false; app.fps_mode = "off"
		select.setup(app.source_catalog, "orion")
	if frame == 20: select._ask_upgrade()
	if frame == 200:
		root.get_texture().get_image().save_png("res://assets/guide/upgrade.png")
		print("UPGRADE_SHOT saved")
		return true
	return false
