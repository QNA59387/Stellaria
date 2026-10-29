extends Control
const TriBatch = preload("res://scripts/ui/tri_batch.gd")
var _batch := TriBatch.new() # one draw call for all the shapes (2026-10-29)
## The health and shield bars of the HUD (user request 2026-10-18): slanted segments like the Overwatch bars, one per 20 points, with a wide black
## gap at every 100 like the League of Legends bars. When the bar holds so much that a segment would be thinner than a few pixels the unit
## grows by fives (20 -> 100 -> 500 ...) and so does the heavy divider. `value` and `max_value` work like a ProgressBar's; the first child
## label (made by the HUD) carries the numbers.

const Fonts = preload("res://scripts/ui/fonts.gd")

var value := 0.0:
	set(new_value):
		value = new_value
		queue_redraw()
var max_value := 100.0:
	set(new_value):
		max_value = maxf(1.0, new_value)
		queue_redraw()
var colour := Color("ff4d6d")
## "plus" (health) or "shield"; drawn thin, left of the segments.
var glyph := ""
var unit := 20.0
var big := 100.0
var slant := 7.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	_draw_shapes()
	_batch.flush(get_canvas_item())

func _draw_shapes() -> void:
	var h := size.y
	var left := 0.0
	if glyph != "":
		_glyph(Vector2(10.0, h * 0.5))
		left = 24.0
	var track := size.x - left - slant
	var step_unit := unit
	var step_big := big
	while max_value / step_unit > track / 4.5:
		step_unit *= 5.0
		step_big *= 5.0
	var count := int(ceil(max_value / step_unit - 0.0001))
	var gap := 2.0
	# Every `step_big` points a wide black gap instead of a thin one (League of Legends style, user request 2026-10-20).
	# The black gap is 1.5x the ordinary 2 px one (user request 2026-10-21: it was too wide at 7 px).
	var big_gap := 1.0
	var bigs := 0
	for i in range(1, count): if is_zero_approx(fposmod(float(i) * step_unit, step_big)): bigs += 1
	# The last segment holds only what is left (70 with units of 20: three full and one of 10), so it is
	# drawn that much narrower and counts as full when the bar is full (user request 2026-10-20).
	var units := max_value / step_unit
	var step := (track - big_gap * float(bigs)) / units
	var shown := clampf(value, 0.0, max_value)
	var dark := Color(0.02, 0.04, 0.09, 0.78)
	var edge := Color(colour.lightened(0.5), 0.45)
	var shift := 0.0
	for i in count:
		if i > 0 and is_zero_approx(fposmod(float(i) * step_unit, step_big)):
			var xb := left + step * float(i) + shift - gap
			_batch.polygon(PackedVector2Array([Vector2(xb + slant, -1.0), Vector2(xb + gap + big_gap + slant, -1.0), Vector2(xb + gap + big_gap, h + 1.0), Vector2(xb, h + 1.0)]), Color(0, 0, 0, 0.95))
			shift += big_gap
		var x0 := left + step * float(i) + shift
		var capacity := minf(1.0, units - float(i))
		var x1 := x0 + step * capacity - gap
		var shape := PackedVector2Array([Vector2(x0 + slant, 0), Vector2(x1 + slant, 0), Vector2(x1, h), Vector2(x0, h)])
		_batch.polygon(shape, dark)
		var fraction := segment_fill(shown, max_value, step_unit, i)
		if fraction > 0.0:
			var reach := (x1 - x0) * fraction
			var filled := PackedVector2Array([Vector2(x0 + slant, 0), Vector2(x0 + slant + reach, 0), Vector2(x0 + reach, h), Vector2(x0, h)])
			_batch.polygon(filled, colour.darkened(0.25))
			var upper := PackedVector2Array([Vector2(x0 + slant, 0), Vector2(x0 + slant + reach, 0), Vector2(x0 + reach + slant * 0.5, h * 0.5), Vector2(x0 + slant * 0.5, h * 0.5)])
			_batch.polygon(upper, colour)
			_batch.line(Vector2(x0 + slant, 0.5), Vector2(x0 + slant + reach, 0.5), Color(1, 1, 1, 0.55), 1.0)
		_batch.polyline(shape + PackedVector2Array([shape[0]]), edge if fraction > 0.0 else Color(edge, 0.22), 1.0, false)

## How full segment `index` is (0..1) for `value` of `max_value` in units of `unit`; the last
## segment's capacity is the remainder, so a full bar fills every segment completely.
static func segment_fill(value: float, max_value: float, unit: float, index: int) -> float:
	var capacity := minf(unit, max_value - float(index) * unit)
	if capacity <= 0.0: return 0.0
	return clampf((clampf(value, 0.0, max_value) - float(index) * unit) / capacity, 0.0, 1.0)

func _glyph(at: Vector2) -> void:
	var line := Color(colour.lightened(0.35), 0.95)
	if glyph == "plus":
		_batch.line(at + Vector2(-6, 0), at + Vector2(6, 0), line, 2.4, false)
		_batch.line(at + Vector2(0, -6), at + Vector2(0, 6), line, 2.4, false)
	else:
		var shield := PackedVector2Array([at + Vector2(-6, -6), at + Vector2(6, -6), at + Vector2(6, 1), at + Vector2(0, 7), at + Vector2(-6, 1), at + Vector2(-6, -6)])
		_batch.polyline(shield, line, 2.0, false)
