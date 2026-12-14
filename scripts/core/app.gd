extends Node
const ProfileStore = preload("res://scripts/meta/profile_store.gd")
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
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
## Set by the menu's 대결 entry: {mode, bot_level} (scripts/mp/versus_rules.gd); the next Run scene is a 대결 against bots and
## is not recorded. Empty for a normal sortie (the menu clears it).
var versus: Dictionary = {}
## Set by the menu's 협동 entry: {pilots, bot_level} (scripts/mp/coop_match.gd); the next Run scene is a local co-op match
## with ally bots on one shared field and is not recorded. Empty for a normal sortie (the menu clears it).
var coop: Dictionary = {}
## Set by the Workshop custom mode modal (scripts/meta/workshop.gd): active custom rules/buttons for the next Run.
var custom_rules: Dictionary = {}
## The sortie's difficulty (settings.json) and the ones open so far (the profile; Difficulty; 2026-12-11 user: 쉬움 and 보통 first, the rest
## after the final boss).
var difficulty := "normal"
var unlocked_difficulties: Array = ["easy", "normal"]
## The game guide has been seen once (the profile's "guide_seen"): 게임 시작 then goes straight to the ships; the menu's 게임 안내
## shows it again (2026-12-11 user: "튜토리얼은 한번만 보여주고 따로 버튼으로 다시 볼 수 있게 해").
var guide_seen := false
## The language (settings.json "language"): "auto" follows the device or system region; otherwise a locale code (Locale).
var language := "auto"
var allow_skip_record := "--skip-record" in OS.get_cmdline_user_args()
var settings_path := "" if DisplayServer.get_name() == "headless" else "user://settings.json"
## Save v2 (P8-02, MASTER_PLAN_V2 A2): the player's progress -- guide_seen, unlocked_difficulties and the ship picked last so far --
## lives in user://profile.json (ProfileStore: hashed envelope, revision, three backups); settings.json keeps the device settings.
## The first start with no profile takes those three from settings.json's old keys and writes the profile; settings.json is left
## as it was (its old keys are only read, for one version). Headless runs keep the profile in memory unless a test sets the path.
var profile_path := "" if DisplayServer.get_name() == "headless" else "user://profile.json"
var profile: Dictionary = {} # the profile's data
var profile_revision := 0
var profile_device := ""
var profile_source := "" # where the last load found it: "main", "backup N", or "settings.json" (migrated / new)
var _profile_loaded := false
## Dev/test switch (+SHIPS-TEST-ALL): headless tests keep every ship & start upgrade unlocked by default;
## real PC builds enforce authentic progression unlocks (Orion free, rest via coins/gems/achievements & Lv.10/Lv.20).
var unlock_all_ships := DisplayServer.get_name() == "headless"
var pc_mode := true
var last_meta_summary: Dictionary = {}
var discovered: Dictionary = {}
# The ship picked last (the profile's "ship"); an unknown or missing value means the default ship.
var selected_ship := "orion"
# How big the ship is drawn (settings.json "ship_scale", 0.5 - 2.0). The ship pictures themselves can be any resolution.
var ship_scale := 1.0
## Which enemy the gun aims at (settings.json "target_mode"): "mouse" = the one nearest the mouse,
## "ship" = the one nearest the ship (user request 2026-10-21).
var target_mode := "mouse"
## Manual fire and aim assist (settings.json "fire_mode", "aim_assist"; user request 2026-10-22).
var fire_mode := "auto"
var aim_assist := true
## How far from the cursor aim assist still takes an enemy (settings.json "assist_reach", 30-160 px, user request 2026-10-29: 감도).
var assist_reach := 70.0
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
	assist_reach = clampf(float(_read_settings().get("assist_reach", 70.0)), 30.0, 160.0)
	_load_keys()
	if is_inside_tree(): _apply_keys()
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
	_load_profile()
	selected_ship = load("res://scripts/core/ships.gd").safe_id(profile.get("ship", ""))
	var Difficulty: GDScript = load("res://scripts/core/difficulty.gd")
	unlocked_difficulties = ["easy", "normal"]
	var opened: Variant = profile.get("unlocked_difficulties", [])
	if opened is Array:
		for id: Variant in opened:
			if String(id) in Difficulty.IDS and String(id) not in unlocked_difficulties: unlocked_difficulties.append(String(id))
	difficulty = Difficulty.safe_id(_read_settings().get("difficulty", "normal"))
	var seen: Variant = profile.get("guide_seen", false)
	guide_seen = seen is bool and seen
	language = String(_read_settings().get("language", "auto"))
	load("res://scripts/core/locale.gd").apply(language)
	if difficulty not in unlocked_difficulties: difficulty = "normal"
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

