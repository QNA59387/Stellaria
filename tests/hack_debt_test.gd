extends SceneTree
## A hacked meteor takes hits over 10 s (10% every 0.25 s) and the rest at 150% (user 2026-10-30) when the hack ends (user 2026-10-29).
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 7)
	s.spawning = false
	var e: Dictionary = s.spawn_enemy(Vector2(640, 300), 0)
	e.hp = 10000.0; e.max_hp = 10000.0
	e.hacked_left = 5
	s.Effects.hit(s, "main", e, 400.0, false)
	check(is_equal_approx(float(e.hp), 10000.0), "a hit on a hacked meteor waits")
	s.Hack.step_debts(s, 0.25)
	check(float(e.hp) < 10000.0 and float(e.hp) > 9940.0, "0.25 s later it pays 10%% (%.1f)" % float(e.hp))
	var before: float = float(e.hp)
	check(s.Hack.outstanding_debt(e) > 300.0 and not s.Hack.doomed_by_debt(e), "the remaining burst can be queried for targeting")
	s.Hack.release(s, e)
	check(float(e.hp) < before - 300.0, "the rest lands when the hack ends (%.1f)" % float(e.hp))
	check(Array(e.get("hack_debt", [])).is_empty(), "nothing is owed afterwards")
	print("HACK_DEBT checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
