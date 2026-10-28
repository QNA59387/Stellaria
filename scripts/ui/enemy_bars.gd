extends RefCounted
## The health bar over an enemy, in five looks (user request 2026-10-17): a League-of-Legends style bar, cut into small divisions per 10 health
## and larger ones per 100 (and a heavy one per 1000), inside a different frame for each look. When there is too much health for 1.8 px per small
## division the unit grows by tens (100 / 1000 / 10000 ...), so the pattern stays readable on a boss-sized bar.
##   0 롤        dark frame, thin black dividers, tall ones at every 100
##   1 금속      bevelled gold-grey frame with rivets
##   2 네온      glowing outline, bright fill
##   3 크리스탈  slanted glass plate
##   4 가시      dark red frame with spikes standing at every 100
## Pure drawing: the world gives the canvas, the rectangle and the numbers.

const NAMES := ["롤", "금속", "네온", "크리스탈", "가시"]
const MIN_GAP := 1.5

## The smallest division in health units for a bar `width` px wide holding `max_hp`.
static func unit_for(max_hp: float, width: float) -> float:
	var unit := 5.0
	while max_hp / unit > width / MIN_GAP: unit *= 10.0
	return unit

static func fill_colour(style: int, fraction: float) -> Color:
	match style:
		2: return Color(0.25, 0.95, 1.0).lerp(Color(1.0, 0.35, 0.85), clampf((0.6 - fraction) / 0.6, 0.0, 1.0))
		3: return Color(0.55, 0.85, 1.0).lerp(Color(0.55, 0.55, 1.0), clampf((0.6 - fraction) / 0.6, 0.0, 1.0))
		4: return Color(0.95, 0.25, 0.25).lerp(Color(1.0, 0.7, 0.2), clampf((fraction - 0.5) / 0.5, 0.0, 1.0)).darkened(0.1)
		_: return Color(0.35, 0.95, 0.45).lerp(Color(1.0, 0.78, 0.25), clampf((0.75 - fraction) / 0.35, 0.0, 1.0)).lerp(Color(1.0, 0.25, 0.28), clampf((0.35 - fraction) / 0.25, 0.0, 1.0))

## Draws the bar with its top-left corner at `left`. `fraction` and `ghost` run 0..1 (the ghost is the part just lost, drawn white).
static func draw(c: CanvasItem, style: int, left: Vector2, width: float, height: float, fraction: float, ghost: float, max_hp: float, targeted: bool, time: float) -> void:
	style = clampi(style, 0, NAMES.size() - 1)
	var colour := fill_colour(style, fraction)
	var slant := 5.0 if style == 3 else 0.0
	var body := Rect2(left, Vector2(width, height))
	_frame_back(c, style, body, slant, targeted)
	# The health: a darker body, a lighter upper half and a bright top line; the lost part in white.
	var edge := _clip(body, slant)
	if ghost > fraction: _fill(c, body, fraction, ghost, Color(1, 1, 1, 0.95), slant)
	if fraction > 0.0:
		_fill(c, body, 0.0, fraction, colour.darkened(0.32), slant)
		_fill(c, Rect2(body.position, Vector2(width, height * 0.55)), 0.0, fraction, colour, slant)
		c.draw_line(left + Vector2(slant, 1.0), left + Vector2(maxf(slant, width * fraction), 1.0), Color(1, 1, 1, 0.6), 1.2)
		if style == 2:
			c.draw_rect(Rect2(left - Vector2(0, 1), Vector2(width * fraction, height + 2)), Color(colour, 0.18))
		if style == 3:
			c.draw_line(left + Vector2(width * fraction * 0.2 + slant, height), left + Vector2(width * fraction * 0.2 + slant + height * 0.6, 0), Color(1, 1, 1, 0.35), 2.0)
	_dividers(c, style, body, max_hp, slant)
	_frame_front(c, style, body, slant, targeted, edge, time)

## The part of a rectangle between two fractions as a polygon that follows the slanted ends of the crystal look.
static func _fill(c: CanvasItem, body: Rect2, from: float, to: float, colour: Color, slant: float) -> void:
	var x0 := body.position.x + body.size.x * from
	var x1 := body.position.x + body.size.x * to
	var top := body.position.y
	var bottom := body.end.y
	if x1 - x0 < 0.5: return
	if slant <= 0.0:
		c.draw_rect(Rect2(x0, top, x1 - x0, bottom - top), colour)
		return
	c.draw_colored_polygon(PackedVector2Array([Vector2(x0 + slant * (1.0 - (x0 - body.position.x) / maxf(1.0, body.size.x)), top), Vector2(x1 + slant, top), Vector2(x1, bottom), Vector2(x0, bottom)]), colour)

