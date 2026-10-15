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
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,11180)
	s.spawning = false
	return s
func verify() -> void:
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(300,300),11)
	check(e.speed == 45 and e.speed_factor == 1,"source fixed spawn speed ignores variation")
	check(e.echo_boost == 0 and not e.echo_boost_active,"boost starts inactive")
	check(e.radius >= 15.2 and e.radius <= 22.8 and e.hp > 0,"catalog size and health variation")
	Special.step(s,e,1.0)
	check(is_equal_approx(e.velocity.length(),30) and not e.echo_boost_active,"first movement aims at player and stays speed 30")
	var heading: Vector2 = e.velocity.normalized()
	s.player = Vector2(50,650)
	Special.step(s,e,0.1)
	check(e.velocity.normalized().is_equal_approx(heading),"movement keeps heading instead of retargeting")
	e.pos = Vector2(e.radius+0.1,200); e.velocity = Vector2(-30,0)
	Special.step(s,e,1.0/60)
	check(is_equal_approx(e.pos.x,e.radius) and e.velocity.x > 0,"left wall clamps and reflects")
	check(is_equal_approx(e.velocity.length(),30) and e.echo_boost_active and e.echo_boost == 0,"bounce resets speed and activates boost")
	Special.step(s,e,0.9)
	check(is_equal_approx(e.echo_boost,0.5) and is_equal_approx(e.velocity.length(),30*sqrt(5)),"halfway exponential acceleration")
	Special.step(s,e,0.9)
	check(is_equal_approx(e.echo_boost,1) and is_equal_approx(e.velocity.length(),150),"boost caps at speed 150")
	e.pos = Vector2(1280-e.radius-0.1,300); e.velocity = Vector2(150,0)
	Special.step(s,e,0.01)
	check(e.velocity.x < 0 and is_equal_approx(e.velocity.length(),30) and e.echo_boost == 0,"next bounce restarts acceleration")
	e.pos = Vector2(e.radius+0.1,e.radius+0.1); e.velocity = Vector2(-30,-30).normalized()*30
	Special.step(s,e,0.01)
	check(e.velocity.x > 0 and e.velocity.y > 0,"corner reflects both axes")
	check(is_equal_approx(e.pos.x,e.radius) and is_equal_approx(e.pos.y,e.radius),"corner clamps inside full 1280 by 720 bounds")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),11); e.velocity = Vector2(30,0); e.echo_boost_active = true
	s.stats.slow = 0.5
	s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":10.0})
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.echo_boost,0.05/1.8),"global and local slow scale boost clock once")
	var moved: float = e.pos.x-300
	check(moved > 1.5 and moved < 2.0,"slow-scaled acceleration moves once")
	s.paused = true; var frozen_pos: Vector2 = e.pos
	s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(e.pos == frozen_pos,"pause freezes echo movement")
	s.paused = false; s.cards.append(s.pool[0]); s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(e.pos == frozen_pos,"card modal freezes echo movement")
	s = fresh(); e = s.spawn_enemy(s.player,11); e.velocity = Vector2(30,0); s.shield = 0; s.shield_lock = 10
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,84),"source contact damage is 16")
	e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.discovered.has(11) and s.kills == 1,"direct kill unlocks codex")
	s = fresh(); s.elapsed = 179.9
	var early: Dictionary = {}
	for i in 1000: early[int(EnemyCombat.roll_kind(s))] = true
	check(not early.has(11),"natural pool excludes echo before 180 seconds")
	s.elapsed = 180
	var late: Dictionary = {}
	for i in 2500: late[int(EnemyCombat.roll_kind(s))] = true
	check(not late.has(11),"the accelerating meteor (echo, kind 11) no longer spawns (user request 2026-10-15)")
	check(Special.COLORS[11] == Color("ffbd47"),"source representative color")
	print("ECHO_ENEMY: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
