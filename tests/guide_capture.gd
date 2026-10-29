extends SceneTree
## Game guide check (2026-10-29): opens the main menu, presses 게임 시작, saves every guide page to validation/guide/NN.png, then
## checks that leaving the guide opens the ship choice.
var menu: Node
var frame := 0
var page := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/guide"))
	menu = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
func _process(_dt: float) -> bool:
	frame += 1
	if frame == 10: menu.start_game()
	if frame > 10 and menu.guide != null and frame % 40 == 0:
		root.get_texture().get_image().save_png("res://validation/guide/%02d.png" % page)
		page += 1
		menu.guide.turn(1)
	if frame > 10 and menu.guide == null and page > 0:
		print("GUIDE pages=%d ship_select=%s" % [page, str(menu.ship_select != null)])
		return true
	return frame > 2000
