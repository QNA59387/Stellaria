extends SceneTree
## A 차원 추격자 keeps its warned line (MASTER_PLAN_V2 P1-04; 2026-12-11 user: it turned mid-dash onto a ship that was not on its
## path): 오리온's rewind shockwave does not push it, a knockback hit does not bend its dash, and a seal does not cut its warning
## short -- the dash waits for the seal to end. Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 600)
	return s
func cutter(s: RefCounted, at: Vector2, aim: Vector2, stage: String) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 26)
	e.entered = true; e.screen_time = 3.0
	s.SpecialEnemies.prepare_rush(s, e)
	e.pos = at; e.aim = aim; e.rush_entry = at
	e.rush_stage = stage
	e.warning = 0.6 if stage == "warning" else 0.0
	e.dash = 1.0 if stage == "dash" else 0.0
	e.velocity = at.direction_to(aim) * s.SpecialEnemies.RUSH_SPEED
	return e
func off_line(e: Dictionary, a: Vector2, b: Vector2) -> float:
	var dir := a.direction_to(b)
	var offset: Vector2 = Vector2(e.pos) - a
	return absf(offset.cross(dir))

func verify() -> void:
	var s := fresh()
	check(s.SpecialEnemies.rush_locked(cutter(s, Vector2(200, 300), Vector2(900, 300), "warning")), "a warned 차원 추격자 is locked to its line")
	check(not s.SpecialEnemies.rush_locked({"kind": 26, "rush_stage": "chase"}) and not s.SpecialEnemies.rush_locked({"kind": 0}), "not while it waits, nor any other meteor")
	# 역행's shockwave.
	s = fresh()
	var warned := cutter(s, Vector2(500, 300), Vector2(900, 300), "warning")
	var before := Vector2(warned.pos)
	s.Ultimates._rewind_wave(s, Vector2(520, 320))
	check(Vector2(warned.pos).distance_to(before) < 0.01, "역행's shockwave does not push it off its line")
	# A knockback hit mid-dash.
	s = fresh()
	var dashing := cutter(s, Vector2(300, 300), Vector2(900, 300), "dash")
	var heading := Vector2(dashing.velocity)
	s.Effects.impact(s, {"pos": Vector2(dashing.pos), "velocity": Vector2.UP * 300.0, "damage": 1.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0,
		"crit": false, "knockback": 3.0}, dashing)
	check(Vector2(dashing.velocity).distance_to(heading) < 0.01, "a knockback hit does not bend its dash")
	# A seal during the warning: the line stays up, the dash waits for the seal.
	s = fresh()
	var sealed := cutter(s, Vector2(200, 300), Vector2(900, 300), "warning")
	sealed.warning = 0.3
	sealed.seal_until = s.elapsed + 1.0
	for f in 40: s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(String(sealed.rush_stage) == "warning" and float(sealed.warning) > 0.0, "a seal does not cut the warning: it still warns at 0.66 s (%s, %.2f)" % [sealed.rush_stage, float(sealed.warning)])
	for f in 40: s.tick(1.0 / 60.0, Vector2.ZERO, s.player, false)
	check(String(sealed.rush_stage) in ["dash", "chase", "exit"], "the dash comes once the seal is over (%s)" % sealed.rush_stage)
	check(off_line(sealed, Vector2(200, 300), Vector2(900, 300)) < 1.0, "along the warned line")
	print("CUTTER_LOCK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
