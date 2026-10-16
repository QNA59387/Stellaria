extends Control
## The ultimate gauge, Overwatch style: a ring of twenty segments (one per 5% of charge) round the emblem. Ready: every segment lit gold, a pulsing
## halo and a SPACE tag on a dark plate under the emblem (no percent text).

const Icons = preload("res://scripts/ui/icons.gd")
const SEGMENTS := 20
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
	var r := minf(size.x, size.y) * 0.5 - 4.0
	var time := Time.get_ticks_msec() * 0.001
	var pulse := 0.5 + 0.5 * sin(time * 6.0)
	var colour := Color("ffd15c") if ready_to_fire else Color("5cc8ff")
	if ready_to_fire: draw_circle(c, r + 2.0 + 3.0 * pulse, Color(colour, 0.16 + 0.12 * pulse))
	var step := TAU / SEGMENTS
	for i in SEGMENTS:
		var a0 := -PI * 0.5 + float(i) * step + 0.045
		var a1 := -PI * 0.5 + float(i + 1) * step - 0.045
		draw_arc(c, r, a0, a1, 6, Color(1, 1, 1, 0.16), 6.0, true)
		var fill := clampf(value * SEGMENTS - float(i), 0.0, 1.0)
		if ready_to_fire: fill = 1.0
		if fill > 0.0: draw_arc(c, r, a0, a1, 6, Color(colour.lightened(0.15 * pulse if ready_to_fire else 0.0), 0.35 + 0.65 * fill), 6.0, true)
	Icons.draw_ult(self, ship_id, c, r - 8.0, pulse if ready_to_fire else 0.0)
	if ready_to_fire:
		var font := get_theme_default_font()
		var tag := Rect2(Vector2(c.x - 24.0, size.y - 15.0), Vector2(48, 15))
		draw_rect(tag, Color(0.02, 0.03, 0.07, 0.95))
		draw_rect(tag, colour, false, 1.5)
		draw_string(font, Vector2(tag.position.x, tag.position.y + 12.0), "SPACE", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 11, Color(1, 1, 1))
