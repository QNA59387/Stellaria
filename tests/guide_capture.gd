extends SceneTree
## Game guide check (2026-10-29): opens the main menu, presses 게임 시작, saves every guide page to validation/guide/NN.png (and the key
## settings opened from the 조작 키 page to keys_popup.png), then checks that leaving the guide opens the ship choice.
var menu: Node
var frame := 0
var page := 0
var popup_done := false
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/guide"))
	menu = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
func _process(_dt: float) -> bool:
	frame += 1
	if frame == 10:
		var app := root.get_node("App")
		app.show_fps = false; app.fps_mode = "off"
		menu.start_game()
	if frame > 10 and menu.guide != null and frame % 150 == 0:
		if menu.guide._controls != null:
			root.get_texture().get_image().save_png("res://validation/guide/keys_popup.png")
			menu.guide.close_controls()
			popup_done = true
			return false
		root.get_texture().get_image().save_png("res://validation/guide/%02d.png" % page)
		if String(menu.guide.PAGES[page][1]) == "keys" and not popup_done:
			menu.guide.open_controls()
			return false
		page += 1
		menu.guide.turn(1)
	if frame > 10 and menu.guide == null and page > 0:
		print("GUIDE pages=%d popup=%s ship_select=%s" % [page, str(popup_done), str(menu.ship_select != null)])
		return true
	return frame > 4000
