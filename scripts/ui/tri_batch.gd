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

func tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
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
