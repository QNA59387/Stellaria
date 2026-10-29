extends SceneTree
## 조작 tab check (2026-10-29): opens it in a run, rebinds dash to G, checks the swap and the saved setting, captures it, restores.
var run: Node
var frame := 0
var app: Node
func _initialize() -> void:
	app = root.get_node("App")
	app.selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func _process(_dt: float) -> bool:
	frame += 1
	if frame == 5: app.show_fps = false; app.fps_mode = "off"
	if frame == 30: run._show_panel(9)
	if frame == 60:
		root.get_texture().get_image().save_png("res://validation/guide/controls.png")
		var body: Node = run.find_child("ControlsBody", true, false)
		print("CONTROLS body=", body != null)
		app.set_key("dash", KEY_G)
		print("CONTROLS dash=", app.keys_of("dash"), " has_G=", InputMap.action_has_event("dash", _key(KEY_G)))
		app.set_key("dash", KEY_E) # E belonged to 속성 정보: swapped
		print("CONTROLS dash=", app.keys_of("dash"), " attribute=", app.keys_of("attribute"))
		app.reset_keys()
		print("CONTROLS reset dash=", app.keys_of("dash"), " attribute=", app.keys_of("attribute"))
		return true
	return false
func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new(); e.physical_keycode = code
	return e
