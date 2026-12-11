extends RefCounted
## Same tessellation/vertex colours as the former per-wedge draw_polygon loops,
## but one indexed submission per disc/band. No resolution or animation reduction.
static var _circles: Dictionary = {}
static var _disc_indices: Dictionary = {}
static var _band_indices: Dictionary = {}

static func unit_circle(steps: int) -> PackedVector2Array:
	if _circles.has(steps): return _circles[steps]
	var points := PackedVector2Array()
	points.resize(steps + 1)
	for i in steps + 1: points[i] = Vector2.from_angle(float(i) * TAU / float(steps))
	# Bound cache cardinality even if a caller uses dynamic tessellation.
	if steps >= 3 and steps <= 128: _circles[steps] = points
	return points

static func disc_mesh(at: Vector2, radius: float, center: Color, edge: Color, steps: int) -> Dictionary:
	var unit := unit_circle(steps)
	var points := PackedVector2Array()
	points.resize(steps + 2)
	points[0] = at
	var colours := PackedColorArray()
	colours.resize(points.size())
	colours.fill(edge)
	colours[0] = center
	for i in steps + 1: points[i + 1] = at + unit[i] * radius
	if not _disc_indices.has(steps):
		if _disc_indices.size() >= 16: _disc_indices.clear()
		var order := PackedInt32Array()
		order.resize(steps * 3)
		for i in steps:
			order[i * 3] = 0
			order[i * 3 + 1] = i + 1
			order[i * 3 + 2] = i + 2
		_disc_indices[steps] = order
	return {"points": points, "colours": colours, "indices": _disc_indices[steps]}

static func band_mesh(at: Vector2, inner: float, outer: float, inside: Color, outside: Color, steps: int, from: float = 0.0, to: float = TAU) -> Dictionary:
	var unit := unit_circle(steps) if from == 0.0 and to == TAU else PackedVector2Array()
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	points.resize((steps + 1) * 2)
	colours.resize(points.size())
	for i in steps + 1:
		var d: Vector2 = unit[i] if not unit.is_empty() else Vector2.from_angle(lerpf(from, to, float(i) / steps))
		points[i * 2] = at + d * inner
		points[i * 2 + 1] = at + d * outer
		colours[i * 2] = inside
		colours[i * 2 + 1] = outside
	if not _band_indices.has(steps):
		if _band_indices.size() >= 16: _band_indices.clear()
		var order := PackedInt32Array()
		order.resize(steps * 6)
		for i in steps:
			var v := i * 2
			order[i * 6] = v
			order[i * 6 + 1] = v + 1
			order[i * 6 + 2] = v + 3
			order[i * 6 + 3] = v
			order[i * 6 + 4] = v + 3
			order[i * 6 + 5] = v + 2
		_band_indices[steps] = order
	return {"points": points, "colours": colours, "indices": _band_indices[steps]}

static func disc(canvas: CanvasItem, at: Vector2, radius: float, center: Color, edge: Color, steps: int) -> void:
	var mesh := disc_mesh(at, radius, center, edge, steps)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), mesh.indices, mesh.points, mesh.colours)

static func band(canvas: CanvasItem, at: Vector2, inner: float, outer: float, inside: Color, outside: Color, steps: int, from: float = 0.0, to: float = TAU) -> void:
	var mesh := band_mesh(at, inner, outer, inside, outside, steps, from, to)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), mesh.indices, mesh.points, mesh.colours)
