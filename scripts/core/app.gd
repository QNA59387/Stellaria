extends Node
## Persistent shell only. Combat and score storage arrive in later milestones.

const DESIGN_SIZE := Vector2(1280, 720)
const PLAY_RECT := Rect2(18, 95, 1244, 601)
var source_catalog: Dictionary = {}
# Local score records (scripts/meta/score_store.gd). Tests point this at a temporary folder.
var score_store_path := "user://scores.json"
# Meteor kinds discovered in any run (source settings.json 'discovered'). Headless runs keep
# it in memory only unless a test points settings_path at a temporary file.
# User decision (2026-10-13): the event build has no way to leave the report without a
# record. Tests and local trials can bring the two buttons back with `-- --skip-record`.
# Set by the menu's tutorial entry; the next Run scene is a tutorial and is not recorded.
var tutorial_mode := false
var allow_skip_record := "--skip-record" in OS.get_cmdline_user_args()
var settings_path := "" if DisplayServer.get_name() == "headless" else "user://settings.json"
var discovered: Dictionary = {}
# The ship picked last (settings.json "ship"); an unknown or missing value means the default ship.
var selected_ship := "orion"
# How big the ship is drawn (settings.json "ship_scale", 0.5 - 2.0). The ship pictures themselves can be any resolution.
var ship_scale := 1.0
# True while a discovery is only in memory (a write failed); the next call tries again.
var discovered_unsaved := false
# Window sizes the player can pick (settings.json "resolution" = index); the game always draws 1280 x 720 and scales it, keeping the aspect.
# The saved value is an index into this list, so a new size is only ever added at the end (the menus list them by size).
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(960, 540)]
var resolution_index := 0
# Loudness of the music and of the sound effects, 0 - 1 (settings.json "music_volume" / "sfx_volume"); applied on the buses "Music" and "SFX".
var music_volume := 1.0
var sfx_volume := 1.0
# Which of the five enemy health bar looks is used (settings.json "enemy_bar", 0-4; see scripts/ui/enemy_bars.gd).
var enemy_bar_style := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()
	_ensure_buses()
	# Hover text for every control and for buffs lying on the field, above every window (the engine tooltip is off, see project.godot).
	var tip_layer := CanvasLayer.new()
	tip_layer.layer = 128
	add_child(tip_layer)
	tip_layer.add_child(load("res://scripts/ui/hover_tip.gd").new())
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	if parsed is Dictionary:
		source_catalog = parsed
	else:
		push_error("Source catalog failed to load")
	load_settings()
	apply_volumes()
	apply_display.call_deferred()

func _read_settings() -> Dictionary:
	if settings_path == "" or not FileAccess.file_exists(settings_path): return {}
	# JSON.parse reports a damaged file through its return value instead of an engine error.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(settings_path)) != OK: return {}
	return json.data if json.data is Dictionary else {}

func load_settings() -> void:
	ship_scale = clampf(float(_read_settings().get("ship_scale", 1.0)), 0.5, 2.0)
	selected_ship = load("res://scripts/core/ships.gd").safe_id(_read_settings().get("ship", ""))
	resolution_index = clampi(int(_read_settings().get("resolution", 0)), 0, RESOLUTIONS.size() - 1)
	enemy_bar_style = clampi(int(_read_settings().get("enemy_bar", 0)), 0, 4)
	music_volume = clampf(float(_read_settings().get("music_volume", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(_read_settings().get("sfx_volume", 1.0)), 0.0, 1.0)
	discovered.clear()
	discovered_unsaved = false
	var found: Variant = _read_settings().get("discovered", [])
	if found is not Array: return
	for value: Variant in found:
		# Source panels.load: whole numbers inside the meteor table only.
		if (value is int or value is float) and float(value) == floorf(float(value)) and int(value) >= 0 and int(value) < source_catalog.get("meteors", []).size():
			discovered[int(value)] = true

## The sizes that fit on this screen, smallest first (1280 x 720 is always offered).
func available_resolutions() -> Array[int]:
	var result: Array[int] = []
	var screen := DisplayServer.screen_get_size() if DisplayServer.get_name() != "headless" else Vector2i(99999, 99999)
	for i in RESOLUTIONS.size():
		if i == 0 or (RESOLUTIONS[i].x <= screen.x and RESOLUTIONS[i].y <= screen.y): result.append(i)
	result.sort_custom(func(a: int, b: int) -> bool: return RESOLUTIONS[a].x < RESOLUTIONS[b].x)
	return result

## The two buses the run's players are routed through.
func _ensure_buses() -> void:
	for bus_name: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

func apply_volumes() -> void:
	for pair: Array in [["Music", music_volume], ["SFX", sfx_volume]]:
		var index := AudioServer.get_bus_index(String(pair[0]))
		if index == -1: continue
		AudioServer.set_bus_mute(index, float(pair[1]) <= 0.001)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(float(pair[1]), 0.001)))

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	apply_volumes()
	remember_setting("music_volume", snappedf(music_volume, 0.01))

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	apply_volumes()
	remember_setting("sfx_volume", snappedf(sfx_volume, 0.01))

