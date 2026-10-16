extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(seed: int = 19190) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,seed)
	s.spawning = false
	s.shield = 0
	s.shield_lock = 10
	return s
func temporal_bullet(at: Vector2, velocity: Vector2, age: float = 0.0, delay: float = 1.0) -> Dictionary:
	return {"pos":at,"velocity":velocity,"damage":10.0,"radius":7.0,"source":19,"age":age,
		"temporal":true,"retarget_at":delay,"target_locked":false,"turn_left":0.0,"target_pos":Vector2.ZERO}
func verify() -> void:
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(300,300),19)
	check(e.screen_time == 0 and e.warning == 0 and e.aim == e.pos,"temporal state initializes")
	check(e.attack >= 0.8 and e.attack <= 1.6,"source first attack random range")
	check(Special.CONTACT_DAMAGE[19] == 18 and Special.COLORS[19] == Color("b373ff"),"source contact damage and color")
	var start: Vector2 = e.pos
	Special.step(s,e,0.5)
	check(e.warning > 0 and e.warning < 1.0,"user request 2026-10-15: the leap warning starts as soon as it is on screen (1 s)")
	e.pos = Vector2(-10,300); Special.step(s,e,1.0)
	check(e.screen_time == 0,"offscreen time resets grace")
	e.pos = Vector2(400,300); e.velocity = Vector2.ZERO; e.screen_time = 3; e.warning = 0.0; e.warped_once = true; e.attack = 1.0; e.age = PI/2
	Special.step(s,e,0.1)
	check(is_equal_approx(e.warning,0.9) and e.velocity.length() < float(e.speed)*0.7,"a meteor that has leapt before warns again once its wait is down to one second")
	check(e.aim.is_equal_approx((s.player+Vector2(0,-150)).clamp(Vector2(35,100),Vector2(1245,685))),"destination snapshots source offset rule (mirrored into y-down space)")
	var destination: Vector2 = e.aim
	s.hostile.clear()
	Special.step(s,e,0.9)
	check(e.pos.is_equal_approx(destination) and is_equal_approx(e.attack,3),"warning completion teleports and starts cooldown")
	check(s.hostile.size() == 10,"teleport fires requested ten bullets")
	var delays: Array[float] = []
	for bullet: Dictionary in s.hostile: delays.append(float(bullet.retarget_at))
	check(is_equal_approx(delays.min(),1.0) and is_equal_approx(delays.max(),2.0),"bullets keep original direction for one to two seconds")
	check(s.hostile.all(func(b: Dictionary) -> bool: return b.temporal and b.radius == 7 and b.source == 19),"ten bullets use distinct temporal projectile data")
	s = fresh(); s.player = Vector2(640,380)
	var b := temporal_bullet(Vector2(300,300),Vector2(100,0),1.0,1.0)
	s.hostile.append(b); Effects.hostile_step(s,0.1)
	check(b.target_locked and b.target_pos == Vector2(640,380) and b.turn_left < 0.35,"retarget snapshots player once and starts smooth turn")
	var locked_target: Vector2 = b.target_pos
	s.player = Vector2(200,650)
	for i in 4: Effects.hostile_step(s,0.1)
	check(b.target_pos == locked_target and b.turn_left == 0,"turn keeps the first snapshot instead of tracking player")
	var heading: Vector2 = b.velocity.normalized(); s.player = Vector2(1100,100); Effects.hostile_step(s,0.2)
	check(b.velocity.normalized().is_equal_approx(heading),"finished guidance continues straight")
	s = fresh(); s.player = Vector2(640,380); s.hp = 100
	for i in 5: s.hostile.append(temporal_bullet(s.player,Vector2.ZERO))
	Effects.hostile_step(s,0)
	check(s.temporal_summons.size() == 5,"five simultaneous projectile contacts queue five summons despite invincibility")
	check(s.hostile.is_empty(),"contact consumes all five temporal bullets")
	s.tick(0.79,Vector2.ZERO,Vector2.ZERO,false)
	check(s.enemies.is_empty() and s.temporal_summons.size() == 5,"summons remain warnings before 0.8 seconds")
	# Step aside first: a weakened summon appearing on the player would die on contact in the same tick.
	s.player = Vector2(100,100)
	s.tick(0.01,Vector2.ZERO,Vector2.ZERO,false)
	check(s.enemies.size() == 5 and s.enemies.all(func(n: Dictionary) -> bool: return int(n.kind) == 19),"all five warnings independently summon five temporal meteors")
	check(s.temporal_summons.is_empty(),"completed warnings are removed")
	s = fresh()
	for i in 18: s.spawn_enemy(Vector2(200+i,200),0)
	for i in 12: s.queue_temporal_summon(Vector2(400,300))
	check(s.temporal_summons.size() == 12,"every hit reserves a summon: no count limit, apart from the twenty ordinary meteors")
	s = fresh(); s.queue_temporal_summon(Vector2(400,300)); s.paused = true
	s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.temporal_summons[0].life,0.8),"pause freezes summon warning")
	s.paused = false; s.cards.append(s.pool[0]); s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.temporal_summons[0].life,0.8),"card modal freezes summon warning")
	s = fresh(); s.stats.gravity = 1
	var orbit: Vector2 = s.player+Vector2(84,0)
	s.hostile.append(temporal_bullet(orbit,Vector2.ZERO))
	Effects.hostile_step(s,0)
	check(s.hostile.is_empty() and s.temporal_summons.is_empty(),"gravity absorption removes temporal bullet without summoning")
	s = fresh(); e = s.spawn_enemy(s.player,19); s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,82),"source contact damage is 18")
	e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.discovered.has(19),"direct kill unlocks temporal codex entry")
	s = fresh(); s.elapsed = 149.9
	var early: Dictionary = {}
	for i in 1800: early[int(EnemyCombat.roll_kind(s))] = true
	check(not early.has(19),"natural pool excludes temporal meteor before 150 seconds")
	s.elapsed = 210
	var late: Dictionary = {}
	for i in 3500: late[int(EnemyCombat.roll_kind(s))] = true
	check(late.has(19),"natural pool includes temporal meteor from 210 seconds")
	print("TEMPORAL_ENEMY: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
