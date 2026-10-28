extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Combat = preload("res://scripts/combat/enemy_combat.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var catalog: Dictionary
var failures := 0
var checks := 0

func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(catalog,6106)
	s.spawning = false
	return s
func shooter(s: RefCounted, kind: int = 6, at: Vector2 = Vector2(200,200)) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at,kind)
	e.speed = 0
	return e
func step(s: RefCounted, count: int) -> void:
	for i in count: s.tick(1.0/60,Vector2.ZERO,Vector2.ZERO,false)
func verify() -> void:
	catalog = root.get_node("App").source_catalog
	for kind: int in Combat.KINDS:
		var s = fresh()
		var e := shooter(s,kind)
		check(e.attack >= 0.8 and e.attack <= 1.6,"initial attack range %d" % kind)
		step(s,179)
		check(s.hostile.is_empty(),"three-second entry grace %d" % kind)
		step(s,2)
		var count := 7 if kind == 8 else 1 # seven scatter shots since 2026-10-29
		check(s.hostile.size() == count,"first volley size %d" % kind)
		var speed: float = 99.0*(1+s.elapsed/600)
		for b: Dictionary in s.hostile:
			check(is_equal_approx(b.velocity.length(),speed) and b.source == kind and b.radius == 5,"source speed/radius/kind %d" % kind)
			check(is_equal_approx(b.damage,float(Combat.DAMAGE[kind])*State.difficulty(s.elapsed,0.12)),"source damage %d" % kind)
		if kind == 8:
			var angle: float = e.pos.angle_to_point(s.player)
			for i in 7: check(is_equal_approx(s.hostile[i].velocity.angle(),angle+(i-3)*0.14),"shotgun angle %d" % i)
		s.hostile.clear()
		step(s,int(float(Combat.PERIOD[kind])*60)-1)
		check(s.hostile.is_empty(),"no early repeat %d" % kind)
		step(s,2)
		check(s.hostile.size() == count,"repeat cadence %d" % kind)
		check(is_equal_approx(State.CONTACT_DAMAGE[kind],{6:14.0,7:15.0,8:18.0}[kind]),"contact damage %d" % kind)
	var s = fresh()
	var e := shooter(s)
	e.pos = Vector2(-10,200)
	step(s,300)
	check(s.hostile.is_empty() and e.screen_time == 0,"offscreen cannot shoot")
	e.pos = Vector2(200,200)
	step(s,120)
	e.pos.x = 0
	step(s,1)
	check(e.screen_time == 0,"leaving visible area resets grace")
	e.pos.x = 200
	step(s,120)
	check(s.hostile.is_empty(),"reentry requires fresh grace")
	s.paused = true
	var before: float = e.screen_time
	step(s,60)
	check(e.screen_time == before,"pause freezes shooter")
	s.paused = false
	s.cards.append(s.pool[0])
	step(s,60)
	check(e.screen_time == before,"card selection freezes shooter")
	s = fresh()
	e = shooter(s)
	s.stats.slow = 0.35
	s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":20.0})
	step(s,180)
	check(is_equal_approx(e.screen_time,0.975) and s.hostile.is_empty(),"field/global slow delays actual enemy readiness")
	Combat.shot(s,e,0)
	var start: Vector2 = s.hostile[0].pos
	var speed: float = s.hostile[0].velocity.length()
	Effects.hostile_step(s,0.1)
	check(is_equal_approx(s.hostile[0].pos.x-start.x,speed*0.1*0.325),"slow applies to actual emitted bullet")
	s = fresh()
	e = shooter(s,6,s.player-Vector2(30,0))
	s.shield = 5
	Combat.shot(s,e,0)
	Effects.hostile_step(s,0.2)
	check(s.hostile.is_empty() and s.shield == 0 and s.hp == 100,"actual bullet hits shield")
	s.invincible = 0
	Combat.shot(s,e,0)
	Effects.hostile_step(s,0.2)
	check(is_equal_approx(s.hp, 100.0 - 8.0 * Effects.HOSTILE_SCALE),"actual bullet damages unshielded player (x1.4 since 2026-10-22)")
	s = fresh()
	s.stats.gravity = 1
	e = shooter(s,6,s.player+Vector2(84,0))
	Combat.shot(s,e,0)
	Effects.hostile_step(s,0)
	check(s.hostile.is_empty(),"gravity absorbs actual emitted bullet")
	e.pos = s.player+Vector2(120,0)
	Combat.shot(s,e,PI/2)
	Effects.hostile_step(s,0.01)
	check(s.hostile[0].velocity.x < 0,"gravity pulls actual emitted bullet")
	s = fresh()
	s.stats.nova = 1
	s.special_timer = 7.99
	e = shooter(s,6,s.player+Vector2(200,0))
	Combat.shot(s,e,0)
	e.pos = s.player+Vector2(300,0)
	Combat.shot(s,e,0)
	Effects.skills(s,0.02,{},Vector2.ZERO)
	check(s.hostile.size() == 1,"nova removes only in-range emitted bullets")
	s.stats.singularity = 1
	s.special_timer = 11.99
	Effects.skills(s,0.02,{},Vector2.ZERO)
	check(s.hostile.is_empty(),"singularity removes remaining emitted bullet")
	s = fresh()
	e = shooter(s)
	for i in 245: Combat.shot(s,e,0)
	check(s.hostile.size() == 240,"emission enforces 240 cap")
	for b: Dictionary in s.hostile:
		b.velocity = Vector2.ZERO
		b.age = 15.99
	Effects.hostile_step(s,0.02)
	check(s.hostile.is_empty(),"trapped emitted bullets expire at sixteen seconds")
	s.elapsed = 900
	Combat.shot(s,e,0)
	check(is_equal_approx(s.hostile[0].velocity.length(),198),"bullet speed growth capped at double")
	for time: float in [0.0,60.0,120.0,180.0]:
		s = fresh()
		s.elapsed = time
		var counts := {6:0,7:0,8:0,9:0,22:0}
		for i in 20000:
			var kind := Combat.roll_kind(s)
			if counts.has(kind): counts[kind] += 1
		var ratio: float = (counts[6]+counts[7]+counts[8]+counts[9]+counts[22])/20000.0
		var expected := 0.16 if time < 60 else (0.30 if time < 180 else 0.38)
		check(absf(ratio-expected)<0.015,"shooter group spawn probability %s" % time)
		check(absf(float(counts[6])/maxi(1,counts[7])-2.4/1.4)<0.25,"single/burst weight ratio 2.4 : 1.4")
		check(counts[8] == 0 if time < 35 else counts[8] > 0,"shotgun unlock time")
		check(counts[22] == 0 if time < 80 else counts[22] > 0,"sniper unlock time")
		check(counts[9] == 0 if time < 110 else counts[9] > 0,"laser unlock time")
	s = fresh()
	shooter(s,6)
	e = shooter(s,7)
	var capped := true
	for i in 1000:
		if Combat.roll_kind(s) in Combat.KINDS: capped = false
	check(capped,"opening two-shooter cap")
	e.hp = 0
	var unlocked := false
	for i in 1000:
		if Combat.roll_kind(s) in Combat.KINDS: unlocked = true
	check(unlocked,"dead shooters do not consume spawn cap")
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.discovered.has(7),"a shooter seen or defeated is in the codex (seen unlocks since 2026-10-22)")
	print("ENEMY_COMBAT: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
