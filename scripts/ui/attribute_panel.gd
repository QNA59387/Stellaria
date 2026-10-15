extends Control
## The attribute window (user direction 2026-10-16): a HUD panel like the buff window where the player picks the one attribute
## the level-up draw leans on. Every entry prints the chance it comes up under the current choice. Key E opens and closes it;
## choosing closes it. It never pauses the game.

signal chosen(group: String)

const HudPlate = preload("res://scripts/ui/hud_plate.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")

const COLORS := {
	"화염": Color("ff7048"), "빙결": Color("7fe0ff"), "전기": Color("ffe45c"), "방벽": Color("5aa8ff"),
	"소환": Color("b58cff"), "흡수": Color("ff5c8a"), "체력": Color("7dff9c"), "무속성": Color("d5dcee"),
}

var buttons := {}
var odds_labels := {}
var title: Label
var _shown := ""

func _init() -> void:
	name = "AttributePanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(1000, 92)
	size = Vector2(266, 262)
	var plate := HudPlate.new()
	plate.cut = 14.0
	plate.size = size
	add_child(plate)
	title = Label.new()
	title.text = "속성 선택  [E]"
	title.position = Vector2(16, 8)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color("7fe9ff"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(12, 38)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	for group: String in CardLines.GROUPS:
		var button := Button.new()
		button.name = "Attr_" + group
		button.custom_minimum_size = Vector2(118, 50)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 16)
		button.pressed.connect(func() -> void: chosen.emit(group))
		grid.add_child(button)
		buttons[group] = button
		odds_labels[group] = button

## Refreshes the chances printed under each attribute and marks the chosen one.
func update_odds(selected: String) -> void:
	if selected == _shown: return
	_shown = selected
	var odds := CardLines.odds(selected)
	for group: String in CardLines.GROUPS:
		var button: Button = buttons[group]
		button.text = "%s\n%s%%" % [group, CardLines.number_text(roundf(float(odds[group]) * 10.0) / 10.0)]
		var colour: Color = COLORS[group]
		var on := group == selected
		button.add_theme_color_override("font_color", colour if on else colour.darkened(0.25))
		button.add_theme_color_override("font_hover_color", colour.lightened(0.2))
		button.modulate = Color.WHITE if on else Color(1, 1, 1, 0.78)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(colour, 0.22) if on else Color(0.04, 0.07, 0.15, 0.85)
		style.border_color = colour if on else Color(colour, 0.35)
		style.set_border_width_all(2 if on else 1)
		style.set_corner_radius_all(4)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)
