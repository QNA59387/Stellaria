extends SceneTree
## The 급속 돌진체 and the final boss's corner sweeps kill through a shield; only invincibility, an invincible dash or a 무적 charge stops them.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 7)
	s.apply_ship("titan")
	s.spawning = false
	return s
func verify() -> void:
	var s := fresh()
	check(s.shield > 20.0, "fixture: a real shield")
	s.hurt(75.0, true)
	check(s.hp <= 0.0 or s.dying or s.over, "a lethal hit goes through the shield and kills")
	s = fresh()
	s.hurt(75.0)
	check(s.hp == s.max_hp and s.shield < s.stat("shield"), "an ordinary hit is still taken by the shield")
	s = fresh()
	s.invincible = 0.5
	s.hurt(75.0, true)
	check(s.hp == s.max_hp, "invincibility (an invincible dash) stops it")
	s = fresh()
	s.phase_charges = 1
	s.hurt(75.0, true)
	check(s.hp == s.max_hp and s.phase_charges == 0, "a 무적 charge stops it and is spent")
	# The corner sweep: warning, dash, then a deadly corner.
	s = fresh()
	s.BossFlow.start_corner_sweeps(s, 2)
	check(s.corner_sweeps.size() == 2 and s.corner_sweeps[0].corner == 2 and s.corner_sweeps[1].corner == 3, "two sweeps start at the bottom corners")
	s.player = Vector2(640, 300)
	for i in 80: s.BossFlow.step_corner_sweeps(s, 0.05)
	check(s.hp == s.max_hp and s.corner_sweeps.size() <= 2, "a player far from the sweep lines is left alone")
	s = fresh()
	s.BossFlow.start_corner_sweeps(s, 1)
	var sweep: Dictionary = s.corner_sweeps[0]
	var line_mid: Vector2 = Vector2(sweep.from).lerp(sweep.to, 0.5)
	s.player = line_mid
	for i in 60: s.BossFlow.step_corner_sweeps(s, 0.05)
	check(s.hp <= 0.0 or s.dying or s.over, "standing on the sweep line is lethal")
	print("LETHAL_RUSH checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
