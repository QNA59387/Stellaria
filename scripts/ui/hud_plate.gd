extends Control
const TriBatch = preload("res://scripts/ui/tri_batch.gd")
var _batch := TriBatch.new() # one draw call for all the shapes (2026-10-29)
## A dark panel with the corners cut off, the HUD's backing plate (user choice 2026-10-15, frame E): same
## chamfered outline as the level-up cards. Drawing only; it never takes the mouse.

const FILL := Color(0.03, 0.06, 0.14, 0.72)
const LINE := Color(0.27, 0.89, 1.0, 0.85)

var cut := 12.0
var accent := LINE

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	_draw_shapes()
	_batch.flush(get_canvas_item())

func _draw_shapes() -> void:
	var w := size.x
	var h := size.y
	var c := minf(cut, minf(w, h) * 0.4)
	var points := PackedVector2Array([Vector2(c, 0), Vector2(w, 0), Vector2(w, h - c), Vector2(w - c, h), Vector2(0, h), Vector2(0, c)])
	_batch.polygon(points, FILL)
	_batch.polyline(points + PackedVector2Array([points[0]]), accent, 2.0, true)