## Reads the profile (save v2): the file, else its newest good backup, else settings.json's old keys. A profile that did not come
## from the file itself (migrated, new or recovered from a backup) is written out at once as the next revision.
func _load_profile() -> void:
	if profile_path == "" and _profile_loaded: return # headless: the profile in memory stands
	var found: Dictionary = ProfileStore.load_from(profile_path) if profile_path != "" else {"ok": false}
	if bool(found.ok):
		profile = found.data
		profile_revision = int(found.revision)
		profile_device = String(found.device_id)
		profile_source = String(found.source)
	else:
		profile = ProfileStore.from_settings(_read_settings())
		profile_revision = 0
		profile_device = ProfileStore.new_device_id()
		profile_source = "settings.json"
	_profile_loaded = true
	MetaProfile.ensure(profile)
	if profile_path != "" and profile_source != "main": _save_profile()

## Writes the profile as the next revision (in memory only when there is no path).
func _save_profile() -> bool:
	profile_revision += 1
	if profile_path == "": return true
	return ProfileStore.save_to(profile_path, profile, profile_revision, profile_device)

func save_meta() -> bool:
	MetaProfile.ensure(profile)
	return _save_profile()

func ship_level(id: String) -> int:
	MetaProfile.ensure(profile)
	return MetaProgression.ship_level(profile, id)

func is_ship_unlocked(id: String) -> bool:
	MetaProfile.ensure(profile)
	return Economy.is_unlocked(profile, id, unlock_all_ships)

func meta_run_mods(ship_id: String) -> Dictionary:
	MetaProfile.ensure(profile)
	return MetaProfile.run_mods(profile, ship_id)

func settle_solo_run(run_state: Variant) -> Dictionary:
	MetaProfile.ensure(profile)
	last_meta_summary = MetaProfile.settle_run(profile, run_state, pc_mode)
	_save_profile()
	return last_meta_summary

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

## Writes `changes` into settings.json, keeping the file's other keys (an atomic replace through a temp file).
func _store_settings(changes: Dictionary) -> bool:
	if settings_path == "": return true
	var data := _read_settings()
	data.merge(changes, true)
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

## The chosen difficulty, if it is open.
func remember_difficulty(id: String) -> bool:
	if id not in unlocked_difficulties: return false
	difficulty = id
	return _store_settings({"difficulty": id})

## 설정 > 언어: keeps the choice and applies it at once ("auto" or a locale code from Locale.available()).
func set_language(code: String) -> String:
	language = code
	remember_setting("language", code)
	return load("res://scripts/core/locale.gd").apply(code)

## The guide was shown (or skipped): it does not come before 게임 시작 again.
func remember_guide_seen() -> bool:
	if guide_seen: return true
	guide_seen = true
	profile["guide_seen"] = true
	return _save_profile()

## Opens a difficulty for good (the final boss fell on the one below).
func unlock_difficulty(id: String) -> bool:
	if id == "" or id in unlocked_difficulties: return false
	unlocked_difficulties.append(id)
	profile["unlocked_difficulties"] = unlocked_difficulties.duplicate()
	_save_profile()
	return true

## Remembers the chosen ship in memory and in the profile (save v2).
func remember_ship(id: String) -> bool:
	selected_ship = load("res://scripts/core/ships.gd").safe_id(id)
	profile["ship"] = selected_ship
	return _save_profile()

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

## Keyboard bindings. DEFAULT_KEYS is the game's own layout; the player may change the ones in REBINDABLE (조작 settings,
## user request 2026-10-29), saved as settings.json "keys" {action: [physical keycodes]}.
const DEFAULT_KEYS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"pause_codex": [KEY_ESCAPE], "confirm_action": [KEY_ENTER, KEY_KP_ENTER],
	"select_card_1": [KEY_1], "select_card_2": [KEY_2], "select_card_3": [KEY_3],
	"probability": [KEY_O], "help": [KEY_H], "mute_audio": [KEY_M],
	"toggle_fullscreen": [KEY_F11], "performance": [KEY_F3],
	"give_up": [KEY_Q], "leaderboard": [KEY_R], "switch_report": [KEY_TAB],
	"tutorial": [KEY_T], "dash": [KEY_Q], "attribute": [KEY_E], "perk_panel": [KEY_F], "perk_select": [KEY_ALT], "ultimate": [KEY_SPACE],
	"light_pause": [KEY_P, KEY_PAUSE], # P pauses (user 2026-10-29); 확률 moved to O
	"card_reroll": [KEY_R], # the card under the mouse is rerolled (user 2026-10-29; R is 랭킹 only on the main menu)
}
## [action, name, what it does] in the order the 조작 tab and the game guide list them.
const REBINDABLE := [
	["move_up", "위로 이동", "기체를 위로 움직입니다"], ["move_down", "아래로 이동", "기체를 아래로 움직입니다"],
	["move_left", "왼쪽 이동", "기체를 왼쪽으로 움직입니다"], ["move_right", "오른쪽 이동", "기체를 오른쪽으로 움직입니다"],
	["dash", "대시", "짧게 돌진합니다"], ["ultimate", "궁극기", "게이지가 차면 궁극기를 씁니다"],
	["perk_select", "특전 선택", "특전 게이지가 차면 특전 창을 엽니다"], ["perk_panel", "특전 설명", "고른 특전과 설명을 봅니다"],
	["attribute", "속성 정보", "기체 속성과 카드 확률을 봅니다"], ["select_card_1", "카드 1", "첫째 카드를 고릅니다"],
	["select_card_2", "카드 2", "둘째 카드를 고릅니다"], ["select_card_3", "카드 3", "셋째 카드를 고릅니다"],
	["card_reroll", "카드 교체", "마우스를 둔 카드를 새로고침합니다"],
	["help", "운석 도감", "이번 판에 만난 운석을 봅니다"], ["probability", "뽑기 확률", "카드 등급 확률을 봅니다"],
	["light_pause", "일시 정지", "잠시 멈추고 설명을 읽습니다"], ["pause_codex", "메뉴", "일시정지 메뉴와 설정을 엽니다"],
	["give_up", "출격 포기", "메뉴에서 출격을 포기합니다"], ["mute_audio", "소리 끄기", "모든 소리를 끄고 켭니다"],
	["toggle_fullscreen", "전체 화면", "전체 화면을 켜고 끕니다"],
]
var key_overrides: Dictionary = {}