static func _clip(body: Rect2, slant: float) -> PackedVector2Array:
	return PackedVector2Array([body.position + Vector2(slant, 0), Vector2(body.end.x + slant, body.position.y), body.end, Vector2(body.position.x, body.end.y)])

static func _frame_back(c: CanvasItem, style: int, body: Rect2, slant: float, targeted: bool) -> void:
	match style:
		1:
			c.draw_rect(body.grow(3.0), Color(0.34, 0.30, 0.20, 0.98))
			c.draw_rect(body.grow(1.0), Color(0.03, 0.03, 0.05, 0.98))
		2:
			c.draw_rect(body, Color(0.01, 0.03, 0.07, 0.88))
		3:
			c.draw_colored_polygon(_clip(body.grow(1.5), slant), Color(0.04, 0.07, 0.14, 0.9))
		4:
			c.draw_rect(body.grow(2.5), Color(0.10, 0.02, 0.04, 0.98))
			c.draw_rect(body, Color(0.02, 0.0, 0.02, 0.98))
		_:
			c.draw_rect(body.grow(2.0), Color(0.0, 0.0, 0.0, 0.92))
			c.draw_rect(body, Color(0.07, 0.08, 0.11, 0.95))

static func _frame_front(c: CanvasItem, style: int, body: Rect2, slant: float, targeted: bool, edge: PackedVector2Array, time: float) -> void:
	var lit := Color(1.0, 0.92, 0.5, 0.95) if targeted else Color(0.78, 0.84, 0.92, 0.8)
	match style:
		1:
			c.draw_line(body.position + Vector2(-3, -3), Vector2(body.end.x + 3, body.position.y - 3), Color(1.0, 0.92, 0.6, 0.9), 1.4)
			c.draw_line(Vector2(body.position.x - 3, body.end.y + 3), body.end + Vector2(3, 3), Color(0.12, 0.10, 0.06, 0.95), 1.4)
			c.draw_rect(body.grow(3.0), lit if targeted else Color(0.62, 0.55, 0.36, 0.9), false, 1.0)
			for x: float in [body.position.x - 4.0, body.end.x + 4.0]:
				c.draw_circle(Vector2(x, body.position.y + body.size.y * 0.5), 2.2, Color(0.95, 0.85, 0.5))
				c.draw_circle(Vector2(x, body.position.y + body.size.y * 0.5), 0.9, Color(0.3, 0.22, 0.08))
		2:
			var pulse := 0.6 + 0.4 * sin(time * 4.0)
			var colour := Color(0.3, 1.0, 1.0, 0.9) if not targeted else Color(1.0, 0.95, 0.5, 0.95)
			c.draw_rect(body.grow(1.5), Color(colour, 0.25 * pulse), false, 4.0)
			c.draw_rect(body.grow(0.5), colour, false, 1.2)
		3:
			var loop := PackedVector2Array(edge)
			loop.append(edge[0])
			c.draw_polyline(loop, Color(0.7, 0.9, 1.0, 0.95) if not targeted else Color(1.0, 0.95, 0.6, 0.95), 1.6, false)
			c.draw_line(Vector2(body.position.x + slant + 2.0, body.position.y + 1.5), Vector2(body.end.x + slant - 2.0, body.position.y + 1.5), Color(1, 1, 1, 0.5), 1.0)
		4:
			c.draw_rect(body.grow(2.5), Color(0.75, 0.15, 0.2, 0.95) if not targeted else Color(1.0, 0.85, 0.4, 0.95), false, 1.2)
			# A short spike at either end.
			for side: float in [-1.0, 1.0]:
				var x: float = body.position.x if side < 0 else body.end.x
				var y := body.position.y + body.size.y * 0.5
				c.draw_colored_polygon(PackedVector2Array([Vector2(x + side * 3.0, y - 4.5), Vector2(x + side * 11.0, y), Vector2(x + side * 3.0, y + 4.5)]), Color(0.72, 0.12, 0.16))
		_:
			c.draw_rect(body.grow(2.0), lit, false, 1.4 if targeted else 1.0)

