extends SceneTree
## 레이저 특전's afterglow (2026-12-11 user): the beam's path hurts for 0.5 s, once per enemy, so a meteor that crosses it after the
## shot is still hit; an enemy the shot itself hit is not hit again; after 0.5 s the path is harmless. Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 4)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF
	s.stats.perk_laser = 1.0
	return s
func park(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 2)
	e.hp = 1.0e6; e.max_hp = 1.0e6; e.speed = 0.0; e.velocity = Vector2.ZERO; e.entered = true
	return e
func verify() -> void:
	# An enemy that steps onto the path 0.2 s after the shot is hit once.
	var s := fresh()
	s.Synergy.fire_beam(s, Vector2(100, 400), Vector2.RIGHT, 50.0)
	var late := park(s, Vector2(-500, -500))
	s.Synergy.step_perks(s, 0.2)
	late.pos = Vector2(700, 400)
	s.Synergy.step_perks(s, 0.05)
	var after_first: float = float(late.hp)
	check(after_first < 1.0e6, "a meteor crossing the path 0.25 s after the shot takes the beam's damage (%.0f)" % (1.0e6 - after_first))
	s.Synergy.step_perks(s, 0.05)
	check(is_equal_approx(float(late.hp), after_first), "only once")
	# The shot's own target is not hit again by the afterglow.
	s = fresh()
	var target := park(s, Vector2(600, 400))
	s.Synergy.fire_beam(s, Vector2(100, 400), Vector2.RIGHT, 50.0)
	var after_shot: float = float(target.hp)
	check(after_shot < 1.0e6, "the shot itself hits")
	for i in 5: s.Synergy.step_perks(s, 0.05)
	check(is_equal_approx(float(target.hp), after_shot), "the afterglow does not hit the shot's own targets again")
	# After 0.5 s the path is harmless and the beam is gone.
	s = fresh()
	s.Synergy.fire_beam(s, Vector2(100, 400), Vector2.RIGHT, 50.0)
	for i in 12: s.Synergy.step_perks(s, 0.05)
	var gone := park(s, Vector2(700, 400))
	s.Synergy.step_perks(s, 0.05)
	check(is_equal_approx(float(gone.hp), 1.0e6) and s.beams.is_empty(), "after 0.5 s nothing is hurt and the beam is removed")
	print("LASER_AFTERGLOW checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
