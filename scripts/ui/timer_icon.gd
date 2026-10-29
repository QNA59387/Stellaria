extends Control
## HUD icon with a clock sweep: a dark wedge grows clockwise from twelve o'clock as time
## runs out. Used for active buffs (left top) and timed skills (left bottom). The name and
## effect appear as a tooltip when the mouse rests on the icon.

const Icons = preload("res://scripts/ui/icons.gd")
const BACK := Color(0.03, 0.06, 0.13, 0.88)
const SWEEP := Color(0.0, 0.01, 0.04, 0.72)

var glyph := ""
var color := Color.WHITE
## Part of the time that is left, 1 = full, 0 = over.
var remaining := 1.0
var caption := ""       # Small text under the glyph, such as a count.
var font: Font
## Without the box and sweep: just the glyph, used beside the health and shield bars.
var plain := false
## The last three seconds of a buff: the time is drawn red.
var urgent := false

func _init() -> void:
	custom_minimum_size = Vector2(46, 46)
	mouse_filter = Control.MOUSE_FILTER_PASS

func update(part: float, text: String = "") -> void:
	part = clampf(part, 0.0, 1.0)
	if is_equal_approx(part, remaining) and text == caption: return
	remaining = part
	caption = text
	queue_redraw()

## Points of the elapsed wedge, clockwise from the top, reaching right to the edge of the box (so the corners are swept too);
## empty when nothing has elapsed.
func sweep_points(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var elapsed := 1.0 - remaining
	if elapsed <= 0.001: return points
	points.append(center)
	var steps := maxi(2, int(ceil(elapsed * 64.0)))
	for i in steps + 1:
		var d := Vector2.from_angle(-PI / 2 + TAU * elapsed * float(i) / steps)
		var reach := radius / maxf(absf(d.x), absf(d.y))
		points.append(center + d * reach)
	return points

func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var center := size / 2
	if plain:
		_draw_glyph(center, minf(size.x, size.y) * 0.36)
		return
	var style := StyleBoxFlat.new()
	style.bg_color = BACK
	style.set_corner_radius_all(9)
	draw_style_box(style, box)
	# What has run out is filled with the colour of the buff, faint and see-through; the glyph is drawn over it, the hand over the glyph and the
	# time over the hand; in the last three seconds the time turns red.
	var wedge := sweep_points(center, minf(size.x, size.y) * 0.5 - 2.0)
	if wedge.size() >= 3: draw_colored_polygon(wedge, Color(color, 0.30))
	_draw_glyph(center + Vector2(0, -4 if caption != "" else 0), minf(size.x, size.y) * 0.22)
	if wedge.size() >= 3: draw_line(center, wedge[wedge.size() - 1], Color(1, 1, 1, 0.95), 1.8, true)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0, 0, 0, 0)
	frame.set_corner_radius_all(9)
	frame.border_color = color
	frame.set_border_width_all(2)
	draw_style_box(frame, box)
	if caption != "" and font != null:
		var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 6.0
		draw_rect(Rect2(Vector2((size.x - tw) / 2.0, size.y - 16), Vector2(tw, 15)), Color(0, 0, 0, 0.78))
		draw_string(font, Vector2(0, size.y - 5), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(1.0, 0.25, 0.25) if urgent else Color(0.95, 0.98, 1.0))

