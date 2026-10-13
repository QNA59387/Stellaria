extends Control
## Tutorial spotlight: darkens the whole screen except the given rectangles.
## It never takes the mouse, so the game underneath stays playable.

const SHADE := Color(0.0, 0.0, 0.02, 0.72)
const RIM := Color(0.38, 0.9, 0.91, 0.9)
var holes: Array[Rect2] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_holes(rects: Array[Rect2]) -> void:
	if rects == holes: return
	holes = rects.duplicate()
	visible = not holes.is_empty()
	queue_redraw()

## The dark area as rectangles: horizontal bands between the edges of the holes, each band
## cut where a hole covers it.
func shade_rects(area: Rect2) -> Array[Rect2]:
	var edges: Array[float] = [area.position.y, area.end.y]
	for hole: Rect2 in holes:
		for y: float in [hole.position.y, hole.end.y]:
			if y > area.position.y and y < area.end.y and not edges.has(y): edges.append(y)
	edges.sort()
	var out: Array[Rect2] = []
	for i in edges.size() - 1:
		var top := edges[i]
		var bottom := edges[i + 1]
		var spans: Array[Vector2] = []
		for hole: Rect2 in holes:
			if hole.position.y <= top and hole.end.y >= bottom: spans.append(Vector2(maxf(hole.position.x, area.position.x), minf(hole.end.x, area.end.x)))
		spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var x := area.position.x
		for span: Vector2 in spans:
			if span.x > x: out.append(Rect2(x, top, span.x - x, bottom - top))
			x = maxf(x, span.y)
		if x < area.end.x: out.append(Rect2(x, top, area.end.x - x, bottom - top))
	return out

func _draw() -> void:
	if holes.is_empty(): return
	for rect: Rect2 in shade_rects(Rect2(Vector2.ZERO, size)): draw_rect(rect, SHADE)
	for hole: Rect2 in holes: draw_rect(hole, RIM, false, 2.0)
