extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(seed: int = 91022) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,seed)
	s.spawning = false
	s.shield = 0
	s.shield_lock = 10
	return s
func kinds_seen(s: RefCounted, count: int) -> Dictionary:
	var result: Dictionary = {}
	for i in count: result[int(EnemyCombat.roll_kind(s))] = true
	return result
func verify() -> void:
	# Laser ID9.
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(300,300),9)
	check(e.screen_time == 0 and e.warning == 0 and e.laser == 0,"laser state initializes")
	check(e.radius >= 23.2 and e.radius <= 34.8 and e.hp > 0,"laser catalog radius and health variation")
	check(Special.CONTACT_DAMAGE[9] == 20 and Special.COLORS[9] == Color("ff64c0"),"laser source contact and color")
	var start: Vector2 = e.pos
	Special.step(s,e,2.9,2.9)
	check(e.warning == 0 and e.pos != start,"laser three-second grace moves without warning")
	e.pos = Vector2(-10,300); Special.step(s,e,1,1)
	check(e.screen_time == 0 and e.warning == 0,"laser offscreen resets grace")
	e.pos = Vector2(300,300); e.velocity = Vector2.ZERO; e.speed = 0; e.screen_time = 3; e.attack = 0; s.player = Vector2(500,300)
	Special.step(s,e,0.1,0.1)
	check(is_equal_approx(e.warning,0.75) and e.aim == Vector2(500,300),"laser locks aim and begins 0.85-second warning")
	s.player = Vector2(500,360); Special.step(s,e,0.74,0.74)
	check(absf(float(e.warning)-0.01) < 0.00001 and e.laser == 0 and s.hp == 100,"moving off locked line avoids warning")
	Special.step(s,e,0.011,0.011)
	check(e.warning == 0 and e.laser > 0 and is_equal_approx(e.attack,3),"laser starts 0.9-second beam and resets cycle")
	check(s.hp == 100,"laser remains fixed on the old aim")
	s.player = Vector2(500,300); s.invincible = 0; Special.step(s,e,0.01,0.01)
	check(s.hp == 68,"laser half-line deals source ranged damage")
	s.player = Vector2(100,300); s.invincible = 0; Special.step(s,e,0.01,0.01)
	check(s.hp == 68,"laser does not damage behind its emitter")
	s.player = Vector2(500,300.0 + s.hit_radius() + 7.0); s.invincible = 0; Special.step(s,e,0.01,0.01)
	check(s.hp == 68,"laser strict width boundary excludes exact edge")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),9); e.screen_time = 3; e.attack = 0; e.speed = 0
	s.stats.slow = 0.5; s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":10.0}); s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.warning,0.75),"laser warning uses global slow and ignores local field")
	s.paused = true; var frozen_warning: float = e.warning; s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == frozen_warning,"pause freezes laser")

	# Sniper ID22.
	s = fresh(); e = s.spawn_enemy(Vector2(100,300),22)
	check(e.screen_time == 0 and e.warning == 0,"sniper state initializes")
	check(e.radius >= 18.4 and e.radius <= 27.6 and e.hp > 0,"sniper catalog radius and health variation")
	check(Special.CONTACT_DAMAGE[22] == 16 and Special.COLORS[22] == Color("ff5866"),"sniper source contact and color")
	s.player = Vector2(640,300); start = e.pos; Special.step(s,e,0.1,0.1)
	check(e.pos.x > start.x,"sniper approaches beyond 380 range")
	e.pos = Vector2(500,300); e.velocity = Vector2.ZERO; start = e.pos; Special.step(s,e,0.1,0.1)
	check(e.pos.x < start.x,"sniper retreats inside 260 range")
	e.pos = Vector2(330,300); e.velocity = Vector2.ZERO; start = e.pos; Special.step(s,e,0.1,0.1)
	check(e.pos == start,"sniper holds between 260 and 380 range")
	e.pos = Vector2(300,300); e.velocity = Vector2.ZERO; e.speed = 0; e.screen_time = 3; e.attack = 0; s.player = Vector2(600,300)
	Special.step(s,e,0.1,0.1)
	check(is_equal_approx(e.warning,0.705) and is_equal_approx(e.attack,2.52) and e.aim == Vector2(600,300),"sniper locks aim, warning, and period")
	s.player = Vector2(600,500); Special.step(s,e,0.706,0.706)
	check(e.warning == 0 and s.hostile.size() == 1,"sniper fires once after warning")
	var shot: Dictionary = s.hostile[0] if not s.hostile.is_empty() else {}
	check(not shot.is_empty() and shot.source == 22 and shot.radius == 3 and shot.damage == 26,"sniper projectile uses source damage and radius")
	check(not shot.is_empty() and is_equal_approx(shot.velocity.length(),2184) and absf(shot.velocity.y) < 0.001,"sniper uses locked direction and source speed")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),22)
	for i in 240: s.hostile.append({"pos":Vector2.ZERO,"velocity":Vector2.ZERO,"damage":1.0,"radius":5.0,"source":6,"age":0.0})
	Special.fire_sniper(s,e)
	check(s.hostile.size() == 240,"sniper respects hostile projectile cap")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),22); e.screen_time = 3; e.attack = 0; e.speed = 0
	s.stats.slow = 0.5; s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":10.0}); s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.warning,0.705),"sniper warning uses global slow and ignores local field")

	# Amplifier ID10.
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),10)
	check(is_equal_approx(e.buff_timer, Special.BUFF_PERIOD) and e.hp > 0 and e.radius >= 27.2 and e.radius <= 40.8,"amplifier state and catalog values initialize")
	check(Special.CONTACT_DAMAGE[10] == 16 and Special.COLORS[10] == Color("b373ff"),"amplifier source contact and color")
	start = e.pos; Special.step(s,e,0.2,0.2)
	check(e.pos != start,"amplifier moves at seventy-percent chase factor")
	var target: Dictionary = s.spawn_enemy(Vector2(e.pos) + Vector2(Special.BUFF_RADIUS - 1.0, 0.0),0) # just inside the reach of where the amplifier is now (it moved)
	target.max_hp = 100; target.hp = 50; target.speed = 100
	Special.step_support(s,Special.BUFF_PERIOD - 0.1)
	check(int(target.get("buff_stacks",0)) == 0,"amplifier waits its full period")
	Special.step_support(s,0.11) # a hair past the period (3.0 - 2.9 leaves a float crumb)
	check(int(target.get("buff_stacks",0)) == 1 and is_equal_approx(target.max_hp, 100.0 * (1.0 + Special.BUFF_HP)) and is_equal_approx(target.hp, 50.0 + 100.0 * Special.BUFF_HP),"amplifier adds BUFF_HP of max to max and current health")
	check(is_equal_approx(target.speed,100.0 * (1.0 + Special.BUFF_SPEED)) and is_equal_approx(target.speed_factor,1.0 + Special.BUFF_SPEED),"amplifier adds BUFF_SPEED movement speed")
	check(int(e.get("buff_stacks",0)) == 0 and absf(float(e.buff_timer) - Special.BUFF_PERIOD) < 0.02,"amplifier excludes itself and resets period")
	var hp_after: float = target.hp; Special.step_support(s,5)
	check(target.hp == hp_after and target.buff_stacks == 1,"amplifier buff is permanent and cannot stack")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),10); target = s.spawn_enemy(Vector2(300 + Special.BUFF_RADIUS,300),0); e.buff_timer = 0.1
	Special.step_support(s,0.1)
	check(target.buff_stacks == 1,"amplifier includes exact radius boundary")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),10); target = s.spawn_enemy(Vector2(300 + Special.BUFF_RADIUS + 0.1,300),0); e.buff_timer = 0.1
	Special.step_support(s,0.1)
	check(int(target.get("buff_stacks",0)) == 0,"amplifier excludes targets outside radius")
	s = fresh(); var amp_a = s.spawn_enemy(Vector2(300,300),10); var amp_b = s.spawn_enemy(Vector2(320,300),10); target = s.spawn_enemy(Vector2(400,300),0)
	var multi_max: float = target.max_hp
	amp_a.buff_timer = 0.1; amp_b.buff_timer = 0.1; Special.step_support(s,0.1)
	check(int(target.get("buff_stacks",0)) == 1 and is_equal_approx(target.max_hp,multi_max*(1.0 + Special.BUFF_HP)),"multiple amplifiers still apply one stack")
	check(int(amp_a.get("buff_stacks",0)) == 0 and int(amp_b.get("buff_stacks",0)) == 0,"amplifiers exclude each other")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),10); target = s.spawn_enemy(Vector2(400,300),0); e.buff_timer = 0.1
	s.stats.slow = 0.7; s.fields.append({"pos":e.pos,"radius":500.0,"power":0.9,"life":10.0}); Special.step_support(s,0.1)
	check(target.buff_stacks == 1,"support clock ignores global and local slow")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),10); target = s.spawn_enemy(Vector2(400,300),0); e.buff_timer = 0.1
	s.cards.append(s.pool[0]); s.tick(1,Vector2.ZERO,Vector2.ZERO,false)
	check(e.buff_timer == 0.1 and int(target.get("buff_stacks",0)) == 0,"card modal freezes support clock")

	# Shared integration.
	for kind in [9,10,22]:
		s = fresh(); e = s.spawn_enemy(s.player,kind); s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
		check(s.hp == 100-Special.CONTACT_DAMAGE[kind],"source contact damage %d" % kind)
		e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
		check(s.discovered.has(kind),"direct kill unlocks codex %d" % kind)
	s = fresh(); s.elapsed = 64.9
	check(not kinds_seen(s,3000).has(10),"natural pool excludes amplifier before 65 seconds")
	s.elapsed = 65; check(kinds_seen(s,9000).has(10),"natural pool includes rare amplifier from 65 seconds")
	s.elapsed = 79.9; check(not kinds_seen(s,3000).has(22),"shooter pool excludes sniper before 80 seconds")
	s.elapsed = 80; check(kinds_seen(s,4000).has(22),"shooter pool includes sniper from 80 seconds")
	s.elapsed = 109.9; check(not kinds_seen(s,3000).has(9),"shooter pool excludes laser before 110 seconds")
	s.elapsed = 180; check(kinds_seen(s,4000).has(9),"shooter pool includes laser from 180 seconds")
	for path in ["laser","sniper","shield-cast"]:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % path),"original audio asset " + path)
	print("RANGED_SUPPORT_BATCH: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
