extends Node
## Persistent shell only. Combat and score storage arrive in later milestones.

const DESIGN_SIZE := Vector2(1280, 720)
const PLAY_RECT := Rect2(18, 22, 1244, 674)
var source_catalog: Dictionary = {}
# Local score records (scripts/meta/score_store.gd). Tests point this at a temporary folder.
var score_store_path := "user://scores.json"
## Optional shared leaderboard. A missing user://leaderboard.json keeps the exact
## local-only behavior; tests stay isolated by leaving this path empty headlessly.
var leaderboard_config_path := "" if DisplayServer.get_name() == "headless" else "user://leaderboard.json"
var shared_leaderboard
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
## Which enemy the gun aims at (settings.json "target_mode"): "mouse" = the one nearest the mouse,
## "ship" = the one nearest the ship (user request 2026-10-21).
var target_mode := "mouse"
## Manual fire and aim assist (settings.json "fire_mode", "aim_assist"; user request 2026-10-22).
var fire_mode := "auto"
var aim_assist := true
## Graphics quality (settings.json "graphics"; user request 2026-10-22, to try on school PCs): "auto" lets the world step its
## quality with the frame rate, "high" keeps full quality, "low" keeps the lowest level (see world.gd `quality`).
var graphics := "auto"
const GRAPHICS_NAMES := {"auto": "자동", "high": "고사양", "low": "저사양"}
## The frame-rate counter in the top-left corner (settings.json "show_fps", user request 2026-10-23), above every screen.
var show_fps := false # tools turn the world's timers on with it
## The counter (settings.json "fps_mode", 2026-10-24): "off", "on" (the frame rate) or "advanced" (counts and the frame budget split).
var fps_mode := "off"
const FPS_MODE_NAMES := {"off": "꺼짐", "on": "켜짐", "advanced": "고급"}
## The frame cap (settings.json "max_fps"; 0 = none), chosen in the settings (2026-10-24).
var max_fps := 60
const MAX_FPS_CHOICES := [30, 60, 75, 120, 144, 165, 240, 0]
## Filled by the world while the counter is on 고급: counts and the frame budget parts [[name, percent, colour], ...].
var perf_info: Dictionary = {}
## 성능 기록 (settings.json "perf_record", 2026-10-24): runs are profiled and a report is written to user://perf when each ends.
var perf_record := false
var last_perf_report := ""
## The starting upgrade chosen for the next sortie (StartUpgrades id); never written to settings.json.
var start_upgrade := ""
## Set by the ship screen's 출격: the run opens with the starting-upgrade choice (runs started any other way, tests, do not).
var ask_start_upgrade := false
## The world's drawing diagnosis shown under the FPS (2026-10-23); empty outside a run.
var perf_text := ""
var _fps_layer: CanvasLayer
var _fps_label: Control
var _fps_wait := 0.0

func _process(dt: float) -> void:
	if _fps_label == null: return
	_fps_layer.visible = fps_mode != "off"
	if fps_mode == "off": return
	_fps_wait -= dt
	if _fps_wait > 0.0: return
	_fps_wait = 0.25
	_fps_label.queue_redraw()

func _make_fps_counter() -> void:
	_fps_layer = CanvasLayer.new()
	_fps_layer.layer = 128
	_fps_label = load("res://scripts/ui/fps_overlay.gd").new()
	_fps_label.app = self
	_fps_layer.add_child(_fps_label)
	add_child(_fps_layer)

func apply_max_fps() -> void:
	Engine.max_fps = max_fps
# True while a discovery is only in memory (a write failed); the next call tries again.
var discovered_unsaved := false
# Window sizes the player can pick (settings.json "resolution" = index); the game always draws 1280 x 720 and scales it, keeping the aspect.
# The saved value is an index into this list, so a new size is only ever added at the end (the menus list them by size).
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(960, 540)]
var resolution_index := 0
# Loudness of the seven kinds of sound, 0 - 1, and whether each is switched off (settings.json "volumes" / "muted"); every kind has a bus of its own.
const SOUND_KEYS := ["master", "music", "shot", "hit", "enemy", "shield", "ambient"]
const SOUND_BUSES := {"master": "Master", "music": "Music", "shot": "Shot", "hit": "Hit", "enemy": "Enemy", "shield": "Shield", "ambient": "Ambient"}
var volumes := {}
var muted := {}
# The enemy health bar look (scripts/ui/enemy_bars.gd): look 1, the "롤" bar, for good (user decision 2026-10-18).
var enemy_bar_style := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()
	_make_fps_counter()
	apply_max_fps() # 60 unless the player chose another cap (a laptop that races ahead heats up and slows down)
	_ensure_buses()
	# Hover text for every control and for buffs lying on the field, above every window (the engine tooltip is off, see project.godot).
	# No text anywhere may fall back to the engine's own font (user rule, 2026-10-22: tooltips and chips used it):
	# the engine default theme and the fallback font become the UI font.
	var ui_font: Font = load("res://scripts/ui/fonts.gd").ui()
	ThemeDB.get_default_theme().default_font = ui_font
	ThemeDB.fallback_font = ui_font
	# The Latin-only display fonts (numbers, tags) have no Hangul: a Korean word in them fell back to the engine's font
	# ("기동형" on a ship button, user report 2026-10-22). Their fallback is the bold Korean display font.
	var hangul: Font = load("res://assets/fonts/GmarketSansBold.otf")
	for path: String in ["res://assets/fonts/Orbitron-Bold.ttf", "res://assets/fonts/Audiowide-Regular.ttf"]:
		var latin: Font = load(path)
		if latin != null and hangul != null and not latin.fallbacks.has(hangul): latin.fallbacks = latin.fallbacks + [hangul]
	var tip_layer := CanvasLayer.new()
	tip_layer.layer = 128
	add_child(tip_layer)
	tip_layer.add_child(load("res://scripts/ui/hover_tip.gd").new())
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	if parsed is Dictionary:
		source_catalog = parsed
	else:
		push_error("Source catalog failed to load")
	if leaderboard_config_path != "":
		# A tournament build may include res://leaderboard.json; mutable queue/cache
		# files still live under user://. A user-data config overrides the build one.
		var bundled_config := "res://leaderboard.json"
		if not FileAccess.file_exists(leaderboard_config_path) and FileAccess.file_exists(bundled_config):
			leaderboard_config_path = bundled_config
		shared_leaderboard = load("res://scripts/meta/shared_leaderboard_client.gd").new()
		shared_leaderboard.name = "SharedLeaderboard"
		add_child(shared_leaderboard)
		shared_leaderboard.setup(leaderboard_config_path, "user://")
	load_settings()
	apply_volumes()
	apply_display.call_deferred()

