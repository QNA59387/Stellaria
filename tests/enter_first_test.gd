extends SceneTree
## 2026-12-11 user reports: (1) snipers and other meteors stopped outside the map to aim at the ship and could not be shot -- every
## meteor now comes into the map before it acts; (2) a 차원 추격자 turned in the middle of its dash onto a ship that was not on its
## warned line -- two cutters bumping changed its velocity; a warning or dashing cutter is never pushed. Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 5)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 500)
	return s
func step(s: RefCounted, seconds: float) -> void:
	for f in int(seconds * 60.0):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
func verify() -> void:
	# A sniper spawned outside the right edge comes in before it does anything.
	var s := fresh()
	var sniper: Dictionary = s.spawn_enemy(Vector2(1340, 300), 22)
	check(not bool(sniper.get("entered", false)), "fixture: spawned outside")
	var warned_outside := false
	for f in 240:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if not bool(sniper.get("entered", false)) and float(sniper.get("warning", 0.0)) > 0.0: warned_outside = true
		if bool(sniper.get("entered", false)): break
	check(bool(sniper.get("entered", false)), "it came into the map")
	check(not warned_outside, "it never aimed from outside")
	# Spawned inside: already in.
	check(bool(s.spawn_enemy(Vector2(640, 300), 22).get("entered", false)), "a meteor made inside the map counts as in")
	# Two cutters: a warning one is not pushed off its line by the other.
	s = fresh()
	s.final_boss_defeated_at = 0.0; s.surge_time = 0.0
	var a: Dictionary = s.spawn_enemy(Vector2(-300, 300), 26)
	var b: Dictionary = s.spawn_enemy(Vector2(-300, 300), 26)
	a.pos = Vector2(200, 300); a.rush_stage = "warning"; a.warning = 1.0; a.aim = Vector2(900, 300); a.velocity = Vector2(4200, 0)
	b.pos = Vector2(210, 305); b.rush_stage = "chase"; b.rush_timer = 5.0; b.velocity = Vector2.ZERO
	s._bump_enemies()
	check(is_equal_approx(Vector2(a.velocity).normalized().dot(Vector2.RIGHT), 1.0), "a warning cutter keeps its line when another cutter touches it")
	s.SpecialEnemies.step_rush(s, a, 1.1)
	check(String(a.rush_stage) == "dash" and Vector2(a.velocity).normalized().dot(Vector2(a.pos).direction_to(Vector2(900, 300))) > 0.999, "the dash goes down the warned line")
	print("ENTER_FIRST checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
