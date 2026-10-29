extends SceneTree
## Infected 레이저 / 저격 (2026-10-30 user): a boundless hit, not a kill through the shield -- a shield stops it once, without one it kills.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 3)
	s.shield = 30.0; s.shield_lock = 0.0; s.invincible = 0.0
	var hp0: float = s.hp
	s.hurt(INF)
	check(is_equal_approx(float(s.hp), hp0) and s.shield <= 0.0, "a shield stops a boundless hit once")
	s.shield_lock = 99.0; s.invincible = 0.0
	s.hurt(INF)
	check(float(s.hp) <= 0.0, "without a shield it kills")
	check(is_finite(float(s.damage_taken)) and is_finite(float(s.shield_absorbed)), "records stay finite")
	var t := State.new()
	t.setup(root.get_node("App").source_catalog, 4)
	t.ult_fortress = 3.0; t.ult_absorbed = 0.0
	t.hurt(INF)
	check(is_equal_approx(t.Ultimates.fortress_charge(t), t.Ultimates.FORTRESS_CAP), "철벽 요새 takes a boundless hit as the full 1000%")
	print("BOUNDLESS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