## Called only after ScoreStore has durably written the local record.
func queue_shared_score(row: Dictionary) -> bool:
	return shared_leaderboard != null and shared_leaderboard.queue_score(row)

## Performance files are always saved locally first; when shared service configuration exists,
## this queues the same full JSON for durable upload and automatic retry after a restart.
func queue_performance_report(report: Dictionary) -> bool:
	return shared_leaderboard != null and shared_leaderboard.queue_performance(report)

func _read_settings() -> Dictionary:
	if settings_path == "" or not FileAccess.file_exists(settings_path): return {}
	# JSON.parse reports a damaged file through its return value instead of an engine error.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(settings_path)) != OK: return {}
	return json.data if json.data is Dictionary else {}

func load_settings() -> void:
	ship_scale = clampf(float(_read_settings().get("ship_scale", 1.0)), 0.5, 2.0)
	target_mode = "ship" if String(_read_settings().get("target_mode", "mouse")) == "ship" else "mouse"
	fire_mode = "manual" if String(_read_settings().get("fire_mode", "auto")) == "manual" else "auto"
	aim_assist = bool(_read_settings().get("aim_assist", true))
	graphics = String(_read_settings().get("graphics", "auto"))
	if not GRAPHICS_NAMES.has(graphics): graphics = "auto"
	show_fps = bool(_read_settings().get("show_fps", false))
	fps_mode = String(_read_settings().get("fps_mode", "on" if show_fps else "off"))
	if not FPS_MODE_NAMES.has(fps_mode): fps_mode = "off"
	show_fps = false
	perf_record = bool(_read_settings().get("perf_record", false))
	max_fps = int(_read_settings().get("max_fps", 60))
	if max_fps not in MAX_FPS_CHOICES: max_fps = 60
	apply_max_fps()
	selected_ship = load("res://scripts/core/ships.gd").safe_id(_read_settings().get("ship", ""))
	resolution_index = clampi(int(_read_settings().get("resolution", 0)), 0, RESOLUTIONS.size() - 1)
	var saved_volumes: Variant = _read_settings().get("volumes", {})
	var saved_mutes: Variant = _read_settings().get("muted", {})
	for key: String in SOUND_KEYS:
		volumes[key] = clampf(float(saved_volumes.get(key, 1.0)), 0.0, 1.0) if saved_volumes is Dictionary else 1.0
		muted[key] = bool(saved_mutes.get(key, false)) if saved_mutes is Dictionary else false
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

## The buses the run's players are routed through (the master bus is the engine's own).
func _ensure_buses() -> void:
	for key: String in SOUND_KEYS:
		volumes[key] = 1.0
		muted[key] = false
		var bus_name: String = SOUND_BUSES[key]
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

func volume(key: String) -> float:
	return float(volumes.get(key, 1.0))

func is_muted(key: String) -> bool:
	return bool(muted.get(key, false))

func apply_volumes() -> void:
	for key: String in SOUND_KEYS:
		var index := AudioServer.get_bus_index(String(SOUND_BUSES[key]))
		if index == -1: continue
		var level := volume(key)
		AudioServer.set_bus_mute(index, is_muted(key) or level <= 0.001)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.001)))

func set_volume(key: String, value: float) -> void:
	if key not in SOUND_KEYS: return
	volumes[key] = snappedf(clampf(value, 0.0, 1.0), 0.01)
	apply_volumes()
	remember_setting("volumes", volumes)

func set_muted(key: String, off: bool) -> void:
	if key not in SOUND_KEYS: return
	muted[key] = off
	apply_volumes()
	remember_setting("muted", muted)

## Puts the window at the chosen size, centred on its screen (a full-screen window keeps its mode).
func apply_display() -> void:
	if DisplayServer.get_name() == "headless": return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN: return
	var size: Vector2i = RESOLUTIONS[resolution_index]
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.screen_get_size()
	DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - size) / 2)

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

## Stores the target mode; other keys of the file are kept.
func remember_target_mode(mode: String) -> bool:
	target_mode = "ship" if mode == "ship" else "mouse"
	if settings_path == "": return true
	var data := _read_settings()
	data["target_mode"] = target_mode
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
		"probability": [KEY_O], "help": [KEY_H], "mute_audio": [KEY_M],
		"toggle_fullscreen": [KEY_F11], "performance": [KEY_F3],
		"give_up": [KEY_Q], "leaderboard": [KEY_R], "switch_report": [KEY_TAB],
		"tutorial": [KEY_T], "dash": [KEY_Q], "attribute": [KEY_E], "perk_panel": [KEY_F], "perk_select": [KEY_ALT], "ultimate": [KEY_SPACE], "light_pause": [KEY_PAUSE, KEY_P], # P pauses (user 2026-10-29); 확률 moved to O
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
