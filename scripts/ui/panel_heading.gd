extends Label
## The title of the ESC panel: large letters in the display font with a glowing rule and a diamond under them.

const ACCENT := Color(0.28, 0.85, 1.0)

## A small line above the title (the English name of the screen); set it before the node is added.
var tag := "":
	set(value):
		tag = value
		custom_minimum_size = Vector2(0, 86 if tag != "" else 64)
		var pad := StyleBoxEmpty.new()
		pad.content_margin_top = 20 if tag != "" else 0
		add_theme_stylebox_override("normal", pad)
		queue_redraw()

func _init() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	custom_minimum_size = Vector2(0, 64)
	add_theme_font_override("font", load("res://assets/fonts/BlackHanSans-Regular.ttf"))
	add_theme_font_size_override("font_size", 40)
	add_theme_color_override("font_color", Color(0.93, 0.98, 1.0))
	add_theme_color_override("font_outline_color", Color(0.02, 0.2, 0.32, 0.9))
	add_theme_constant_override("outline_size", 8)

func _draw() -> void:
	if tag != "":
		var font: Font = load("res://assets/fonts/Audiowide-Regular.ttf")
		var width := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, Vector2((size.x - width) * 0.5, 17.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(ACCENT, 0.8))
	var y := size.y - 4.0
	var middle := size.x * 0.5
	var reach := minf(300.0, middle - 12.0)
	var step := reach / 20.0
	for k in 20:
		var from := middle - reach + step * float(k)
		var alpha := 0.85 * float(k) / 20.0
		draw_line(Vector2(from, y), Vector2(from + step, y), Color(ACCENT, alpha), 2.0)
		draw_line(Vector2(size.x - from, y), Vector2(size.x - from - step, y), Color(ACCENT, alpha), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(middle, y - 7.0), Vector2(middle + 7.0, y), Vector2(middle, y + 7.0), Vector2(middle - 7.0, y)]), Color(ACCENT.lightened(0.4), 0.95))
