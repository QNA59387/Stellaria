extends Control
## Light along the four screen edges when things go badly (user request 2026-10-15, revised):
##  - low health: a steady red band, stronger the lower it is;
##  - the shield nearly gone: a steady faint cyan band;
##  - the shield just broken: one flash that fades out once;
##  - nothing at all while the shield recharges, and nothing ever blinks or throbs.
## Drawing only; it reads the run state and ignores the mouse.

var run # the run scene (scripts/core/run.gd)
var _flash := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func notify_break() -> void:
	_flash = 1.0

func _process(dt: float) -> void:
	if run == null or run.state == null: return
	_flash = move_toward(_flash, 0.0, dt * 1.3)
	queue_redraw()

func _band(colour: Color, strength: float, depth: float) -> void:
	if strength <= 0.003: return
	var w := size.x
	var h := size.y
	var clear := Color(colour, 0.0)
	var solid := Color(colour, clampf(strength, 0.0, 1.0))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, depth), Vector2(0, depth)]), PackedColorArray([solid, solid, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, h - depth), Vector2(w, h - depth), Vector2(w, h), Vector2(0, h)]), PackedColorArray([clear, clear, solid, solid]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(depth, 0), Vector2(depth, h), Vector2(0, h)]), PackedColorArray([solid, clear, clear, solid]))
	draw_polygon(PackedVector2Array([Vector2(w - depth, 0), Vector2(w, 0), Vector2(w, h), Vector2(w - depth, h)]), PackedColorArray([clear, solid, solid, clear]))

func _draw() -> void:
	if run == null or run.state == null: return
	var state: RefCounted = run.state
	if state.over: return
	var hp_part: float = state.hp / maxf(1.0, state.max_hp)
	if hp_part < 0.35:
		var need := (0.35 - hp_part) / 0.35
		_band(Color(1.0, 0.12, 0.18), 0.16 + 0.34 * need, 150.0 + 90.0 * need)
	var shield_max: float = maxf(1.0, state.stat("shield"))
	if state.shield_lock <= 0.0 and state.shield > 0.0 and state.shield / shield_max < 0.25:
		_band(Color(0.30, 0.85, 1.0), 0.16, 110.0)
	if _flash > 0.0:
		_band(Color(0.70, 0.95, 1.0), 0.75 * _flash * _flash, 200.0 * (0.6 + 0.4 * _flash))