## Small divisions per unit, larger per ten units, heavy per hundred units (so 10 / 100 / 1000 health at the start).
static func _dividers(c: CanvasItem, style: int, body: Rect2, max_hp: float, slant: float) -> void:
	if max_hp <= 0.0: return
	var unit := unit_for(max_hp, body.size.x)
	var count := int(max_hp / unit)
	var dark := Color(0, 0, 0, 0.55)
	if style == 2: dark = Color(0.02, 0.1, 0.2, 0.75)
	for k in range(1, count + 1):
		var fraction := float(k) * unit / max_hp
		if fraction >= 0.999: continue
		var x := body.position.x + body.size.x * fraction
		var shift := slant * (1.0 - clampf(fraction, 0.0, 1.0))
		if k % 100 == 0:
			c.draw_line(Vector2(x + shift, body.position.y - 2.5), Vector2(x, body.end.y + 2.5), Color(1, 1, 1, 0.95), 2.4)
			c.draw_line(Vector2(x + shift, body.position.y - 2.5), Vector2(x, body.end.y + 2.5), Color(0, 0, 0, 0.5), 0.8)
		elif k % 10 == 0:
			c.draw_line(Vector2(x + shift, body.position.y - 1.0), Vector2(x, body.end.y + 1.0), Color(0, 0, 0, 0.9), 1.6)
			if style == 4:
				c.draw_colored_polygon(PackedVector2Array([Vector2(x + shift - 2.5, body.position.y - 1.0), Vector2(x + shift, body.position.y - 6.0), Vector2(x + shift + 2.5, body.position.y - 1.0)]), Color(0.8, 0.15, 0.2))
		else:
			c.draw_line(Vector2(x + shift, body.end.y - body.size.y * 0.45), Vector2(x, body.end.y), dark, 1.0)

const SegBar = preload("res://scripts/ui/seg_bar.gd")
## Units the segmented bar may count in (the smallest that keeps each segment at least SEG_MIN px).
## User request 2026-10-21: a segment per 5 health and a wide black gap every 50; when a segment would
## be thinner than SEG_MIN px both grow tenfold (50 / 500, 500 / 5000 ...). Every bar is BAR_WIDTH wide.
const BAR_WIDTH := 76.0
const SEG_MIN := 3.0

static func seg_unit(max_hp: float, width: float) -> float:
	var unit := 5.0
	while max_hp / unit > width / SEG_MIN: unit *= 10.0
	return unit

## The enemy bar in the language of the player's health bar (user request 2026-10-20): slanted
## segments with a dark track, a lit upper half and a bright top line, the part just lost in white;
## the last segment holds only the remainder, so a full bar is full to its end. Gold edge when aimed.
static func _quad(points: PackedVector2Array, colours: PackedColorArray, a: Vector2, b: Vector2, cc: Vector2, d: Vector2, colour: Color) -> void:
	points.append_array(PackedVector2Array([a, b, cc, a, cc, d]))
	for k in 6: colours.append(colour)

## 0, 1, 2, ... for triangle arrays, sliced instead of filled in a GDScript loop (performance, 2026-10-22).
static var _order := PackedInt32Array()

static func order(count: int) -> PackedInt32Array:
	if _order.size() < count:
		var grown := maxi(count, _order.size() * 2)
		var from := _order.size()
		_order.resize(grown)
		for k in range(from, grown): _order[k] = k
	return _order.slice(0, count)

## The fixed part of a bar for one maximum, width and height, relative to its left top corner (see draw_segmented).
static var _shapes := {}

static func _shape(max_hp: float, width: float, height: float) -> Dictionary:
	var key := Vector3(max_hp, width, height)
	if _shapes.has(key): return _shapes[key]
	if _shapes.size() > 256: _shapes.clear()
	var slant := 3.0
	var gap := 0.8
	var unit := seg_unit(max_hp, width)
	var big := unit * 10.0
	var units := max_hp / unit
	var count := int(ceil(units - 0.0001))
	var bigs := 0
	for i in range(1, count): if is_zero_approx(fposmod(float(i) * unit, big)): bigs += 1
	var big_gap := 1.6
	var step := (width - slant - big_gap * float(bigs)) / units
	var shift := 0.0
	var track := PackedVector2Array()
	var track_colours := PackedColorArray()
	var none := PackedColorArray()
	var dark := PackedVector2Array()
	var lit := PackedVector2Array()
	var shine := PackedVector2Array()
	var x0s := PackedFloat32Array()
	var x1s := PackedFloat32Array()
	_quad(track, track_colours, Vector2(slant - 2.0, -2.0), Vector2(width + 2.0, -2.0), Vector2(width - slant + 2.0, height + 2.0), Vector2(-2.0, height + 2.0), Color(0.0, 0.0, 0.02, 0.85))
	for i in count:
		if i > 0 and is_zero_approx(fposmod(float(i) * unit, big)): shift += big_gap
		var capacity := minf(1.0, units - float(i))
		var x0 := step * float(i) + shift
		var x1 := x0 + step * capacity - gap
		x0s.append(x0); x1s.append(x1)
		_quad(track, track_colours, Vector2(x0 + slant, 0), Vector2(x1 + slant, 0), Vector2(x1, height), Vector2(x0, height), Color(0.06, 0.07, 0.11, 0.95))
		_quad(dark, none, Vector2(x0 + slant, 0), Vector2(x1 + slant, 0), Vector2(x1, height), Vector2(x0, height), Color.WHITE)
		_quad(lit, none, Vector2(x0 + slant, 0), Vector2(x1 + slant, 0), Vector2(x1 + slant * 0.45, height * 0.55), Vector2(x0 + slant * 0.45, height * 0.55), Color.WHITE)
		_quad(shine, none, Vector2(x0 + slant, 0), Vector2(x1 + slant, 0), Vector2(x1 + slant, 1.0), Vector2(x0 + slant, 1.0), Color.WHITE)
	var shape := {"unit": unit, "count": count, "track": track, "track_colours": track_colours, "dark": dark, "lit": lit, "shine": shine, "x0s": x0s, "x1s": x1s}
	_shapes[key] = shape
	return shape

