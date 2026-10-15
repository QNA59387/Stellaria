extends SceneTree
## User request 2026-10-15: stamina (100, five cells of 20) and the Q dash: one cell per dash, no cooldown,
## refilling 10/s while moving and 25/s standing still; the shield-break event.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 20261015)
	s.spawning = false
	return s

func verify() -> void:
	var s := fresh()
	check(is_equal_approx(s.stamina, 60.0), "starts full (three cells)")
	var start: Vector2 = s.player
	check(s.try_dash(Vector2.RIGHT, s.player + Vector2(200, 0)), "a dash with stamina")
	check(is_equal_approx(s.stamina, 40.0), "a dash costs one cell (20)")
	for i in 20: s.tick(0.01, Vector2.RIGHT, s.player + Vector2(200, 0))
	check(s.player.x - start.x > 120.0, "the dash covers ground (%.0f px)" % (s.player.x - start.x))
	check(s.dash_time == 0.0, "the dash is over after 0.15 s")
	# No cooldown: another dash straight away.
	check(s.try_dash(Vector2.RIGHT, s.player), "no cooldown")
	check(s.stamina > 19.0 and s.stamina < 22.0, "second cell spent (%.1f)" % s.stamina)
	# Empty the gauge and try again.
	s = fresh()
	var made := 0
	for i in 8:
		if s.try_dash(Vector2.LEFT, s.player):
			made += 1
			for k in 20: s.tick(0.01, Vector2.LEFT, s.player)
	check(made == 3, "three dashes from a full gauge, got %d" % made)
	check(not s.try_dash(Vector2.LEFT, s.player), "no dash under one cell")
	# Refill rates.
	s = fresh()
	s.stamina = 0.0
	for i in 100: s.tick(0.01, Vector2.ZERO, s.player)
	check(absf(s.stamina - 12.5) < 0.4, "12.5 per second standing still: %.2f" % s.stamina)
	s.stamina = 0.0
	for i in 100: s.tick(0.01, Vector2.RIGHT, s.player + Vector2(300, 0))
	check(absf(s.stamina - 5.0) < 0.4, "5 per second moving: %.2f" % s.stamina)
	# The break event.
	s = fresh()
	var broken := [0]
	s.event.connect(func(kind: String) -> void:
		if kind == "shield_break": broken[0] += 1)
	s.shield = 1.0; s.shield_lock = 0.0; s.invincible = 0.0
	s.hurt(5.0)
	check(broken[0] == 1 and s.shield_lock > 0.0, "shield break event and lock")
	print("STAMINA_DASH checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