func _draw_glyph(at: Vector2, unit: float) -> void:
	var bright := color.lightened(0.35)
	if glyph.begins_with("ult:"):
		Icons.ult_glyph(self, glyph.substr(4), at, unit * 1.7)
		return
	if glyph.begins_with("status:"):
		Icons.draw_status(self, glyph.substr(7), at, unit * 1.5, Time.get_ticks_msec() * 0.001)
		return
	if Icons.is_buff(glyph):
		Icons.buff_glyph(self, glyph, at, unit * 1.25, color)
		return
	match glyph:
		"move":       # four arrows
			for i in 4:
				var direction := Vector2.from_angle(i * PI / 2)
				var side := direction.orthogonal()
				draw_line(at + direction * unit * 0.2, at + direction * unit * 0.85, bright, 2.4, true)
				draw_colored_polygon(PackedVector2Array([at + direction * unit * 1.35, at + direction * unit * 0.75 + side * unit * 0.42, at + direction * unit * 0.75 - side * unit * 0.42]), bright)
		"mouse":      # mouse with the left button lit
			var body := PackedVector2Array()
			for i in 16:
				var angle := i * TAU / 16.0
				body.append(at + Vector2(cos(angle) * 0.72, sin(angle) * 1.15) * unit)
			draw_colored_polygon(body, bright)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-0.66, -0.25) * unit, at + Vector2(-0.52, -0.8) * unit, at + Vector2(-0.2, -1.08) * unit, at + Vector2(-0.06, -1.12) * unit, at + Vector2(-0.06, -0.25) * unit]), Color.WHITE)
			draw_line(at + Vector2(0, -1.12) * unit, at + Vector2(0, -0.2) * unit, BACK, 1.6, true)
			draw_line(at + Vector2(-0.7, -0.2) * unit, at + Vector2(0.7, -0.2) * unit, BACK, 1.6, true)
		"odds":       # a die showing five
			var half := unit * 1.0
			draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2), bright)
			for pip: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0, 0), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
				draw_circle(at + pip * unit, unit * 0.17, BACK)
		"book":       # open book
			draw_colored_polygon(PackedVector2Array([at + Vector2(-1.25, -0.75) * unit, at + Vector2(-0.08, -0.5) * unit, at + Vector2(-0.08, 0.95) * unit, at + Vector2(-1.25, 0.7) * unit]), bright)
			draw_colored_polygon(PackedVector2Array([at + Vector2(1.25, -0.75) * unit, at + Vector2(0.08, -0.5) * unit, at + Vector2(0.08, 0.95) * unit, at + Vector2(1.25, 0.7) * unit]), Color.WHITE)
			for row: float in [-0.25, 0.1, 0.45]:
				draw_line(at + Vector2(0.3, row - 0.12) * unit, at + Vector2(1.0, row - 0.22) * unit, BACK, 1.2, true)
		"dash":       # two forward chevrons
			for k in 2:
				var x := (-0.7 + 0.9 * float(k)) * unit
				draw_polyline(PackedVector2Array([at + Vector2(x, -0.95 * unit), at + Vector2(x + 0.7 * unit, 0.0), at + Vector2(x, 0.95 * unit)]), bright, 2.6, true)
		"pause":      # two bars
			draw_rect(Rect2(at + Vector2(-0.75, -0.95) * unit, Vector2(0.5, 1.9) * unit), bright)
			draw_rect(Rect2(at + Vector2(0.25, -0.95) * unit, Vector2(0.5, 1.9) * unit), bright)
		"heart":
			draw_circle(at + Vector2(-0.5, -0.3) * unit, unit * 0.62, color)
			draw_circle(at + Vector2(0.5, -0.3) * unit, unit * 0.62, color)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-1.08, 0.0) * unit, at + Vector2(1.08, 0.0) * unit, at + Vector2(0, 1.2) * unit]), color)
			draw_circle(at + Vector2(-0.55, -0.45) * unit, unit * 0.2, Color(1, 1, 1, 0.6))
		"luck":       # four-point star
			var star := PackedVector2Array()
			for i in 8: star.append(at + Vector2.from_angle(-PI / 2 + i * TAU / 8) * unit * (1.25 if i % 2 == 0 else 0.42))
			draw_colored_polygon(star, bright)
		"rapid":      # double chevron
			for offset: float in [-0.55, 0.45]:
				draw_polyline(PackedVector2Array([at + Vector2(offset - 0.45, -0.9) * unit, at + Vector2(offset + 0.45, 0) * unit, at + Vector2(offset - 0.45, 0.9) * unit]), bright, 3.0, true)
		"triple":     # three shots
			for offset: float in [-0.8, 0.0, 0.8]:
				draw_line(at + Vector2(offset, 0.9) * unit, at + Vector2(offset, -0.9) * unit, bright, 3.0, true)
				draw_circle(at + Vector2(offset, -0.9) * unit, 2.2, Color.WHITE)
		"pierce":     # arrow through a bar
			draw_line(at + Vector2(-1.1, 0) * unit, at + Vector2(1.1, 0) * unit, bright, 3.0, true)
			draw_colored_polygon(PackedVector2Array([at + Vector2(1.3, 0) * unit, at + Vector2(0.5, -0.6) * unit, at + Vector2(0.5, 0.6) * unit]), bright)
			draw_line(at + Vector2(-0.2, -1.0) * unit, at + Vector2(-0.2, 1.0) * unit, Color(color.darkened(0.2), 0.9), 2.0, true)
		"overcharge": # lightning bolt
			draw_colored_polygon(PackedVector2Array([at + Vector2(0.35, -1.25) * unit, at + Vector2(-0.75, 0.2) * unit, at + Vector2(-0.05, 0.2) * unit,
				at + Vector2(-0.35, 1.25) * unit, at + Vector2(0.75, -0.2) * unit, at + Vector2(0.05, -0.2) * unit]), bright)
		"phase":      # shield
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -1.15) * unit, at + Vector2(0.95, -0.7) * unit, at + Vector2(0.8, 0.45) * unit,
				at + Vector2(0, 1.2) * unit, at + Vector2(-0.8, 0.45) * unit, at + Vector2(-0.95, -0.7) * unit]), bright)
			draw_line(at + Vector2(0, -0.7) * unit, at + Vector2(0, 0.7) * unit, BACK, 2.0, true)
		"freeze":     # snow crystal
			for i in 3:
				var direction := Vector2.from_angle(i * PI / 3)
				draw_line(at - direction * unit * 1.15, at + direction * unit * 1.15, bright, 2.2, true)
		"nova":       # ring burst
			draw_arc(at, unit * 0.95, 0, TAU, 24, bright, 2.5, true)
			draw_circle(at, unit * 0.32, Color.WHITE)
		"sun":        # sun with rays
			draw_circle(at, unit * 0.55, bright)
			for i in 8: draw_line(at + Vector2.from_angle(i * TAU / 8) * unit * 0.8, at + Vector2.from_angle(i * TAU / 8) * unit * 1.25, bright, 2.0, true)
		"judgment":   # falling beam
			draw_line(at + Vector2(0, -1.2) * unit, at + Vector2(0, 0.7) * unit, bright, 4.0, true)
			draw_line(at + Vector2(-0.9, 0.9) * unit, at + Vector2(0.9, 0.9) * unit, bright, 2.5, true)
		"meteor":     # falling rock with a tail
			draw_line(at + Vector2(-1.1, -1.1) * unit, at + Vector2(0.3, 0.3) * unit, Color(color, 0.75), 3.0, true)
			draw_circle(at + Vector2(0.45, 0.45) * unit, unit * 0.55, bright)
		"singularity": # spiral
			draw_arc(at, unit * 1.05, 0.4, 0.4 + PI * 1.4, 20, bright, 2.2, true)
			draw_arc(at, unit * 0.55, PI, PI * 2.5, 16, bright, 2.2, true)
			draw_circle(at, unit * 0.2, Color.WHITE)
		_:
			draw_circle(at, unit * 0.7, bright)

## The coloured hover box (RichTip, 2026-10-29).
func _make_custom_tooltip(for_text: String) -> Object:
	return preload("res://scripts/ui/rich_tip.gd").make(for_text)
