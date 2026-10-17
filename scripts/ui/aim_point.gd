extends Node2D
## The aiming point (user request 2026-10-15): while a run is being played the system cursor is
## hidden and a crosshair follows the mouse: a thin ring that turns slowly, four ticks, a bright
## centre dot and a soft glow. It contracts and flashes for an instant whenever a shot leaves,
## and tightens when the mouse is over an enemy that can be hit. Nothing else changes: the mouse
## still picks the target and the click destination as before. It disappears (and the system cursor
## returns) while a card draw, panel, pause or the end screen is open.

var run # the run scene (scripts/core/run.gd)
var _kick := 0.0
var _last_fire := 0.0

func _ready() -> void:
	z_index = 200
	top_level = true

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## User request 2026-10-17: the pointer is the ordinary system one (as in the original), always above every window; the crosshair is off.
const USE_CROSSHAIR := false

func _active() -> bool:
	if not USE_CROSSHAIR: return false
	return run != null and run.state != null and run.modal_kind == "" and run.state.cards.is_empty() and not run.state.over and not run.state.paused

func _process(dt: float) -> void:
	var active := _active()
	visible = active
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if active else Input.MOUSE_MODE_VISIBLE
	if not active: return
	global_position = get_global_mouse_position()
	# A shot just left when the fire timer jumps back up.
	var fire_timer: float = run.state.fire_timer
	if fire_timer > _last_fire + 0.05: _kick = 1.0
	_last_fire = fire_timer
	_kick = move_toward(_kick, 0.0, dt * 6.0)
	queue_redraw()

func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var over_enemy := false
	for enemy: Dictionary in run.state.enemies:
		if enemy.hp > 0 and Vector2(enemy.pos).distance_to(global_position) < float(enemy.radius) * 1.4:
			over_enemy = true
			break
	var colour := Color(1.0, 0.45, 0.55) if over_enemy else Color(0.55, 0.95, 1.0)
	var ring := 15.0 - 3.0 * (1.0 if over_enemy else 0.0) - 4.0 * _kick
	# Soft glow, the ring in two passes, ticks and the dot.
	draw_circle(Vector2.ZERO, ring + 6.0, Color(colour, 0.10))
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 40, Color(colour, 0.25), 4.0, true)
	for k in 4:
		var start := t * 0.9 + float(k) * TAU / 4.0
		draw_arc(Vector2.ZERO, ring, start, start + TAU / 4.0 * 0.62, 10, Color(colour.lerp(Color.WHITE, 0.4), 0.95), 1.8, true)
	var ticks := PackedVector2Array()
	for k in 4:
		var d := Vector2.from_angle(float(k) * PI * 0.5)
		ticks.append(d * (ring + 4.0)); ticks.append(d * (ring + 11.0 + 3.0 * _kick))
	draw_multiline(ticks, Color(colour, 0.9), 2.0, true)
	draw_circle(Vector2.ZERO, 2.6 + 1.6 * _kick, Color(1, 1, 1, 0.95))
	draw_arc(Vector2.ZERO, ring + 10.0 + 6.0 * _kick, 0.0, TAU, 40, Color(colour, 0.35 * _kick), 2.0, true)
