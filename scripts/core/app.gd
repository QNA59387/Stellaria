extends Node
## Persistent shell only. Combat and score storage arrive in later milestones.

const DESIGN_SIZE := Vector2(1280, 720)
const PLAY_RECT := Rect2(18, 95, 1244, 601)
var source_catalog: Dictionary = {}
# Local score records (scripts/meta/score_store.gd). Tests point this at a temporary folder.
var score_store_path := "user://scores.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	if parsed is Dictionary:
		source_catalog = parsed
	else:
		push_error("Source catalog failed to load")

func _register_inputs() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"pause_codex": [KEY_ESCAPE], "confirm_action": [KEY_ENTER, KEY_KP_ENTER],
		"select_card_1": [KEY_1], "select_card_2": [KEY_2], "select_card_3": [KEY_3],
		"probability": [KEY_P], "help": [KEY_H], "mute_audio": [KEY_M],
		"toggle_fullscreen": [KEY_F11], "performance": [KEY_F3],
		"give_up": [KEY_Q], "leaderboard": [KEY_R], "switch_report": [KEY_TAB],
	}
	for action: String in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key as Key
			InputMap.action_add_event(action, event)
	for action: String in ["move_to_pointer", "reroll_card"]:
		InputMap.add_action(action)
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT if action == "move_to_pointer" else MOUSE_BUTTON_RIGHT
		InputMap.action_add_event(action, event)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen") and not event.is_echo():
		var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()

static func arcade_position(point: Vector2) -> Vector2:
	return Vector2(point.x, DESIGN_SIZE.y - point.y)

static func arcade_vector(vector: Vector2) -> Vector2:
	return Vector2(vector.x, -vector.y)
