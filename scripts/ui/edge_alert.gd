extends Control
## Light along the four screen edges when things go badly (user request 2026-10-15, revised):
##  - low health: a steady red band, stronger the lower it is;
##  - the shield nearly gone: a steady faint cyan band;
##  - the shield just broken: one flash that fades out once;
##  - nothing at all while the shield recharges, and nothing ever blinks or throbs.
## Drawing only; it reads the run state and ignores the mouse.

var run # the run scene (scripts/core/run.gd)
var _flash := 0.0
var _drawn_key := Vector3i(-1, -1, -1)
var _was_busy := false
var _low_hp := false
var _low_shield := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

var _chips: Array[Dictionary] = []

func notify_break() -> void:
	_flash = 1.0
	# The edge light breaks with the shield: a few chips fly off the border and fall inward (kept light on purpose).
	for i in 22:
		var side := i % 4
		var along := randf()
		var at := Vector2(along * size.x, 0.0)
		var inward := Vector2(0, 1)
		match side:
			1: at = Vector2(along * size.x, size.y); inward = Vector2(0, -1)
			2: at = Vector2(0.0, along * size.y); inward = Vector2(1, 0)
			3: at = Vector2(size.x, along * size.y); inward = Vector2(-1, 0)
		_chips.append({"pos": at, "velocity": inward.rotated(randf_range(-0.7, 0.7)) * randf_range(60.0, 170.0), "age": 0.0, "life": randf_range(0.35, 0.6), "size": randf_range(3.0, 8.0), "turn": randf() * TAU})

func _process(dt: float) -> void:
	if run == null or run.state == null: return
	_flash = move_toward(_flash, 0.0, dt * 2.0) # 0.5 s
	for chip: Dictionary in _chips.duplicate():
		chip.age = float(chip.age) + dt
		chip.pos += chip.velocity * dt
		chip.turn = float(chip.turn) + dt * 9.0
		if chip.age >= chip.life: _chips.erase(chip)
	# Redraw only while something shows or changes (CPU pass 2026-10-23).
	var state: RefCounted = run.state
	var key := Vector3i(int(state.hp / maxf(1.0, state.max_hp) * 100.0), int(state.shield), int(state.shield_lock > 0.0))
	if _flash > 0.0 or not _chips.is_empty() or key != _drawn_key or _was_busy:
		_drawn_key = key
		queue_redraw()
	_was_busy = _flash > 0.0 or not _chips.is_empty()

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
	if _low_shield: _band(Color(0.30, 0.85, 1.0), 0.055, 70.0)
	if _flash > 0.0: _band(Color(0.70, 0.95, 1.0), 0.16, 90.0) # the break: a steady band for a moment, then gone
	for chip: Dictionary in _chips:
		var fade := 1.0 - float(chip.age) / float(chip.life)
		var half: float = float(chip.size) * 0.5
		var turn: float = chip.turn
		var shard := PackedVector2Array([chip.pos + Vector2.from_angle(turn) * half * 1.6, chip.pos + Vector2.from_angle(turn + 2.2) * half, chip.pos + Vector2.from_angle(turn + 4.1) * half])
		draw_colored_polygon(shard, Color(0.65, 0.92, 1.0, 0.55 * fade))
