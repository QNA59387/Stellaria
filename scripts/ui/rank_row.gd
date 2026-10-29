extends Button
## One line of the leaderboard (user request 2026-10-18), drawn by hand: the place in large numerals (gold, silver and bronze for the first three),
## the entry number small and the name in bold, the record on the right in gold, the grade as a round medal. `text` keeps the whole line as words.

const Fonts = preload("res://scripts/ui/fonts.gd")
const Medal = preload("res://scripts/ui/medal.gd")
const FONT_NUM := preload("res://assets/fonts/Orbitron-Bold.ttf")
const ACCENT := Color(0.28, 0.85, 1.0)
const PODIUM := [Color(1.0, 0.78, 0.25), Color(0.74, 0.8, 0.9), Color(0.86, 0.52, 0.3)]
const GOLD_TEXT := Color(1.0, 0.9, 0.55)

var place := 1
var entry_id := ""
var player := ""
var value_text := ""
var extra_text := ""
var tier := 0
var tier_name := ""
var tier_colour := Color(0.32, 0.36, 0.41)
var order := -1
var _time := 0.0
var _sweep := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(0, 54)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	for key in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]: add_theme_stylebox_override(key, StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		add_theme_color_override(key, Color(0, 0, 0, 0))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _process(dt: float) -> void:
	_sweep += dt
	if is_hovered() or has_focus():
		_time += dt
		queue_redraw()
	elif place <= 3 and is_visible_in_tree(): queue_redraw() # the podium's light sweep

func _shape(grow: float = 0.0) -> PackedVector2Array:
	var cut := 9.0
	var w := size.x + grow * 2.0
	var h := size.y + grow * 2.0
	var o := Vector2(-grow, -grow)
	return PackedVector2Array([o, o + Vector2(w - cut, 0), o + Vector2(w, cut), o + Vector2(w, h), o + Vector2(cut, h), o + Vector2(0, h - cut), o])

## Draws a record: the number part in the digits font and any words after it in the UI font.
func _value(right: float, baseline: float, text: String, size_px: int, colour: Color) -> float:
	var cut_at := -1
	for i in text.length():
		if text.unicode_at(i) > 127:
			cut_at = i
			break
	var number := text if cut_at < 0 else text.substr(0, cut_at).strip_edges()
	var words := "" if cut_at < 0 else text.substr(cut_at)
	var ui := Fonts.ui_bold()
	var words_width := ui.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x if words != "" else 0.0
	var number_font: Font = FONT_NUM if number != "" and cut_at != 0 else ui
	var number_size := size_px - 3 if number_font == FONT_NUM else size_px
	var number_width := number_font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x if number != "" else 0.0
	var gap := 4.0 if number != "" and words != "" else 0.0
	var left := right - words_width - gap - number_width
	if number != "": draw_string(number_font, Vector2(left, baseline), number, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size, colour)
	if words != "": draw_string(ui, Vector2(left + number_width + gap, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, colour)
	return left

func _draw() -> void:
	var lit := is_hovered() or has_focus()
	var podium := place <= 3
	var accent: Color = PODIUM[place - 1] if podium else ACCENT
	var pulse := 0.5 + 0.5 * sin(_time * 4.0)
	var fill := Color(accent.darkened(0.7), 0.9) if podium else Color(0.04, 0.09, 0.15, 0.85)
	if lit: fill = Color(accent.darkened(0.55), 0.95)
	draw_colored_polygon(_shape(), fill)
	if lit:
		for k in 2: draw_polyline(_shape(2.0 + 2.0 * float(k)), Color(accent, (0.2 - 0.07 * float(k)) * (0.6 + 0.4 * pulse)), 2.0, true)
	draw_polyline(_shape(), Color(accent, 0.95 if lit else (0.6 if podium else 0.3)), 1.6 if lit else 1.0, true)
	draw_rect(Rect2(0, 0, 6 if podium else 4, size.y - 9.0), accent)
	if podium:
		# A slanted band of light crossing the row every few seconds (staggered by place), clipped to the row.
		var cycle := 3.6
		var phase := fmod(_sweep + float(place) * 0.5, cycle) / 1.1
		if phase < 1.0:
			var cx := lerpf(-80.0, size.x + 80.0, phase)
			var band := PackedVector2Array([Vector2(cx - 30.0, size.y), Vector2(cx + 10.0, 0), Vector2(cx + 50.0, 0), Vector2(cx + 10.0, size.y)])
			var clipped := Geometry2D.intersect_polygons(band, _shape())
			for piece: PackedVector2Array in clipped: draw_colored_polygon(piece, Color(1, 1, 1, 0.09 if place == 1 else 0.06))
	# Names and records in the place's metal; from 4th pure white (the silver is a cooler, blue-grey tone with its plaque and frame).
	var metal: Color = accent.lightened(0.3) if podium else Color.WHITE
	var ui := Fonts.ui_bold()
	var name_size := 23 if podium else 21
	var baseline := (size.y - ui.get_height(name_size)) * 0.5 + ui.get_ascent(name_size)
	# The place: the podium's on a round plaque of its metal (1 gold, 2 silver, 3 bronze, user 2026-10-29), from 4th a plain white number.
	var place_size := 24 if podium else 22
	var place_text := str(place)
	var place_width := FONT_NUM.get_string_size(place_text, HORIZONTAL_ALIGNMENT_LEFT, -1, place_size).x
	var place_base := (size.y - FONT_NUM.get_height(place_size)) * 0.5 + FONT_NUM.get_ascent(place_size)
	var plaque := Vector2(48.0, size.y * 0.5)
	if podium:
		draw_circle(plaque, 19.0, accent.darkened(0.55))
		draw_circle(plaque, 17.0, accent)
		draw_circle(plaque + Vector2(-3, -4), 12.0, accent.lightened(0.25))
		draw_arc(plaque, 17.0, -2.7, -0.9, 12, Color(1, 1, 1, 0.65), 2.0, true)
		draw_string(FONT_NUM, Vector2(plaque.x - place_width * 0.5, place_base), place_text, HORIZONTAL_ALIGNMENT_LEFT, -1, place_size, accent.darkened(0.7))
	else:
		draw_string(FONT_NUM, Vector2(plaque.x - place_width * 0.5, place_base), place_text, HORIZONTAL_ALIGNMENT_LEFT, -1, place_size, Color.WHITE)
	if place == 1:
		# A small crown on top of the plaque.
		var c := plaque + Vector2(0, -20)
		var crown := PackedVector2Array([c + Vector2(-10, 4), c + Vector2(-10, -5), c + Vector2(-5, -1), c + Vector2(0, -8), c + Vector2(5, -1), c + Vector2(10, -5), c + Vector2(10, 4)])
		draw_colored_polygon(crown, accent.lightened(0.3))
		draw_polyline(crown + PackedVector2Array([crown[0]]), accent.darkened(0.5), 1.0, true)
	# The entry number and the name.
	var x := 92.0
	if entry_id != "":
		var id_base := (size.y - FONT_NUM.get_height(14)) * 0.5 + FONT_NUM.get_ascent(14)
		draw_string(FONT_NUM, Vector2(x, id_base), entry_id, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.62, 0.76))
		x += FONT_NUM.get_string_size(entry_id, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14.0
	draw_string(ui, Vector2(x, baseline), player, HORIZONTAL_ALIGNMENT_LEFT, maxf(60.0, size.x * 0.4 - x), name_size, metal)
	# The grade medal at the right edge, the order of a gold one before it.
	var medal_centre := Vector2(size.x - 34.0, size.y * 0.5 - 4.0)
	Medal.paint(self, medal_centre, 14.0, tier, tier_colour, 1.0 if lit else 0.0)
	var right := size.x - 72.0
	if order >= 0 and tier >= 3:
		var tag := "#%d" % order
		var tag_width := FONT_NUM.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(FONT_NUM, Vector2(right - tag_width, (size.y - FONT_NUM.get_height(14)) * 0.5 + FONT_NUM.get_ascent(14)), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.78, 0.3))
		right -= tag_width + 16.0
	var left := _value(right, baseline, value_text, 22, metal)
	if extra_text != "": _value(left - 26.0, baseline + 1.0, extra_text, 17, Color(0.56, 0.68, 0.8))
