extends SceneTree
## Game guide check (2026-10-29): opens the main menu, presses 게임 시작 and saves every guide page in order to validation/guide/NN.png.
## The practice pages are played with pressed keys and saved again once done (NN_done.png); the 조작 page's 키 설정하기 window is
## saved as keys_popup.png. Leaving the guide must open the ship choice.
var menu: Node
var frame := 0
var page := 0
var at := 0 # msec the page opened (frames run far faster than 60 a second here)
var step := 0 # 0 waiting for the first picture, 1 practising, 2 next
var popup_done := false
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/guide"))
	menu = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
func save(name: String) -> void:
	root.get_texture().get_image().save_png("res://validation/guide/%s.png" % name)
func _process(_dt: float) -> bool:
	frame += 1
	if frame == 10:
		var app := root.get_node("App")
		app.show_fps = false; app.fps_mode = "off"
		menu.start_game()
		at = Time.get_ticks_msec()
	if frame < 12: return false
	if menu.guide == null:
		print("GUIDE pages=%d popup=%s ship_select=%s" % [page, str(popup_done), str(menu.ship_select != null)])
		return true
	var kind := String(menu.guide.PAGES[page][1])
	var t := Time.get_ticks_msec() - at
	if t < last: return false
	match kind:
		"live:ult":
			# The gauge fills 20% a second: picture it nearly full, then fire it and picture the success.
			if t >= 4600 and last < 4600: save("%02d" % page)
			if t >= 5300 and last < 5300: Input.action_press("ultimate")
			if t >= 5400 and last < 5400: Input.action_release("ultimate")
			if t >= 6000:
				save("%02d_done" % page); _next(); return false
		"live:dash":
			if t >= 1500 and last < 1500: save("%02d" % page)
			if t >= 1700 and last < 1700: Input.action_press("move_up"); Input.action_press("dash")
			if t >= 1800 and last < 1800: Input.action_release("dash")
			if t >= 2000 and last < 2000: Input.action_release("move_up")
			if t >= 2300:
				save("%02d_done" % page); _next(); return false
		"special_draw":
			if t >= 2500:
				save("%02d" % page); _next(); return false
		"keys":
			if t >= 1500 and last < 1500: save("%02d" % page); menu.guide.open_controls()
			if t >= 2300:
				save("keys_popup"); menu.guide.close_controls(); popup_done = true; _next(); return false
		_:
			if page == 0 and t >= 1000 and last < 1000:
				menu.guide.ask_skip()
			if page == 0 and t >= 1500 and last < 1500:
				save("skip_confirm"); menu.guide.close_confirm()
			if t >= 2000:
				save("%02d" % page); _next(); return false
	last = t
	return frame > 60000

var last := -1
func _next() -> void:
	page += 1
	at = Time.get_ticks_msec()
	last = -1
	menu.guide.turn(1)
