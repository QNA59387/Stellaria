extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,303)
	s.spawning = false
	return s
func verify() -> void:
	for kind: int in [4,5]:
		var s = fresh()
		var e: Dictionary = s.spawn_enemy(Vector2(200,200),kind)
		e.speed = 0
		check(e.attack == 0.8 and e.speed_factor >= 0.448 and e.speed_factor <= 0.672,"spawn fields and speed variation")
		Special.step(s,e,0.14)
		check(e.warning == 0,"entry grace blocks early warning")
		Special.step(s,e,0.26)
		var lead := 0.85 if kind == 4 else 0.45
		check(is_equal_approx(e.warning,lead),"source warning time")
		var locked: Vector2 = e.aim
		s.player = Vector2(1000,600)
		Special.step(s,e,lead+0.001)
		check(e.aim == locked and e.velocity.normalized().is_equal_approx(e.pos.direction_to(locked)),"warning aim stays locked after player moves")
		check(is_equal_approx(e.dash,0.45 if kind == 4 else 0.147),"source dash duration")
		var start: Vector2 = e.pos
		var dash_velocity: Vector2 = e.velocity
		Special.step(s,e,2.0)
		check(is_equal_approx(e.pos.distance_to(start),Special.dash_length(e)),"large timestep clamps dash distance")
		check(e.velocity.is_equal_approx(dash_velocity*0.12) and e.dash == 0,"dash end damps velocity")
		check(is_equal_approx(e.attack,2.6 if kind == 4 else 0.45),"source recovery interval")
		Special.step(s,e,0.01)
		check(e.warning > 0 if kind == 5 else e.warning == 0,"chain immediately starts next warning; normal waits")
		e.hp = 0
		s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
		check(s.discovered.has(kind) and s.kills == 1,"direct defeat unlocks special codex")
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(-20,200),4)
	e.speed = 0
	s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == 0 and e.screen_time == 0,"offscreen enemy cannot start warning")
	e.pos = Vector2(200,200)
	s.stats.slow = 0.5
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.screen_time,0.1) and e.warning == 0,"local clock receives global slow once")
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	var warning: float = e.warning
	s.paused = true
	s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == warning,"pause freezes special pattern")
	s.paused = false
	s.cards.append(s.pool[0])
	s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == warning,"card UI freezes special pattern")
	s.cards.clear()
	s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":10.0})
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(warning-e.warning,0.05),"field and global slow compose")
	s = fresh()
	e = s.spawn_enemy(s.player-Vector2(100,0),4)
	e.dash = 0.45
	e.velocity = Vector2(900,0)
	s.shield = 0
	s.shield_lock = 10
	s.tick(0.25,Vector2.ZERO,Vector2.ZERO,false)
	check(s.hp < 67 and s.hp > 65,"swept dash contact cannot tunnel through player")
	s = fresh()
	var kinds: Dictionary = {}
	for i in 2000:
		kinds[int(s.spawn_enemy().kind)] = true
		s.enemies.clear()
	check(kinds.has(4) and kinds.has(5),"both dash kinds spawn naturally")
	check(not Special.step(s,{"kind":0},0.1),"unknown handler leaves normal movement alone")
	s = fresh()
	s.waves.append({"pos":Vector2(500,400),"radius":100.0,"limit":100.0,"hit":true,"damage":10.0})
	Special.step_waves(s,0.01)
	check(s.waves.size() == 1 and float(s.waves[0].hold) > 0.98,"shockwave holds for one second at maximum range")
	Special.step_waves(s,1.01)
	check(s.waves.size() == 1 and float(s.waves[0].fade) > 0.5,"shockwave enters a visual-only fade after its hold")
	var hp_before: float = float(s.hp)
	s.waves[0].hit = false; s.player = Vector2(600,400)
	Special.step_waves(s,0.2)
	check(is_equal_approx(s.hp,hp_before),"fading shockwave has no hit detection")
	Special.step_waves(s,0.4)
	check(s.waves.is_empty(),"shockwave disappears after its fade")
	print("SPECIAL_ENEMIES: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
