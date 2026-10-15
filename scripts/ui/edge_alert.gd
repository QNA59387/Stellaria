extends Control
## Light along the four screen edges when things go badly (user request 2026-10-15):
##  - low health: red, throbbing like a heartbeat faster and harder the lower it is;
##  - the shield nearly gone: a faint cyan flicker;
##  - the shield just broken: a hard cyan-white flash that fades into a dull blue band;
##  - while it recharges: that band slowly brightens toward the blue of a whole shield, and a pulse
##    runs the moment it is back.
## Drawing only; it reads the run state and ignores the mouse.

var run # the run scene (scripts/core/run.gd)
var _flash := 0.0
var _back_flash := 0.0
var _was_locked := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func notify_break() -> void:
	_flash = 1.0

func _process(dt: float) -> void:
	if run == null or run.state == null: return
	var locked: bool = run.state.shield_lock > 0.0
	if _was_locked and not locked: _back_flash = 1.0
	_was_locked = locked
	_flash = move_toward(_flash, 0.0, dt * 1.3)
	_back_flash = move_toward(_back_flash, 0.0, dt * 1.6)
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
	var time := Time.get_ticks_msec() * 0.001
	# Low health.
	var hp_part: float = state.hp / maxf(1.0, state.max_hp)
	if hp_part < 0.35:
		var need := (0.35 - hp_part) / 0.35
		var beat := pow(maxf(0.0, sin(time * (4.5 + 5.0 * need))), 3.0)
		_band(Color(1.0, 0.12, 0.18), (0.14 + 0.40 * need) * (0.55 + 0.45 * beat), 150.0 + 90.0 * need)
	var shield_max: float = maxf(1.0, state.stat("shield"))
	if state.shield_lock > 0.0:
		# Broken: a dull blue band that warms up as the recharge nears its end.
		var progress: float = 1.0 - state.shield_lock / 10.0
		var slow := 0.5 + 0.5 * sin(time * (1.4 + 1.6 * progress))
		_band(Color(0.25, 0.55, 0.95).lerp(Color(0.45, 0.90, 1.0), progress), (0.07 + 0.22 * progress) * (0.65 + 0.35 * slow), 120.0 + 60.0 * progress)
	elif state.shield > 0.0 and state.shield / shield_max < 0.25:
		var flicker := 0.5 + 0.5 * sin(time * 11.0) * sin(time * 3.7)
		_band(Color(0.30, 0.85, 1.0), 0.16 * flicker, 110.0)
	if _flash > 0.0:
		_band(Color(0.70, 0.95, 1.0), 0.75 * _flash * _flash, 200.0 * (0.6 + 0.4 * _flash))
	if _back_flash > 0.0:
		_band(Color(0.55, 0.95, 1.0), 0.45 * _back_flash, 160.0 + 80.0 * (1.0 - _back_flash))
