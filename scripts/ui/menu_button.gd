extends Button
## A menu entry drawn by hand (user request 2026-10-18, menu and leaderboard design): a dark plate with two chamfered corners, a bar on the left,
## the name in the bold UI font and, when the text is "name  /  key", the key as a small cap on the right. Hovering or focusing lights it up with a
## breathing glow. `text` stays what it says (tests and screen readers read it); the engine's own drawing of it is switched off.

const Fonts = preload("res://scripts/ui/fonts.gd")
const FONT_NUM := preload("res://assets/fonts/Audiowide-Regular.ttf")
const ACCENT := Color(0.28, 0.85, 1.0)

var colour := ACCENT
## The main entry: bigger, filled with its colour.
var primary := false
## The name in the middle (small buttons); otherwise it starts at the left bar.
var centred := false
var cut := 10.0
var _time := 0.0

func _init() -> void:
	for key in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]: add_theme_stylebox_override(key, StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		add_theme_color_override(key, Color(0, 0, 0, 0))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _process(dt: float) -> void:
	if _lit():
		_time += dt
		queue_redraw()

func _lit() -> bool:
	return not disabled and (is_hovered() or has_focus() or button_pressed)

func _shape(grow: float = 0.0) -> PackedVector2Array:
	var w := size.x + grow * 2.0
	var h := size.y + grow * 2.0
	var o := Vector2(-grow, -grow)
	return PackedVector2Array([o, o + Vector2(w - cut, 0), o + Vector2(w, cut), o + Vector2(w, h), o + Vector2(cut, h), o + Vector2(0, h - cut), o])

func _draw() -> void:
	var lit := _lit()
	var pulse := 0.5 + 0.5 * sin(_time * 4.0)
	var fill := Color(colour, 0.30 if lit else 0.16) if primary else Color(0.04, 0.09, 0.15, 0.9)
	if lit and not primary: fill = Color(colour.darkened(0.55), 0.95)
	if disabled: fill = Color(0.04, 0.06, 0.09, 0.8)
	draw_colored_polygon(_shape(), fill)
	if lit:
		for k in 3: draw_polyline(_shape(2.0 + 2.0 * float(k)), Color(colour, (0.20 - 0.05 * float(k)) * (0.6 + 0.4 * pulse)), 2.0, true)
	draw_polyline(_shape(), Color(colour, 0.95 if lit else (0.7 if primary else 0.38)), 2.0 if lit or primary else 1.2, true)
	draw_rect(Rect2(0, 0, 5, size.y - cut), colour if not disabled else Color(colour, 0.3))
	# The words.
	var split := text.find(" / ")
	var name_text := text.substr(0, split).strip_edges() if split >= 0 else text
	var key_text := text.substr(split + 3).strip_edges() if split >= 0 else ""
	var font := Fonts.button()
	var name_size := 27 if primary else 22
	var text_colour := Color.WHITE if lit else Color(0.82, 0.9, 0.97)
	if disabled: text_colour = Color(0.45, 0.52, 0.6)
	var baseline := (size.y - font.get_height(name_size)) * 0.5 + font.get_ascent(name_size)
	var name_width := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	var key_width := 0.0
	var chip_size := 15
	if key_text != "": key_width = FONT_NUM.get_string_size(key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, chip_size).x + 22.0
	var x := 28.0
	if centred: x = (size.x - name_width - (key_width + 12.0 if key_text != "" else 0.0)) * 0.5
	draw_string(font, Vector2(x, baseline), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1 if centred else size.x - 40.0, name_size, text_colour) # centred names are never cut (2026-10-30: 이름 수정 read 이름 수)
	if key_text != "":
		var chip := Rect2(Vector2(x + name_width + 12.0, 0) if centred else Vector2(size.x - key_width - 16.0, 0), Vector2(key_width, 28))
		chip.position.y = (size.y - chip.size.y) * 0.5
		draw_rect(chip, Color(colour.darkened(0.6), 0.95))
		draw_rect(chip, Color(colour, 0.85 if lit else 0.5), false, 1.0)
		var chip_base := chip.position.y + (chip.size.y - FONT_NUM.get_height(chip_size)) * 0.5 + FONT_NUM.get_ascent(chip_size)
		draw_string(FONT_NUM, Vector2(chip.position.x + 11.0, chip_base), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, chip_size, colour.lightened(0.55))
