extends Control
## A volume bar of the sound tab: twenty slanted segments with smooth 1% fractional fill
## (so 23% visually fills 4.6 segments rather than snapping to 25%); click or drag sets 1% increments.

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
	set_value(snappedf(clampf((at - 8.0) / maxf(1.0, size.x - 16.0), 0.0, 1.0), 0.01))
	changed.emit(value)
	accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.09, 0.9))
	draw_rect(Rect2(Vector2.ZERO, size), Color(colour, 0.3), false, 1.0)
	var gap := 4.0
	var slant := 6.0
	var width := (size.x - 16.0 - gap * float(SEGMENTS - 1)) / float(SEGMENTS)
	var exact_seg := value * float(SEGMENTS)
	for k in SEGMENTS:
		var x := 8.0 + float(k) * (width + gap)
		var top := 8.0
		var bottom := size.y - 8.0
		var shape := PackedVector2Array([Vector2(x + slant, top), Vector2(x + width + slant, top), Vector2(x + width, bottom), Vector2(x, bottom)])
		var fraction := float(k) / float(SEGMENTS - 1)
		draw_colored_polygon(shape, Color(colour, 0.12))
		var seg_fill := clampf(exact_seg - float(k), 0.0, 1.0)
		if seg_fill > 0.001:
			var fw := width * seg_fill
			var fill_shape := PackedVector2Array([Vector2(x + slant, top), Vector2(x + fw + slant, top), Vector2(x + fw, bottom), Vector2(x, bottom)])
			var fill := colour.lerp(Color(1.0, 0.8, 0.35), fraction * fraction)
			draw_colored_polygon(fill_shape, fill)
			draw_line(Vector2(x + slant, top + 1.0), Vector2(x + fw + slant, top + 1.0), Color(1, 1, 1, 0.5), 1.2)
			draw_rect(Rect2(x - 1.0, top - 2.0, fw + slant + 2.0, bottom - top + 4.0), Color(fill, 0.10), false, 3.0)
