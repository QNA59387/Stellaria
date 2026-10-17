extends Control
## A volume bar of the sound tab: twenty slanted segments that fill up to the value; a click or a drag on it sets the value.
## (The arrow keys switch the panel's tabs, so the keyboard changes the value with the - and + buttons next to it.)

signal changed(value: float)

const SEGMENTS := 20
var value := 1.0
var colour := Color(0.28, 0.85, 1.0)

func _init() -> void:
	custom_minimum_size = Vector2(0, 44)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_value(new_value: float) -> void:
	value = clampf(new_value, 0.0, 1.0)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var pressed_now: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var dragging: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if not pressed_now and not dragging: return
	var at: float = (event as InputEventMouse).position.x
	# Round to the nearest segment, so 0 and 100 % are easy to hit.
	set_value(snappedf(clampf(at / size.x, 0.0, 1.0), 1.0 / float(SEGMENTS)))
	changed.emit(value)
	accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.09, 0.9))
	draw_rect(Rect2(Vector2.ZERO, size), Color(colour, 0.3), false, 1.0)
	var gap := 4.0
	var slant := 6.0
	var width := (size.x - 16.0 - gap * float(SEGMENTS - 1)) / float(SEGMENTS)
	var lit := int(round(value * float(SEGMENTS)))
	for k in SEGMENTS:
		var x := 8.0 + float(k) * (width + gap)
		var top := 8.0
		var bottom := size.y - 8.0
		var shape := PackedVector2Array([Vector2(x + slant, top), Vector2(x + width + slant, top), Vector2(x + width, bottom), Vector2(x, bottom)])
		var fraction := float(k) / float(SEGMENTS - 1)
		var on := k < lit
		var fill := colour.lerp(Color(1.0, 0.8, 0.35), fraction * fraction) if on else Color(colour, 0.12)
		draw_colored_polygon(shape, fill)
		if on:
			draw_line(Vector2(x + slant, top + 1.0), Vector2(x + width + slant, top + 1.0), Color(1, 1, 1, 0.5), 1.2)
			draw_rect(Rect2(x - 1.0, top - 2.0, width + slant + 2.0, bottom - top + 4.0), Color(fill, 0.10), false, 3.0)