## `record`, when it has "want", receives the bar's triangles and rim so a caller can replay it moved (world.gd's bar cache).
static func draw_segmented(c: CanvasItem, left: Vector2, width: float, height: float, hp: float, max_hp: float, ghost_hp: float, targeted: bool, cut: float = 0.0, time: float = 0.0, record: Dictionary = {}) -> void:
	if max_hp <= 0.0: return
	# 절대 균열 took `cut` of the maximum away: the live bar keeps the rest of the width and the lost part
	# sits at its end as a corrupted zone (see `corrupted`).
	var full_width := width
	cut = clampf(cut, 0.0, 0.95)
	width = full_width * (1.0 - cut)
	var slant := 3.0
	var gap := 0.8
	var fraction := clampf(hp / max_hp, 0.0, 1.0)
	var colour := fill_colour(0, fraction)
	# The bar's fixed geometry (plate, tracks, every segment filled) is built once per maximum and width, relative to `left`
	# (performance, 2026-10-22: with every enemy burning each bar changed every frame and was rebuilt quad by quad). A frame
	# then takes slices of it: whole segments natively, only the partial and ghost segments in GDScript.
	var shape := _shape(max_hp, width, height)
	var move := Transform2D(0.0, left)
	var tri_points: PackedVector2Array = move * PackedVector2Array(shape.track)
	var tri_colours: PackedColorArray = PackedColorArray(shape.track_colours)
	var unit: float = shape.unit
	var count: int = shape.count
	var x0s: PackedFloat32Array = shape.x0s
	var x1s: PackedFloat32Array = shape.x1s
	var y0 := left.y
	var y1 := left.y + height
	var whole := clampi(int(floor(hp / unit + 0.0001)), 0, count)
	var lost_to := clampi(int(ceil(ghost_hp / unit - 0.0001)), 0, count)
	# The part just lost, white: only the segments between the health and the ghost.
	for i in range(whole, lost_to):
		var lost := SegBar.segment_fill(ghost_hp, max_hp, unit, i)
		var full := SegBar.segment_fill(hp, max_hp, unit, i)
		if lost <= full: continue
		var x0 := left.x + x0s[i]
		var x1 := left.x + x1s[i]
		var a := x0 + (x1 - x0) * full
		var b := x0 + (x1 - x0) * lost
		_quad(tri_points, tri_colours, Vector2(a + slant, y0), Vector2(b + slant, y0), Vector2(b, y1), Vector2(a, y1), Color(1, 1, 1, 0.92))
	# Whole segments: slices of the prebuilt bands, one colour each.
	if whole > 0:
		var bands := [[shape.dark, colour.darkened(0.3)], [shape.lit, colour], [shape.shine, Color(1, 1, 1, 0.55)]]
		for band: Array in bands:
			var points: PackedVector2Array = move * (band[0] as PackedVector2Array).slice(0, whole * 6)
			var colours := PackedColorArray()
			colours.resize(points.size())
			colours.fill(band[1])
			tri_points.append_array(points)
			tri_colours.append_array(colours)
	# The partial segment.
	if whole < count:
		var full := SegBar.segment_fill(hp, max_hp, unit, whole)
		if full > 0.0:
			var x0 := left.x + x0s[whole]
			var x1 := left.x + x1s[whole]
			var reach := x0 + (x1 - x0) * full
			_quad(tri_points, tri_colours, Vector2(x0 + slant, y0), Vector2(reach + slant, y0), Vector2(reach, y1), Vector2(x0, y1), colour.darkened(0.3))
			_quad(tri_points, tri_colours, Vector2(x0 + slant, y0), Vector2(reach + slant, y0), Vector2(reach + slant * 0.45, y0 + height * 0.55), Vector2(x0 + slant * 0.45, y0 + height * 0.55), colour)
			_quad(tri_points, tri_colours, Vector2(x0 + slant, y0), Vector2(reach + slant, y0), Vector2(reach + slant, y0 + 1.0), Vector2(x0 + slant, y0 + 1.0), Color(1, 1, 1, 0.55))
	if not tri_points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), order(tri_points.size()), tri_points, tri_colours)
	if cut > 0.0: corrupted(c, Rect2(left + Vector2(width, 0), Vector2(full_width - width, height)), time, slant)
	width = full_width
	var edge := Color(1.0, 0.86, 0.35, 0.95) if targeted else Color(0.70, 0.78, 0.90, 0.55)
	var rim := PackedVector2Array([left + Vector2(slant - 2.0, -2.0), left + Vector2(width + 2.0, -2.0), left + Vector2(width - slant + 2.0, height + 2.0), left + Vector2(-2.0, height + 2.0), left + Vector2(slant - 2.0, -2.0)])
	c.draw_polyline(rim, edge, 1.2 if targeted else 1.0, false)
	if record.has("want"):
		record.points = tri_points; record.colours = tri_colours; record.rim = rim; record.edge = edge

