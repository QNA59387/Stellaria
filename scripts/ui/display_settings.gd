extends RefCounted
## The display settings as parts both the main menu and the pause panel build from (user request 2026-10-18: settings in the game too):
## the window size presets that fit this screen with full screen, and the gallery of the five enemy health bar looks.
## App is reached at run time: a script compiled before the autoloads exist cannot name it.

const PlateButton = preload("res://scripts/ui/menu_button.gd")
const BarPreview = preload("res://scripts/ui/bar_preview.gd")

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

## The five enemy health bar looks, side by side to choose from.
static func bar_gallery(column: Control) -> void:
	var game := app()
	var previews: Array[Button] = []
	for style in 5:
		var preview: Button = BarPreview.new()
		preview.style = style
		preview.chosen = style == game.enemy_bar_style
		preview.name = "BarStyle_%d" % style
		preview.pressed.connect(func() -> void:
			game.set_enemy_bar_style(style)
			for other: Button in previews: other.chosen = other.style == style)
		column.add_child(preview)
		previews.append(preview)

static func _button(parent: Control, text: String, width: float, action: Callable) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 48)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