## The keys of `action` now (the player's choice, else the default).
func keys_of(action: String) -> Array:
	return key_overrides.get(action, DEFAULT_KEYS.get(action, []))

## A key cap's text for a physical keycode (or negative MouseButton index: -3=Wheel, -8=Mouse4, -9=Mouse5).
static func key_name(code: int) -> String:
	if code < 0:
		var mb := -code
		match mb:
			MOUSE_BUTTON_MIDDLE: return "휠 클릭"
			MOUSE_BUTTON_XBUTTON1: return "마우스 4"
			MOUSE_BUTTON_XBUTTON2: return "마우스 5"
			_: return "마우스 %d" % mb
	var names := {KEY_SPACE: "SPACE", KEY_ESCAPE: "ESC", KEY_ALT: "ALT", KEY_SHIFT: "SHIFT", KEY_CTRL: "CTRL", KEY_TAB: "TAB", KEY_ENTER: "ENTER",
		KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓", KEY_PAUSE: "PAUSE", KEY_KP_ENTER: "ENTER"}
	if names.has(code): return names[code]
	return OS.get_keycode_string(code as Key)

## Sets slot `slot` of `action` to `code` WITHOUT swapping another action's key (user decision 2026-12-14:
## overlapping keys are allowed and highlighted with a conflict warning in controls_settings.gd instead of auto-swapping).
func set_key(action: String, code: int, slot: int = 0) -> void:
	var mine: Array = keys_of(action).duplicate()
	slot = clampi(slot, 0, mine.size())
	var other_slot := mine.find(code)
	if other_slot >= 0 and other_slot != slot:
		# Same key assigned to both slots of the SAME action: keep single entry
		mine.remove_at(other_slot)
		slot = clampi(slot, 0, mine.size())
	if slot >= mine.size(): mine.append(code)
	else: mine[slot] = code
	key_overrides[action] = mine
	_save_keys()
	_apply_keys()

## Returns {key_code: [action_title_1, action_title_2, ...]} for every key shared by 2+ rebindable actions.
func key_conflicts() -> Dictionary:
	var by_code: Dictionary = {}
	for entry: Array in REBINDABLE:
		var act := String(entry[0])
		var title := String(entry[1])
		for code_v: Variant in keys_of(act):
			var c := int(code_v)
			if c == 0: continue
			if not by_code.has(c): by_code[c] = []
			var arr: Array = by_code[c]
			if title not in arr: arr.append(title)
	var out: Dictionary = {}
	for c_v: Variant in by_code:
		var arr: Array = by_code[c_v]
		if arr.size() >= 2: out[int(c_v)] = arr
	return out

func reset_key(action: String) -> void:
	key_overrides.erase(action)
	_save_keys()
	_apply_keys()

func reset_keys() -> void:
	key_overrides.clear()
	_save_keys()
	_apply_keys()

func _save_keys() -> void:
	var saved := {}
	for action: String in key_overrides: saved[action] = key_overrides[action]
	remember_setting("keys", saved)

func _load_keys() -> void:
	key_overrides.clear()
	var saved: Variant = _read_settings().get("keys", {})
	if saved is Dictionary:
		for action: String in saved:
			if DEFAULT_KEYS.has(action) and saved[action] is Array and not (saved[action] as Array).is_empty():
				var codes: Array = []
				for code: Variant in saved[action]: codes.append(int(code))
				key_overrides[action] = codes

func _apply_keys() -> void:
	for action: String in DEFAULT_KEYS:
		if not InputMap.has_action(action): InputMap.add_action(action)
		for old: InputEvent in InputMap.action_get_events(action):
			if old is InputEventKey or old is InputEventMouseButton: InputMap.action_erase_event(action, old)
		for key: int in keys_of(action):
			if key < 0:
				var mev := InputEventMouseButton.new()
				mev.button_index = (-key) as MouseButton
				InputMap.action_add_event(action, mev)
			else:
				var event := InputEventKey.new()
				event.physical_keycode = key as Key
				InputMap.action_add_event(action, event)

func _register_inputs() -> void:
	_apply_keys()
	for action: String in ["move_to_pointer", "reroll_card", "parry"]:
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
