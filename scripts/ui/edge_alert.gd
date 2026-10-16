extends Control
## Light along the four screen edges when things go badly (user request 2026-10-15, revised):
##  - low health: a steady red band, stronger the lower it is;
##  - the shield nearly gone: a steady faint cyan band;
##  - the shield just broken: one flash that fades out once;
##  - nothing at all while the shield recharges, and nothing ever blinks or throbs.
## Drawing only; it reads the run state and ignores the mouse.

var run # the run scene (scripts/core/run.gd)
var _flash := 0.0
var _low_hp := false
var _low_shield := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func notify_break() -> void:
	_flash = 1.0

func _process(dt: float) -> void:
	if run == null or run.state == null: return
	_flash = move_toward(_flash, 0.0, dt * 2.0) # 0.5 s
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
	# Steady bands that switch on and off with a margin (no fading, no throbbing, and no flicker while the numbers hover at the edge).
	var hp_part: float = state.hp / maxf(1.0, state.max_hp)
	if _low_hp: _low_hp = hp_part < 0.36
	else: _low_hp = hp_part < 0.30
	if _low_hp: _band(Color(1.0, 0.12, 0.18), 0.34, 170.0)
	var shield_max: float = maxf(1.0, state.stat("shield"))
	var shield_part: float = state.shield / shield_max
	var shield_live: bool = state.shield_lock <= 0.0 and state.shield > 0.0
	if _low_shield: _low_shield = shield_live and shield_part < 0.28
	else: _low_shield = shield_live and shield_part < 0.20
	if _low_shield: _band(Color(0.30, 0.85, 1.0), 0.16, 110.0)
	if _flash > 0.0: _band(Color(0.70, 0.95, 1.0), 0.55, 170.0) # the break: a steady band for a moment, then gone
