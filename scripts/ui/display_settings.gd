extends RefCounted
## The display settings as parts both the main menu and the pause panel build from (user request 2026-10-18: settings in the game too):
## the window size presets that fit this screen with full screen, and the gallery of the five enemy health bar looks.
## App is reached at run time: a script compiled before the autoloads exist cannot name it.

const PlateButton = preload("res://scripts/ui/menu_button.gd")

static func app() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("App")

## The size presets and the full screen switch; `refresh` runs after a size was chosen (the screen builds itself again).
static func resolution_buttons(column: Control, refresh: Callable, width: float = 380.0) -> void:
	var game := app()
	for index: int in game.available_resolutions():
		var size: Vector2i = game.RESOLUTIONS[index]
		var current: bool = index == game.resolution_index and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN
		var choice := _button(column, "%d × %d%s" % [size.x, size.y, "   ◀ 현재" if current else ""], width, func() -> void:
			game.set_resolution(index)
			refresh.call())
		choice.name = "Resolution_%d" % index
	# 전체 화면 and 언어 side by side, so the pause panel keeps its height (2026-12-12).
	var screen_row := HBoxContainer.new()
	screen_row.add_theme_constant_override("separation", 8)
	column.add_child(screen_row)
	var full := _button(screen_row, "전체 화면  /  F11", width, func() -> void:
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if is_full: game.apply_display())
	full.name = "FullScreen"
	full.custom_minimum_size.x = (width - 8.0) * 0.5
	# 언어: 자동 (the device or system region) -> each language there is a translation for (Locale; 2026-12-12 user).
	var Locale: GDScript = load("res://scripts/core/locale.gd")
	var language := _button(screen_row, "언어  %s" % Locale.label(game.language), width, func() -> void:
		game.set_language(Locale.next(game.language))
		refresh.call())
	language.name = "Language"
	language.custom_minimum_size.x = (width - 8.0) * 0.5
	# Graphics: 자동 -> 고사양 -> 저사양 -> 자동 (user request 2026-10-22).
	var order := ["auto", "high", "low"]
	# 그래픽 and 성능 기록 side by side (2026-10-24: 성능 기록 profiles each run; the report goes to the user folder's perf).
	var graphics_row := HBoxContainer.new()
	graphics_row.add_theme_constant_override("separation", 8)
	column.add_child(graphics_row)
	var record := _button(graphics_row, "성능 기록  %s" % ("켜짐" if game.perf_record else "꺼짐"), width, func() -> void:
		game.perf_record = not game.perf_record
		game.remember_setting("perf_record", game.perf_record)
		refresh.call())
	record.name = "PerfRecord"
	record.tooltip_text = "켜면 판마다 성능을 기록합니다
판이 끝나면 기록 파일이 저장됩니다"
	var graphics := _button(graphics_row, "그래픽  %s" % game.GRAPHICS_NAMES[game.graphics], width, func() -> void:
		game.graphics = order[(order.find(game.graphics) + 1) % order.size()]
		game.remember_setting("graphics", game.graphics)
		refresh.call())
	graphics.name = "Graphics"
	graphics_row.move_child(graphics, 0)
	graphics.custom_minimum_size.x = (width - 8.0) * 0.5
	record.custom_minimum_size.x = (width - 8.0) * 0.5
	# FPS 표시: 꺼짐 -> 켜짐 -> 고급 (2026-10-24).
	var modes := ["off", "on", "advanced"]
	var pair := HBoxContainer.new() # the counter and the frame cap side by side, so the list keeps its height
	pair.add_theme_constant_override("separation", 8)
	column.add_child(pair)
	var fps := _button(pair, "FPS 표시  %s" % game.FPS_MODE_NAMES[game.fps_mode], width, func() -> void:
		game.fps_mode = modes[(modes.find(game.fps_mode) + 1) % modes.size()]
		game.remember_setting("fps_mode", game.fps_mode)
		refresh.call())
	fps.name = "ShowFps"
	fps.custom_minimum_size.x = (width - 8.0) * 0.5
	# The frame cap: 30 / 60 / 75 / 120 / 144 / 165 / 240 / 무제한 (2026-10-24).
	var caps: Array = game.MAX_FPS_CHOICES
	var cap := _button(pair, "최대 프레임  %s" % ("무제한" if game.max_fps == 0 else "%d Hz" % game.max_fps), width, func() -> void:
		game.max_fps = caps[(caps.find(game.max_fps) + 1) % caps.size()]
		game.remember_setting("max_fps", game.max_fps)
		game.apply_max_fps()
		refresh.call())
	cap.name = "MaxFps"
	cap.custom_minimum_size.x = (width - 8.0) * 0.5

static func _button(parent: Control, text: String, width: float, action: Callable) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 48)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
