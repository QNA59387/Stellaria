extends SceneTree
## ESC panel check (2026-10-29): the panel's 일시 정지 button leads to the light pause; P pauses in play. Saves validation/guide/esc.png
## and validation/guide/pause.png.
var run: Node
var frame := 0
func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func _key(code: Key) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = true
	Input.parse_input_event(e)
	var up := e.duplicate(); up.pressed = false
	Input.parse_input_event(up)
func _process(_dt: float) -> bool:
	frame += 1
	match frame:
		30: _key(KEY_ESCAPE)
		50:
			root.get_texture().get_image().save_png("res://validation/guide/esc.png")
			print("ESC modal=", run.modal_kind)
			_key(KEY_P)
		70:
			root.get_texture().get_image().save_png("res://validation/guide/pause.png")
			print("AFTER_P modal=", run.modal_kind, " paused=", run.state.paused)
			_key(KEY_P)
		90:
			print("RESUMED modal=", run.modal_kind, " paused=", run.state.paused)
			_key(KEY_P)
		110:
			print("P_IN_PLAY modal=", run.modal_kind)
			return true
	return false
