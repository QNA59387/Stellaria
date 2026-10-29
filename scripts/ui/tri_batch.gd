extends RefCounted
## Shapes gathered as triangles and sent to a canvas item in one triangle array (2026-10-29 optimisation: Godot sends each polygon,
## line, circle and rect as its own draw call; the HUD bars and the boss bar made hundreds a frame). Same arguments as CanvasItem's
## draw_* calls; `flush(canvas_item)` sends them in the order they came.

var tris := PackedVector2Array()
var cols := PackedColorArray()
static var _order := PackedInt32Array()

func flush(item: RID) -> void:
	if tris.is_empty(): return
	if _order.size() < tris.size():
		var start := _order.size()
		_order.resize(tris.size() + 1024)
		for i in range(start, _order.size()): _order[i] = i
	RenderingServer.canvas_item_add_triangle_array(item, _order.slice(0, tris.size()), tris, cols)
	tris = PackedVector2Array()
	cols = PackedColorArray()

## Probes only: counts triangles by the painter line that asked for them.
static var trace: Dictionary = {}
static var tracing := false

func tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	if tracing:
		for frame: Dictionary in get_stack():
			if not String(frame.source).ends_with("tri_batch.gd"):
				var key := "%s:%d" % [String(frame.source).get_file(), int(frame.line)]
				trace[key] = int(trace.get(key, 0)) + 1
				break
	tris.append(a); tris.append(b); tris.append(c)
	cols.append(ca); cols.append(cb); cols.append(cc)

func polygon(points: PackedVector2Array, colour: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(points)
	for i in range(0, idx.size(), 3): tri(points[idx[i]], points[idx[i + 1]], points[idx[i + 2]], colour, colour, colour)

func line(a: Vector2, b: Vector2, colour: Color, width: float = -1.0, _aa: bool = false) -> void:
	if a.distance_squared_to(b) < 0.0001: return
	var side := (b - a).normalized().orthogonal() * maxf(1.0, width) * 0.5
	tri(a + side, b + side, b - side, colour, colour, colour)
	tri(a + side, b - side, a - side, colour, colour, colour)

func polyline(points: PackedVector2Array, colour: Color, width: float = -1.0, _aa: bool = false) -> void:
	for i in points.size() - 1: line(points[i], points[i + 1], colour, width)

func polygon_colours(points: PackedVector2Array, colours: PackedColorArray) -> void:
	var idx := Geometry2D.triangulate_polygon(points)
	var last := colours.size() - 1
	for i in range(0, idx.size(), 3): tri(points[idx[i]], points[idx[i + 1]], points[idx[i + 2]], colours[mini(idx[i], last)], colours[mini(idx[i + 1], last)], colours[mini(idx[i + 2], last)])

func polyline_colours(points: PackedVector2Array, colours: PackedColorArray, width: float = -1.0, _aa: bool = false) -> void:
	var last := colours.size() - 1
	for i in points.size() - 1: line(points[i], points[i + 1], colours[mini(i, last)], width)

func multiline(points: PackedVector2Array, colour: Color, width: float = -1.0, _aa: bool = false) -> void:
	for i in range(0, points.size() - 1, 2): line(points[i], points[i + 1], colour, width)

## How many straight pieces a curve of `radius` over `angle` needs to look round: about one every 9 px of arc, 6 to 40 for a whole
## turn (2026-10-30 perf: frame time on the target CPU follows the vertex count; a 20 px ring was cut into 48-96 pieces).
static func segments(radius: float, angle: float) -> int:
	var full := clampi(int(radius * TAU / 9.0), 6, 40)
	return maxi(2, ceili(float(full) * angle / TAU))

func circle(centre: Vector2, radius: float, colour: Color, filled: bool = true, width: float = -1.0, _aa: bool = false) -> void:
	if not filled:
		arc(centre, radius, 0.0, TAU, 32, colour, width)
		return
	var n := segments(radius, TAU)
	var prev := centre + Vector2(radius, 0)
	for k in range(1, n + 1):
		var next := centre + Vector2.from_angle(float(k) * TAU / float(n)) * radius
		tri(centre, prev, next, colour, colour, colour)
		prev = next

func arc(centre: Vector2, radius: float, start: float, end: float, points: int, colour: Color, width: float = -1.0, _aa: bool = false) -> void:
	var w := maxf(1.0, width) * 0.5
	var prev_in := centre + Vector2.from_angle(start) * (radius - w)
	var prev_out := centre + Vector2.from_angle(start) * (radius + w)
	points = mini(maxi(1, points), segments(radius, absf(end - start)))
	for k in range(1, points + 1):
		var a := lerpf(start, end, float(k) / float(points))
		var cur_in := centre + Vector2.from_angle(a) * (radius - w)
		var cur_out := centre + Vector2.from_angle(a) * (radius + w)
		tri(prev_in, prev_out, cur_out, colour, colour, colour)
		tri(prev_in, cur_out, cur_in, colour, colour, colour)
		prev_in = cur_in; prev_out = cur_out

func rect(r: Rect2, colour: Color, filled: bool = true, width: float = -1.0, _aa: bool = false) -> void:
	if filled:
		tri(r.position, Vector2(r.end.x, r.position.y), r.end, colour, colour, colour)
		tri(r.position, r.end, Vector2(r.position.x, r.end.y), colour, colour, colour)
		return
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4: line(c[i], c[i + 1], colour, width)

## One batch per canvas for painters that take the canvas as an argument (NeonKinds): `on(canvas)` collects, `send(canvas)` flushes.
static var _open: Dictionary = {}
static func on(canvas: CanvasItem) -> RefCounted:
	var id := canvas.get_instance_id()
	var batch: RefCounted = _open.get(id)
	if batch == null:
		batch = load("res://scripts/ui/tri_batch.gd").new()
		_open[id] = batch
	return batch
## Painters that call one another open the canvas once each; only the outermost send draws (one call for the whole meteor).
static var _depth: Dictionary = {}
static func begin(canvas: CanvasItem) -> void:
	var id := canvas.get_instance_id()
	_depth[id] = int(_depth.get(id, 0)) + 1
static func send(canvas: CanvasItem) -> void:
	var id := canvas.get_instance_id()
	var depth := int(_depth.get(id, 0)) - 1
	if depth > 0:
		_depth[id] = depth
		return
	_depth.erase(id)
	var batch: RefCounted = _open.get(id)
	if batch != null:
		batch.flush(canvas.get_canvas_item())
		_open.erase(canvas.get_instance_id())

func add_tris(points: PackedVector2Array, colours: PackedColorArray) -> void:
	tris.append_array(points)
	cols.append_array(colours)

func multiline_colours(points: PackedVector2Array, colours: PackedColorArray, width: float = -1.0, _aa: bool = false) -> void:
	var last := colours.size() - 1
	for i in range(0, points.size() - 1, 2): line(points[i], points[i + 1], colours[mini(i / 2, last)], width)
