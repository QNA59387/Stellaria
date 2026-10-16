extends Control
## The ultimate gauge: a ring that fills with the charge, SPACE inside, and a pulsing glow when it is ready.

const Icons = preload("res://scripts/ui/icons.gd")
var value := 0.0 # 0..1
var ready_to_fire := false
var title := "ULT"
var ship_id := "orion"

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(72, 72)
	size = Vector2(72, 72)

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 6.0
	var time := Time.get_ticks_msec() * 0.001
	var colour := Color("ffd15c") if ready_to_fire else Color("5cc8ff")
	if ready_to_fire:
		var pulse := 0.5 + 0.5 * sin(time * 6.0)
		draw_circle(c, r + 5.0 + 3.0 * pulse, Color(colour, 0.20 + 0.15 * pulse))
	draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.18), 5.0, true)
	if value > 0.002:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(value, 0.0, 1.0), 40, colour, 5.0, true)
	var font := get_theme_default_font()
	Icons.draw_ult(self, ship_id, c + Vector2(0, -6), r - 12.0, (0.5 + 0.5 * sin(time * 6.0)) if ready_to_fire else 0.0)
	draw_string(font, c + Vector2(-30, r - 2.0), "SPACE" if ready_to_fire else "%d%%" % int(value * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 60, 11, Color(colour.lightened(0.3), 0.95))