## Puts the window at the chosen size, centred on its screen (a full-screen window keeps its mode).
func apply_display() -> void:
	if DisplayServer.get_name() == "headless": return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN: return
	var size: Vector2i = RESOLUTIONS[resolution_index]
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.screen_get_size()
	DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - size) / 2)

func set_enemy_bar_style(index: int) -> void:
	enemy_bar_style = clampi(index, 0, 4)
	remember_setting("enemy_bar", enemy_bar_style)

func set_resolution(index: int) -> void:
	resolution_index = clampi(index, 0, RESOLUTIONS.size() - 1)
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	apply_display()
	remember_setting("resolution", resolution_index)

## Stores one key of settings.json (the rest of the file is kept).
func remember_setting(key: String, value: Variant) -> bool:
	if settings_path == "": return true
	var data := _read_settings()
	data[key] = value
	var temp := settings_path.get_basename() + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	var folder := DirAccess.open(settings_path.get_base_dir())
	if folder == null or folder.rename(temp, settings_path) != OK:
		DirAccess.remove_absolute(temp)
		return false
	return true

## Remembers the chosen ship in memory and in settings.json (other keys of the file are kept).
func remember_ship(id: String) -> bool:
	selected_ship = load("res://scripts/core/ships.gd").safe_id(id)
	if settings_path == "": return true
	var data := _read_settings()
	data["ship"] = selected_ship
	var temp := settings_path.get_basename() + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	var folder := DirAccess.open(settings_path.get_base_dir())
	if folder == null or folder.rename(temp, settings_path) != OK:
		DirAccess.remove_absolute(temp)
		return false
	return true

## Merges newly discovered kinds and stores them; other keys of the file are kept.
func remember_discovered(found: Dictionary) -> bool:
	for kind: Variant in found:
		if not discovered.has(int(kind)):
			discovered[int(kind)] = true
			discovered_unsaved = true
	if not discovered_unsaved or settings_path == "": return true
	var data := _read_settings()
	var kinds: Array = discovered.keys()
	kinds.sort()
	data["discovered"] = kinds
	var temp := settings_path.get_basename() + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	var folder := DirAccess.open(settings_path.get_base_dir())
	if folder == null or folder.rename(temp, settings_path) != OK:
		DirAccess.remove_absolute(temp)
		return false
	discovered_unsaved = false
	return true

func _register_inputs() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"pause_codex": [KEY_ESCAPE], "confirm_action": [KEY_ENTER, KEY_KP_ENTER],
		"select_card_1": [KEY_1], "select_card_2": [KEY_2], "select_card_3": [KEY_3],
		"probability": [KEY_P], "help": [KEY_H], "mute_audio": [KEY_M],
		"toggle_fullscreen": [KEY_F11], "performance": [KEY_F3],
		"give_up": [KEY_Q], "leaderboard": [KEY_R], "switch_report": [KEY_TAB],
		"tutorial": [KEY_T], "dash": [KEY_Q], "attribute": [KEY_E], "perk_panel": [KEY_F], "ultimate": [KEY_SPACE],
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
