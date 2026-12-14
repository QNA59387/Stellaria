extends Control
## The attribute window: a small HUD window the player can fold and unfold at any time (click the header or press E). The attribute
## belongs to the ship and cannot be changed in a run (user rule 2026-10-16); the window only shows the chance each attribute
## comes up under it. It never pauses the game.

signal chosen(group: String)

const HudPlate = preload("res://scripts/ui/hud_plate.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")

const COLORS := {
	"화염": Color("ff7048"), "빙결": Color("7fe0ff"), "전기": Color("ffe45c"), "방벽": Color("5aa8ff"),
	"소환": Color("b58cff"), "흡수": Color("ff5c8a"), "체력": Color("7dff9c"), "해킹": Color("9b5cff"),
	"중력": Color("a478ff"), "어둠": Color("7d4fff"), "빛": Color("ffe780"), "어둠·빛": Color("d5b3ff"), "무속성": Color("d5dcee"),
}
const WIDTH := 266.0
const HEADER := 30.0
## The grid order: 12 groups fit exactly into 4x3 cells inside BODY=162.
const ORDER := ["화염", "빙결", "전기", "방벽", "소환", "흡수", "체력", "중력", "어둠", "빛", "무속성", "해킹"]
const BODY := 162.0 # three rows since 해킹 joined (2026-10-28)

var buttons := {}
var header: Button
var body: Control
var expanded := false
var _shown := ""

func _init() -> void:
	name = "AttributePanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(1280.0 - WIDTH - 14.0, 90.0)
	size = Vector2(WIDTH, HEADER)
	header = Button.new()
	header.name = "AttributeHeader"
	header.focus_mode = Control.FOCUS_NONE
	header.size = Vector2(WIDTH, HEADER)
	header.add_theme_font_size_override("font_size", 16) # the same size as the 특전 header (2026-10-29 user)
	header.pressed.connect(toggle)
	add_child(header)
	body = Control.new()
	body.name = "AttributeBody"
	body.position = Vector2(0, HEADER + 4.0)
	body.size = Vector2(WIDTH, BODY)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.visible = false
	add_child(body)
	var plate := HudPlate.new()
	plate.cut = 12.0
	plate.size = body.size
	body.add_child(plate)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.position = Vector2(8, 8)
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	body.add_child(grid)
	for group: String in ORDER:
		var button := Button.new()
		button.name = "Attr_" + group
		button.custom_minimum_size = Vector2(60, 46)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 13)
		button.disabled = true # the attribute belongs to the ship (user rule 2026-10-16); the window only shows the chances
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(button)
		buttons[group] = button

func toggle() -> void:
	set_expanded(not expanded)

func set_expanded(value: bool) -> void:
	expanded = value
	body.visible = value
	size.y = HEADER + (4.0 + BODY if value else 0.0)

## Refreshes the header, the chances printed under each attribute and the mark on the chosen one.
func update_odds(selected: String) -> void:
	if selected == _shown: return
	_shown = selected
	var odds := CardLines.odds(selected)
	header.text = "기체 속성  -  %s   [E]" % selected
	header.add_theme_color_override("font_color", COLORS[selected])
	for group: String in ORDER:
		var button: Button = buttons[group]
		button.text = "%s\n%s%%" % [group, CardLines.number_text(roundf(float(odds[group]) * 10.0) / 10.0)]
		var colour: Color = COLORS[group]
		var on := group == selected
		button.add_theme_color_override("font_color", colour if on else colour.darkened(0.25))
		button.add_theme_color_override("font_hover_color", colour.lightened(0.2))
		button.add_theme_color_override("font_disabled_color", colour if on else colour.darkened(0.25))
		var style := StyleBoxFlat.new()
		style.bg_color = Color(colour, 0.22) if on else Color(0.04, 0.07, 0.15, 0.85)
		style.border_color = colour if on else Color(colour, 0.35)
		style.set_border_width_all(2 if on else 1)
		style.set_corner_radius_all(4)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)
		button.add_theme_stylebox_override("disabled", style)
