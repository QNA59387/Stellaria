extends SceneTree

const State = preload("res://scripts/core/run_state.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func fresh(seed: int) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.spawning = false
	return s

func verify() -> void:
	# Kind 12 remains readable for old saves, but the user's removal request
	# means no live roll may create it at any point in a run.
	for elapsed: float in [0.0, 64.9, 65.0, 90.0, 180.0, 600.0]:
		var seen := {}
		var s := fresh(12000 + int(elapsed * 10.0))
		s.elapsed = elapsed
		for i in 5000:
			seen[int(EnemyCombat.roll_kind(s))] = true
		check(not seen.has(12), "explosive meteor stays out of the natural pool at %.1f s" % elapsed)
	print("EXPLOSIVE_ENEMY_REMOVAL: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
