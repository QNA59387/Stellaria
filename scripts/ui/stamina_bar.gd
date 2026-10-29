extends Control
const TriBatch = preload("res://scripts/ui/tri_batch.gd")
var _batch := TriBatch.new() # one draw call for all the shapes (2026-10-29)
## The stamina gauge under the shield bar (user request 2026-10-15): three cells of 20 (more with the special card), yellow.
## Each cell fills as the stamina passes through it; a dash empties one cell (it flashes as it goes) and
## while there is less than one full cell the first cell throbs red-orange to say a dash is not ready.
## A dash turns the whole gauge white for a moment and leaves the spent cell as a white ghost draining away (user request 2026-10-21).

const CELL_VALUE := 20.0
const GAP := 4.0
const YELLOW := Color(1.0, 0.84, 0.18)

var value := 60.0
var max_value := 60.0
var _shown := 60.0
var _flash := 0.0
var _spent_from := 0.0
var _spent := 0.0
var _drawn_look := Vector4(-1, -1, -1, -1)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(330, 12)

func _process(dt: float) -> void:
	if value < _shown - 0.5:
		_flash = 1.0
		_spent_from = maxf(_spent_from if _spent > 0.0 else 0.0, _shown)
		_spent = 1.0
	_shown = move_toward(_shown, value, dt * 220.0)
	_flash = move_toward(_flash, 0.0, dt * 2.2)
	_spent = move_toward(_spent, 0.0, dt * 2.0)
	# Redraw only while it changes (CPU pass 2026-10-23).
	var look := Vector4(_shown, _flash, _spent, max_value)
	if look != _drawn_look:
		_drawn_look = look
		queue_redraw()

func _draw() -> void:
	_draw_shapes()
	_batch.flush(get_canvas_item())

func _draw_shapes() -> void:
	var cells := maxi(1, roundi(max_value / CELL_VALUE))
	var cell_w := (size.x - GAP * float(cells - 1)) / float(cells)
	var per_cell := CELL_VALUE
	var time := Time.get_ticks_msec() * 0.001
	for k in cells:
		var rect := Rect2(float(k) * (cell_w + GAP), 0.0, cell_w, size.y)
		var fill := clampf((_shown - float(k) * per_cell) / per_cell, 0.0, 1.0)
		var points := PackedVector2Array([rect.position + Vector2(4, 0), Vector2(rect.end.x, rect.position.y), rect.end - Vector2(4, 0), Vector2(rect.position.x, rect.end.y)])
		_batch.polygon(points, Color(0.04, 0.05, 0.10, 0.85))
		# The spent part: a white ghost of what the dash took, fading.
		var ghost := clampf((_spent_from - float(k) * per_cell) / per_cell, 0.0, 1.0)
		if _spent > 0.0 and ghost > fill:
			var spent := PackedVector2Array([Vector2(rect.position.x + 4.0 + cell_w * fill, rect.position.y), Vector2(rect.position.x + cell_w * ghost, rect.position.y), Vector2(rect.position.x + cell_w * ghost - 4.0, rect.end.y), Vector2(rect.position.x + cell_w * fill, rect.end.y)])
			_batch.polygon(spent, Color(1, 1, 1, 0.85 * _spent))
		if fill > 0.0:
			var filled := PackedVector2Array([rect.position + Vector2(4, 0), Vector2(rect.position.x + cell_w * fill, rect.position.y), Vector2(rect.position.x + cell_w * fill - 4.0, rect.end.y), Vector2(rect.position.x, rect.end.y)])
			var colour := YELLOW.lerp(Color.WHITE, 0.9 * _flash)
			_batch.polygon(filled, colour)
			_batch.line(rect.position + Vector2(4, 1), Vector2(rect.position.x + cell_w * fill, rect.position.y + 1.0), Color(1, 1, 1, 0.55), 1.0, true)
		var edge := Color(0.95, 0.80, 0.25, 0.85).lerp(Color.WHITE, _flash)
		if k == 0 and _shown < per_cell - 0.01:
			edge = Color(1.0, 0.45, 0.25).lerp(Color(1.0, 0.8, 0.5), 0.5 + 0.5 * sin(time * 9.0))
		_batch.polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), edge, 1.4, true)
