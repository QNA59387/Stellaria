extends Control
## The target-mode switch beside the pause button: a plate with a crosshair and, under it, either a
## mouse pointer ("mouse": the enemy nearest the mouse) or a small ship ("ship": the enemy nearest
## the ship), with a short label. Drawn like the pause cap (cyan line on a dark plate).

const Fonts = preload("res://scripts/ui/fonts.gd")
const COLOUR := Color("7fd6ff")
var mode := "mouse":
	set(value):
		mode = value
		queue_redraw()

func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.02, 0.05, 0.10, 0.85)
	plate.set_corner_radius_all(8)
	plate.border_color = COLOUR
	plate.set_border_width_all(2)
	draw_style_box(plate, box)
	var c := size * 0.5 + Vector2(0, -3)
	# Crosshair brackets.
	for k in 4:
		var d := Vector2.from_angle(float(k) * PI * 0.5 + PI * 0.25)
		var corner := c + d * 9.0
		draw_line(corner, corner - d.rotated(0.8) * 4.0, COLOUR, 1.6, true)
		draw_line(corner, corner - d.rotated(-0.8) * 4.0, COLOUR, 1.6, true)
	if mode == "ship":
		var ship := PackedVector2Array([c + Vector2(0, -5), c + Vector2(4, 4), c + Vector2(0, 2), c + Vector2(-4, 4)])
		draw_colored_polygon(ship, Color(1, 1, 1, 0.95))
	else:
		var arrow := PackedVector2Array([c + Vector2(-2, -5), c + Vector2(4, 1), c + Vector2(1, 1), c + Vector2(3, 5), c + Vector2(1.5, 5.5), c + Vector2(-0.5, 1.8), c + Vector2(-2, 3)])
		draw_colored_polygon(arrow, Color(1, 1, 1, 0.95))
	draw_string(Fonts.ui_bold(), Vector2(0, size.y - 3.0), "기체" if mode == "ship" else "마우스", HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, COLOUR)
