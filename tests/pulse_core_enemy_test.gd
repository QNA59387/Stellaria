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
func fresh(seed: int = 18180) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,seed)
	s.spawning = false
	s.shield = 0
	s.shield_lock = 10
	return s
func verify() -> void:
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(300,300),18)
	check(e.screen_time == 0 and e.warning == 0,"pulse core state initializes")
	check(e.attack >= 0.8 and e.attack <= 1.6,"source first attack range remains random")
	check(e.radius >= 25.6 and e.radius <= 38.4 and e.hp > 0,"catalog radius and health variation")
	check(Special.CONTACT_DAMAGE[18] == 26 and Special.COLORS[18] == Color("ffbd47"),"source contact damage and fallback color")
	var start: Vector2 = e.pos
	Special.step(s,e,2.9)
	check(e.warning == 0 and e.pos != start,"three-second grace moves without warning")
	e.pos = Vector2(-10,300); Special.step(s,e,1.0)
	check(e.screen_time == 0 and e.warning == 0,"offscreen time resets grace")
	e.pos = s.player+Vector2(150,0); e.velocity = Vector2.ZERO; e.screen_time = 3; e.attack = 0
	start = e.pos; Special.step(s,e,0.1,0.1)
	check(is_equal_approx(e.warning,0.8) and is_equal_approx(e.attack,3.4),"ready core begins 0.9-second warning and 3.4-second cycle")
	check(e.pos != start and e.velocity != Vector2.ZERO,"pulse core continues moving during warning")
	Special.step(s,e,0.8,0.8)
	check(e.warning == 0 and is_equal_approx(e.attack,2.6),"warning completes while cooldown continues")
	check(is_equal_approx(s.hp,68),"pulse deals source ranged damage 32 inside radius")
	check(s.hostile.size() == 24,"pulse emits twenty-four radial bullets")
	check(s.hostile.all(func(b: Dictionary) -> bool: return b.source == 18 and b.radius == 5 and b.damage == 32),"radial bullets use source projectile data")
	check(s.hostile.all(func(b: Dictionary) -> bool: return is_equal_approx(b.velocity.length(),99)),"radial bullets use source scaled speed")
	check(is_equal_approx(s.hostile[0].velocity.angle_to(s.hostile[1].velocity),TAU/24.0),"radial bullets are evenly spaced")
	s = fresh(); e = s.spawn_enemy(s.player+Vector2(190,0),18); e.screen_time = 3; e.attack = 0; e.speed = 0
	Special.step(s,e,0.9,0.9)
	check(s.hp == 100 and s.hostile.size() == 24,"exact radius boundary excludes range damage but still fires")
	s = fresh(); s.invincible = 1; e = s.spawn_enemy(s.player,18); e.screen_time = 3; e.attack = 0
	Special.step(s,e,0.9,0.9)
	check(s.hp == 100,"pulse respects existing player invincibility")
	s = fresh(); e = s.spawn_enemy(Vector2(400,300),18)
	for i in 230: s.hostile.append({"pos":Vector2.ZERO,"velocity":Vector2.ZERO,"damage":1.0,"radius":5.0,"source":6,"age":0.0})
	Special.fire_pulse_volley(s,e)
	check(s.hostile.size() == 240,"pulse volley respects hostile projectile cap")
	s = fresh(); s.stats.gravity = 1
	s.hostile.append({"pos":s.player+Vector2(84,0),"velocity":Vector2.ZERO,"damage":32.0,"radius":5.0,"source":18,"age":0.0})
	Effects.hostile_step(s,0)
	check(s.hostile.is_empty(),"gravity absorbs pulse projectile through common path")
	s = fresh(); e = s.spawn_enemy(Vector2(400,300),18); e.screen_time = 3; e.attack = 0
	s.stats.slow = 0.5; s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":10.0})
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.warning,0.7),"warning clock uses raw time while movement and cooldown are slowed")
	check(is_equal_approx(e.attack,3.4),"trigger resets cooldown after slow-scaled attack reaches ready")
	s.paused = true; var frozen_warning: float = e.warning; s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == frozen_warning,"pause freezes pulse warning")
	s.paused = false; s.cards.append(s.pool[0]); s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == frozen_warning,"card modal freezes pulse warning")
	s = fresh(); e = s.spawn_enemy(s.player,18); s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.hp == 74,"source contact damage is 26")
	e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.discovered.has(18),"direct kill unlocks pulse core codex entry")
	s = fresh(); s.elapsed = 199.9
	var early: Dictionary = {}
	for i in 1800: early[int(EnemyCombat.roll_kind(s))] = true
	check(not early.has(18),"natural pool excludes pulse core before 200 seconds")
	s.elapsed = 200
	var late: Dictionary = {}
	for i in 3500: late[int(EnemyCombat.roll_kind(s))] = true
	check(late.has(18),"natural pool includes pulse core from 200 seconds")
	print("PULSE_CORE_ENEMY: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
