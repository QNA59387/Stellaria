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
## Locked (Overwatch's "cannot use" look, user request 2026-10-23): grey ring, a red slash over the emblem and LOCK on the tag.
var locked := false
var title := "ULT"
var ship_id := "orion"
## The moment it fills (user request 2026-10-21, as when an Overwatch ultimate is ready): a burst that
## decays from 1, then light that keeps running round the full ring.
var _burst := 0.0
var _was_ready := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS # hovering shows what the ultimate does
	custom_minimum_size = Vector2(72, 92)
	size = Vector2(72, 92)
	tooltip_text = "궁극기\nSPACE로 사용합니다."

func _make_custom_tooltip(for_text: String) -> Object:
	return preload("res://scripts/ui/rich_tip.gd").make(for_text)

func _process(dt: float) -> void:
	if ready_to_fire and not _was_ready: _burst = 1.0
	_was_ready = ready_to_fire
	_burst = maxf(0.0, _burst - dt * 1.4)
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
	if ready_to_fire:
		# A gold halo that breathes, in soft layers.
		for k in 5: draw_circle(c, r + 4.0 + 3.0 * pulse + float(k) * 3.5, Color(colour, (0.10 + 0.06 * pulse) * (1.0 - float(k) / 5.0)), true, -1.0, true)
	var step := TAU / SEGMENTS
	var sweep := fposmod(time * 1.6, 1.0) * TAU - PI * 0.5
	for i in SEGMENTS:
		var a0 := -PI * 0.5 + float(i) * step
		var shape := segment(c, r, a0, a0 + step)
		draw_colored_polygon(shape, Color(1, 1, 1, 0.16))
		var fill := clampf(value * SEGMENTS - float(i), 0.0, 1.0)
		if ready_to_fire: fill = 1.0
		# The lit part is as long as the charge: a segment that is 3/5 full is lit for 3/5 of its length (43% = 8 whole segments + 3/5 of the next).
		if fill >= 1.0:
			var lift := 0.0
			if ready_to_fire:
				# Light running round the full ring: segments light up as the sweep passes them.
				var behind := fposmod(sweep - (a0 + step * 0.5), TAU)
				lift = 0.15 * pulse + 0.65 * maxf(0.0, 1.0 - behind / 1.2)
			draw_colored_polygon(shape, Color(colour.lerp(Color.WHITE, lift), 1.0))
		elif fill >= 0.08:
			var part := segment(c, r, a0, a0 + step * fill, true)
			if not Geometry2D.triangulate_polygon(part).is_empty(): draw_colored_polygon(part, colour)
	Icons.draw_ult(self, ship_id, c, r - 8.0, pulse if ready_to_fire else 0.0)
	if ready_to_fire:
		# Sparks circling just outside the ring, and the head of the sweep.
		for k in 6:
			var a := time * 2.2 + float(k) * TAU / 6.0
			var p := c + Vector2.from_angle(a) * (r + 7.0 + 1.5 * sin(time * 7.0 + float(k)))
			draw_circle(p, 1.6, Color(1.0, 0.97, 0.85, 0.9), true, -1.0, true)
		draw_circle(c + Vector2.from_angle(sweep) * r, 3.5, Color(1, 1, 1, 0.95), true, -1.0, true)
	if _burst > 0.0:
		# The burst the moment it fills: a white flash over the emblem and two rings racing outward.
		draw_circle(c, r - 4.0, Color(1, 1, 1, 0.55 * _burst * _burst), true, -1.0, true)
		for k in 2:
			var spread := clampf((1.0 - _burst) * 1.3 - float(k) * 0.25, 0.0, 1.0)
			if spread > 0.0 and spread < 1.0: draw_arc(c, r + 4.0 + 30.0 * spread, 0.0, TAU, 48, Color(colour.lightened(0.4), 1.0 - spread), 3.0 * (1.0 - spread) + 1.0, true)
	if locked:
		draw_circle(c, r + THICK * 0.5 + 1.0, Color(0.05, 0.05, 0.08, 0.72), true, -1.0, true)
		draw_arc(c, r - 6.0, 0.0, TAU, 40, Color(1.0, 0.25, 0.28), 3.0, true)
		var d := Vector2.from_angle(-PI * 0.25) * (r - 6.0)
		draw_line(c - d, c + d, Color(1.0, 0.25, 0.28), 3.5, true)
	var tag := Rect2(Vector2(c.x - 27.0, 72.0), Vector2(54, 19))
	draw_rect(tag, Color(0.02, 0.03, 0.07, 0.95))
	if ready_to_fire: draw_rect(tag.grow(2.0 + 1.5 * pulse), Color(colour, 0.35 * pulse), false, 3.0)
	draw_rect(tag, Color(1.0, 0.25, 0.28) if locked else colour, false, 1.5)
	var text := "LOCK" if locked else ("SPACE" if ready_to_fire else "%d%%" % int(value * 100.0))
	draw_string(TAG_FONT, Vector2(tag.position.x, tag.position.y + 15.0), text, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 12 if ready_to_fire else 14, Color(1, 1, 1))
