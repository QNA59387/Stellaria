extends Control
## The ultimate gauge, Overwatch style: a ring of twenty segments (one per 5% of charge) round the emblem. The gaps between segments are
## parallel-sided and all the same width. A tag under the emblem shows the charge in percent (Orbitron) and turns into SPACE when ready.

const Icons = preload("res://scripts/ui/icons.gd")
const TAG_FONT = preload("res://assets/fonts/Orbitron-Bold.ttf")
const SEGMENTS := 20
const GAP := 1.6
const THICK := 6.0
var value := 0.0 # 0..1
var ready_to_fire := false
var title := "ULT"
var ship_id := "orion"

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS # hovering shows what the ultimate does
	custom_minimum_size = Vector2(72, 92)
	size = Vector2(72, 92)

func _process(_dt: float) -> void:
	queue_redraw()

## One ring segment between two angles as a polygon whose side edges are parallel to the dividing line, so every gap is GAP wide.
func segment(c: Vector2, radius: float, a0: float, a1: float, open_end: bool = false) -> PackedVector2Array:
	var outer := radius + THICK * 0.5
	var inner := radius - THICK * 0.5
	var half := GAP * 0.5
	var end_half := 0.0 if open_end else half # a part-filled segment ends on a plain radial cut
	var points := PackedVector2Array()
	var d0 := Vector2.from_angle(a0)
	var d1 := Vector2.from_angle(a1)
	var corners: Array[Vector2] = [
		d0 * sqrt(outer * outer - half * half) + d0.rotated(PI * 0.5) * half,
		d1 * sqrt(outer * outer - end_half * end_half) - d1.rotated(PI * 0.5) * end_half,
		d1 * sqrt(inner * inner - end_half * end_half) - d1.rotated(PI * 0.5) * end_half,
		d0 * sqrt(inner * inner - half * half) + d0.rotated(PI * 0.5) * half,
	]
	var start := corners[0].angle()
	var end := corners[1].angle()
	if end < start: end += TAU
	for k in 5: points.append(c + Vector2.from_angle(lerpf(start, end, float(k) / 4.0)) * outer)
	var back_start := corners[2].angle()
	var back_end := corners[3].angle()
	if back_start < back_end: back_start += TAU
	for k in 5: points.append(c + Vector2.from_angle(lerpf(back_start, back_end, float(k) / 4.0)) * inner)
	return points

func _draw() -> void:
	var c := Vector2(size.x * 0.5, 36.0)
	var r := 32.0
	var time := Time.get_ticks_msec() * 0.001
	var pulse := 0.5 + 0.5 * sin(time * 6.0)
	var colour := Color("ffd15c") if ready_to_fire else Color("5cc8ff")
	if ready_to_fire: draw_circle(c, r + 2.0 + 3.0 * pulse, Color(colour, 0.16 + 0.12 * pulse))
	var step := TAU / SEGMENTS
	for i in SEGMENTS:
		var a0 := -PI * 0.5 + float(i) * step
		var shape := segment(c, r, a0, a0 + step)
		draw_colored_polygon(shape, Color(1, 1, 1, 0.16))
		var fill := clampf(value * SEGMENTS - float(i), 0.0, 1.0)
		if ready_to_fire: fill = 1.0
		# The lit part is as long as the charge: a segment that is 3/5 full is lit for 3/5 of its length (43% = 8 whole segments + 3/5 of the next).
		if fill >= 1.0: draw_colored_polygon(shape, Color(colour.lightened(0.15 * pulse if ready_to_fire else 0.0), 1.0))
		elif fill >= 0.08:
			var part := segment(c, r, a0, a0 + step * fill, true)
			if not Geometry2D.triangulate_polygon(part).is_empty(): draw_colored_polygon(part, colour)
	Icons.draw_ult(self, ship_id, c, r - 8.0, pulse if ready_to_fire else 0.0)
	var tag := Rect2(Vector2(c.x - 27.0, 72.0), Vector2(54, 19))
	draw_rect(tag, Color(0.02, 0.03, 0.07, 0.95))
	draw_rect(tag, colour, false, 1.5)
	var text := "SPACE" if ready_to_fire else "%d%%" % int(value * 100.0)
	draw_string(TAG_FONT, Vector2(tag.position.x, tag.position.y + 15.0), text, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 12 if ready_to_fire else 14, Color(1, 1, 1))
