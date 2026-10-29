extends SceneTree
## Game guide GIFs (2026-10-29): records each live guide page for a few seconds (~15 frames a second) to validation/guide/gif/<page>/.
## The practice pages are played with pressed keys: the ultimate is fired, and a dash crosses the laser while it burns.
var menu: Node
var frame := 0
var pages := [[0, "move", 6.0], [6, "ult", 6.0], [7, "dash", 7.0], [8, "shield", 5.0], [9, "boss", 4.0]]
var index := -1
var started := 0
var shot := 0
var folder := ""
var dashed := false
func _initialize() -> void:
	menu = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
func _process(_dt: float) -> bool:
	frame += 1
	if frame == 10:
		var app := root.get_node("App")
		app.show_fps = false; app.fps_mode = "off"
		menu.start_game()
	if frame < 20: return false
	if index < 0 or frame - started > int(float(pages[index][2]) * 60.0):
		Input.action_release("move_right"); Input.action_release("ultimate"); Input.action_release("dash")
		index += 1
		if index >= pages.size():
			print("GUIDE_GIF done")
			return true
		menu.guide.page = int(pages[index][0]); menu.guide._show_page()
		folder = "res://validation/guide/gif/%s" % pages[index][1]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		started = frame; shot = 0; dashed = false
		return false
	var t := float(frame - started) / 60.0
	var stage: Node = menu.guide._stage
	match String(pages[index][1]):
		"ult":
			if t > 1.5 and t < 1.6: Input.action_press("ultimate")
			else: Input.action_release("ultimate")
		"dash":
			var laser: Dictionary = stage._laser if stage != null else {}
			if not dashed and not laser.is_empty() and float(laser.get("laser", 0.0)) > 0.02:
				Input.action_press("move_right"); Input.action_press("dash"); dashed = true
			elif dashed and t > 0.0:
				Input.action_release("dash")
	if (frame - started) % 4 == 0:
		var r: Rect2 = menu.guide._panel_rect()
		var image := root.get_texture().get_image()
		var k := float(image.get_width()) / 1280.0
		image = image.get_region(Rect2i(Vector2i(r.position * k), Vector2i(r.size * k)))
		image.resize(int(r.size.x * 0.8), int(r.size.y * 0.8))
		image.save_png("%s/%03d.png" % [folder, shot])
		shot += 1
	return false
