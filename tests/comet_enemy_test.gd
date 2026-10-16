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
	s.setup(root.get_node("App").source_catalog,20045)
	s.spawning = false
	return s
func verify() -> void:
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(200,220),20)
	check(not e.trail_started and e.trail_pos == e.pos,"source trail fields initialize")
	# User request 2026-10-15: smaller comet (catalog radius 23 -> 15, size variation 0.8-1.2).
	check(e.radius >= 12.0 and e.radius <= 18.0 and e.hp > 0,"catalog stats and size variation")
	e.speed = 0
	Special.step(s,e,0.1)
	check(e.trail_started and s.trails.size() == 1,"first movement step emits initial trail")
	# User request 2026-10-15: the trail lasts 8 s instead of the source's 4.095 s.
	check(s.trails[0].life == Special.COMET_TRAIL_LIFE and Special.COMET_TRAIL_LIFE == 8.0 and s.trails[0].owner == e.id,"trail lifetime and owner")
	var spacing: float = maxf(16,e.radius*1.35)
	e.pos += Vector2(spacing*3.4,0)
	Special.emit_comet_trail(s,e)
	check(s.trails.size() == 4,"distance emits evenly spaced trail circles")
	check(is_equal_approx(s.trails[1].pos.distance_to(s.trails[2].pos),spacing),"source distance spacing")
	for i in 1000:
		e.pos += Vector2(spacing,0)
		Special.emit_comet_trail(s,e)
	check(s.trails.size() == Special.TRAIL_CAP and Special.TRAIL_CAP == 900,"trail entity cap")
	s = fresh(); e = s.spawn_enemy(Vector2(200,220),20); e.speed = 100
	var before: Vector2 = e.pos
	Special.step(s,e,0.1)
	check(e.pos.distance_to(before) > 0 and e.velocity.length() < 70,"comet uses 70-percent target speed and heavy response")
	s = fresh(); s.trails.append({"pos":s.player,"radius":20.0,"life":4.095,"owner":9})
	s.shield = 0; s.shield_lock = 10
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,70) and s.player_burn_ticks == 5,"trail deals ranged 30 and starts five burn ticks")
	var active_ticks: int = s.player_burn_ticks
	s.invincible = 0
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.player_burn_ticks == active_ticks,"trail contact does not refresh active burn")
	var burn_start_hp: float = s.hp
	s.player = Vector2(1000,600)
	s.stats["regen"] = -0.5 # cancels the base 0.5 hp per second regeneration
	for i in 5: s.tick(1,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,burn_start_hp-5) and s.player_burn_ticks == 0,"burn deals one damage once per second five times")
	check(s.trails.is_empty(),"runtime-code 4.095-second trail expires")
	s = fresh(); s.stats.slow = 0.5
	s.trails.append({"pos":Vector2.ZERO,"radius":20.0,"life":4.095,"owner":1})
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.trails[0].life,3.995),"global slow scales trail lifetime once")
	s.fields.append({"pos":Vector2.ZERO,"radius":100.0,"power":0.5,"life":10.0})
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.trails[0].life,3.895),"local fields do not scale world trail lifetime")
	s.paused = true; var frozen_life: float = s.trails[0].life
	s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(s.trails[0].life == frozen_life,"pause freezes trails")
	s.paused = false; s.cards.append(s.pool[0]); s.tick(10,Vector2.ZERO,Vector2.ZERO,false)
	check(s.trails[0].life == frozen_life,"card modal freezes trails")
	s = fresh(); e = s.spawn_enemy(s.player,20); e.speed = 0; s.shield = 0; s.shield_lock = 10
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,78),"comet body contact uses source 22 damage")
	e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.discovered.has(20) and not s.trails.is_empty(),"direct kill unlocks codex and existing fire persists")
	s = fresh(); s.elapsed = 44.9
	var early: Dictionary = {}
	for i in 1000: early[int(EnemyCombat.roll_kind(s))] = true
	check(not early.has(20),"natural pool excludes comet before 45 seconds")
	s.elapsed = 45
	var late: Dictionary = {}
	for i in 2000: late[int(EnemyCombat.roll_kind(s))] = true
	check(late.has(20),"natural pool includes comet from 45 seconds")
	check(Special.COLORS[20] == Color("ffb750"),"source representative color")
	print("COMET_ENEMY: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