## Maximum health taken away (user request 2026-10-21, like the anti-heal of Overwatch): a dark violet
## stretch with diagonal stripes drifting through it, a hot magenta seam where it meets the live bar
## and a faint pulse, so the lost maximum reads as corrupted rather than empty.
static func corrupted(c: CanvasItem, rect: Rect2, time: float, slant: float = 0.0) -> void:
	if rect.size.x < 1.0: return
	# 2026-10-28 (user): leaned like the bar itself -- every point is sheared by `slant` at the top, nothing at the bottom.
	var lean := func(p: Vector2) -> Vector2: return p + Vector2(slant * (rect.end.y - p.y) / maxf(1.0, rect.size.y), 0.0)
	var shape := PackedVector2Array([lean.call(rect.position), lean.call(Vector2(rect.end.x, rect.position.y)), rect.end, Vector2(rect.position.x, rect.end.y)])
	c.draw_colored_polygon(shape, Color(0.16, 0.02, 0.20, 0.95))
	var pulse := 0.5 + 0.5 * sin(time * 4.0)
	var step := 6.0
	var shift := fposmod(time * 14.0, step)
	var x := rect.position.x - rect.size.y + shift - step
	while x < rect.end.x:
		var a := Vector2(maxf(rect.position.x, x), rect.end.y)
		var b := Vector2(minf(rect.end.x, x + rect.size.y), rect.position.y)
		if b.x > a.x: c.draw_line(lean.call(Vector2(a.x, rect.end.y - (a.x - x))), lean.call(Vector2(b.x, rect.end.y - (b.x - x))), Color(0.72, 0.18, 0.86, 0.55 + 0.2 * pulse), 1.6, false)
		x += step
	c.draw_line(lean.call(rect.position), Vector2(rect.position.x, rect.end.y), Color(1.0, 0.35, 0.95, 0.95), 2.0)
	shape.append(shape[0])
	c.draw_polyline(shape, Color(0.75, 0.25, 0.95, 0.35 + 0.25 * pulse), 1.0)

## The execute zone (2026-10-28 user): the part of the bar under the execute line, tinted red like health being lost, leaned like
## the bar, with a slanted red line at its edge.
static func execute_zone(c: CanvasItem, left: Vector2, width: float, height: float, part: float, health_part: float, slant: float = 3.0) -> void:
	if part <= 0.0: return
	var x := width * clampf(part, 0.0, 1.0)
	var fill := width * clampf(minf(part, health_part), 0.0, 1.0) # only the health actually inside the zone turns red
	if fill > 0.5:
		var zone := PackedVector2Array([left + Vector2(slant, 0), left + Vector2(fill + slant, 0), left + Vector2(fill, height), left + Vector2(0, height)])
		c.draw_colored_polygon(zone, Color(1.0, 0.16, 0.26, 0.88))
	c.draw_line(left + Vector2(x + slant + slant * 4.0 / height, -4), left + Vector2(x - slant * 4.0 / height, height + 4), Color("ff3355"), 2.0, true)

