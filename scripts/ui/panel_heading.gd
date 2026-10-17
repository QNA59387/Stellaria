extends Label
## The title of the ESC panel: large letters in the display font with a glowing rule and a diamond under them.

const ACCENT := Color(0.28, 0.85, 1.0)

func _init() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	custom_minimum_size = Vector2(0, 64)
	add_theme_font_override("font", load("res://assets/fonts/VITRO-Core.otf"))
	add_theme_font_size_override("font_size", 40)
	add_theme_color_override("font_color", Color(0.93, 0.98, 1.0))
	add_theme_color_override("font_outline_color", Color(0.02, 0.2, 0.32, 0.9))
	add_theme_constant_override("outline_size", 8)

func _draw() -> void:
	var y := size.y - 4.0
	var middle := size.x * 0.5
	draw_line(Vector2(middle - 300.0, y), Vector2(middle - 24.0, y), Color(ACCENT, 0.0), 2.0)
	for k in 20:
		var from := middle - 300.0 + 13.8 * float(k)
		draw_line(Vector2(from, y), Vector2(from + 13.8, y), Color(ACCENT, 0.85 * float(k) / 20.0), 2.0)
		draw_line(Vector2(size.x - from, y), Vector2(size.x - from - 13.8, y), Color(ACCENT, 0.85 * float(k) / 20.0), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(middle, y - 7.0), Vector2(middle + 7.0, y), Vector2(middle, y + 7.0), Vector2(middle - 7.0, y)]), Color(ACCENT.lightened(0.4), 0.95))
