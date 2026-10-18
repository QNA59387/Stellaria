extends Control
## The background of the main menu and the screens reached from it (user request 2026-10-18): the picture of a nebula, drifting very slowly, with a few
## twinkling stars and the edges darkened so the buttons stand out. Pure drawing; it never takes the mouse.

const TEXTURE := preload("res://assets/theme/menu_background.png")
const STARS := 90

var _time := 0.0

func _init() -> void:
	name = "NebulaBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(dt: float) -> void:
	_time += dt
	if is_visible_in_tree(): queue_redraw()

func _noise(i: int, j: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(j) * 78.233) * 43758.5453, 1.0)

func _draw() -> void:
	var texture_size := TEXTURE.get_size()
	var cover := maxf(size.x / texture_size.x, size.y / texture_size.y) * (1.10 + 0.02 * sin(_time * 0.07))
	var shown := texture_size * cover
	var pan := Vector2(sin(_time * 0.05) * 22.0, cos(_time * 0.04) * 12.0)
	draw_texture_rect(TEXTURE, Rect2((size - shown) * 0.5 + pan, shown), false)
	for k in STARS:
		var at := Vector2(_noise(k, 1) * size.x, _noise(k, 2) * size.y)
		var twinkle := 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * (0.6 + 1.6 * _noise(k, 3)) + float(k)))
		var radius := 0.8 + 1.4 * _noise(k, 4)
		draw_circle(at, radius, Color(0.75, 0.88, 1.0, 0.55 * twinkle))
		if radius > 1.8: draw_line(at - Vector2(radius * 3.0, 0), at + Vector2(radius * 3.0, 0), Color(0.8, 0.9, 1.0, 0.25 * twinkle), 1.0)
	# The edges, darker.
	var clear := Color(0.0, 0.01, 0.03, 0.0)
	var dark := Color(0.0, 0.01, 0.03, 0.62)
	var depth := size.y * 0.30
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, depth), Vector2(0, depth)]), PackedColorArray([dark, dark, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, size.y), Vector2(size.x, size.y), Vector2(size.x, size.y - depth), Vector2(0, size.y - depth)]), PackedColorArray([dark, dark, clear, clear]))
	var side := size.x * 0.18
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(side, 0), Vector2(side, size.y), Vector2(0, size.y)]), PackedColorArray([Color(dark, 0.45), clear, clear, Color(dark, 0.45)]))
	draw_polygon(PackedVector2Array([Vector2(size.x, 0), Vector2(size.x - side, 0), Vector2(size.x - side, size.y), Vector2(size.x, size.y)]), PackedColorArray([Color(dark, 0.45), clear, clear, Color(dark, 0.45)]))
