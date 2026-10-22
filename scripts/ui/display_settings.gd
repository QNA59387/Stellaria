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
	var full := _button(column, "전체 화면 켜기/끄기  /  F11", width, func() -> void:
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if is_full: game.apply_display())
	full.name = "FullScreen"
	# Graphics: 자동 -> 고사양 -> 저사양 -> 자동 (user request 2026-10-22).
	var order := ["auto", "high", "low"]
	var graphics := _button(column, "그래픽  %s" % game.GRAPHICS_NAMES[game.graphics], width, func() -> void:
		game.graphics = order[(order.find(game.graphics) + 1) % order.size()]
		game.remember_setting("graphics", game.graphics)
		refresh.call())
	graphics.name = "Graphics"
	var fps := _button(column, "FPS 표시  %s" % ("켜짐" if game.show_fps else "꺼짐"), width, func() -> void:
		game.show_fps = not game.show_fps
		game.remember_setting("show_fps", game.show_fps)
		refresh.call())
	fps.name = "ShowFps"

static func _button(parent: Control, text: String, width: float, action: Callable) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 48)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
