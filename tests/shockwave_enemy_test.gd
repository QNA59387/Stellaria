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
func fresh(seed: int = 25250) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,seed)
	s.spawning = false
	s.shield = 0
	s.shield_lock = 10
	return s
func verify() -> void:
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(300,300),25)
	check(e.screen_time == 0 and e.warning == 0,"shockwave state initializes")
	check(e.attack >= 0.8 and e.attack <= 1.6,"source first attack range remains random")
	check(e.radius >= 24 and e.radius <= 36 and e.hp > 0,"catalog radius and health variation")
	check(Special.CONTACT_DAMAGE[25] == 24 and Special.COLORS[25] == Color("84daff"),"source contact damage and explicit color")
	check(Special.WAVE_RADIUS == 275 and Special.WAVE_SPEED == 160 and Special.WAVE_DAMAGE == 28,"wave constants (reach 275 since the source's 200)")
	var start: Vector2 = e.pos
	Special.step(s,e,2.9,2.9)
	check(e.warning == 0 and e.pos != start,"three-second grace moves without warning")
	e.pos = Vector2(-10,300); Special.step(s,e,1.0,1.0)
	check(e.screen_time == 0 and e.warning == 0,"offscreen time resets grace")
	e.pos = s.player+Vector2(160,0); e.velocity = Vector2.ZERO; e.screen_time = 3; e.attack = 0
	start = e.pos; Special.step(s,e,0.1,0.1)
	check(is_equal_approx(e.warning,0.9) and is_equal_approx(e.attack,4.0),"ready enemy begins one-second warning and four-second cycle")
	check(e.pos != start and e.velocity != Vector2.ZERO,"shockwave enemy continues moving during warning")
	Special.step(s,e,0.9,0.9)
	check(e.warning == 0 and s.waves.size() == 1,"completed warning emits one wave")
	check(is_equal_approx(float(s.waves[0].radius),float(e.radius)) and s.waves[0].pos == e.pos,"wave starts at current body position and radius")
	check(not bool(s.waves[0].hit),"new wave begins unspent")
	s = fresh(); e = s.spawn_enemy(Vector2(400,300),25); e.screen_time = 3; e.attack = 0
	s.stats.slow = 0.5; s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":10.0})
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.warning,0.9),"warning uses global slow and ignores local freeze field")
	check(is_equal_approx(e.attack,4.0),"trigger resets cooldown after locally slowed readiness check")
	var frozen_pos: Vector2 = e.pos
	Special.step(s,e,0.05,0.2)
	check(e.pos.distance_to(frozen_pos) < float(e.speed)*0.2,"local freeze still slows enemy movement")
	s.paused = true; var frozen_warning: float = e.warning; s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == frozen_warning,"pause freezes shockwave warning")
	s.paused = false; s.cards.append(s.pool[0]); s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == frozen_warning,"card modal freezes shockwave warning")
	s = fresh(); s.waves.append({"pos":Vector2(300,300),"radius":50.0,"limit":200.0,"hit":false}); s.player = Vector2(460,300) # clear of the ring with today's larger ship hitbox
	Special.step_waves(s,0.2)
	check(is_equal_approx(float(s.waves[0].radius),82.0) and s.hp == 100,"wave expands at 160 per second before reaching player")
	Special.step_waves(s,0.55)
	check(is_equal_approx(float(s.waves[0].radius),170.0) and s.hp == 72,"crossing ring deals source ranged damage once")
	Special.step_waves(s,0.1)
	check(s.hp == 72 and bool(s.waves[0].hit),"spent wave cannot damage twice")
	s = fresh(); s.stats.slow = 0.5; s.fields.append({"pos":Vector2(300,300),"radius":500.0,"power":0.9,"life":10.0})
	s.waves.append({"pos":Vector2(300,300),"radius":50.0,"limit":200.0,"hit":false}); Special.step_waves(s,0.2)
	check(is_equal_approx(float(s.waves[0].radius),66.0),"wave uses global slow but ignores local freeze field")
	s = fresh(); s.player = Vector2(300,300); s.waves.append({"pos":Vector2(300,300),"radius":50.0,"limit":200.0,"hit":false}); Special.step_waves(s,0.1)
	check(s.hp == 100,"player behind the expanding ring is safe")
	s.waves[0].radius = 196.0; Special.step_waves(s,0.1)
	check(s.waves.is_empty(), "the wave is gone at its full reach (2026-10-29: no standing ring)")
	var faded := {"radius": 200.0 - Special.WAVE_SPEED * 0.25, "limit": 200.0}
	check(is_equal_approx(Special.wave_alpha({"radius": 50.0, "limit": 200.0}), 1.0) and is_equal_approx(Special.wave_alpha(faded), 0.5), "the ring fades over its last 0.5 s of travel")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),25); s.waves.append({"pos":e.pos,"radius":50.0,"limit":200.0,"hit":false}); e.hp = 0
	Special.step_waves(s,0.1)
	check(s.waves.size() == 1 and float(s.waves[0].radius) > 50,"emitted wave persists after owner death")
	s = fresh(); s.invincible = 1; s.player = Vector2(400,300); s.waves.append({"pos":Vector2(300,300),"radius":80.0,"limit":200.0,"hit":false}); Special.step_waves(s,0.1)
	check(s.hp == 100 and bool(s.waves[0].hit),"wave respects invincibility and still spends its crossing")
	s = fresh(); e = s.spawn_enemy(Vector2(300,300),25); e.screen_time = 3; e.attack = 0
	for i in 24: s.waves.append({"pos":Vector2.ZERO,"radius":10.0,"limit":200.0,"hit":false})
	Special.step(s,e,1.0,1.0)
	check(s.waves.size() == 24,"wave pool stays capped at twenty-four")
	s = fresh(); e = s.spawn_enemy(s.player,25); s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.hp == 76,"source contact damage is 24")
	e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.discovered.has(25),"direct kill unlocks shockwave codex entry")
	s = fresh(); s.elapsed = 124.9
	var early: Dictionary = {}
	for i in 2200: early[int(EnemyCombat.roll_kind(s))] = true
	check(not early.has(25),"natural pool excludes shockwave before 125 seconds")
	s.elapsed = 170
	var late: Dictionary = {}
	for i in 4000: late[int(EnemyCombat.roll_kind(s))] = true
	check(late.has(25),"natural pool includes shockwave from 170 seconds")
	print("SHOCKWAVE_ENEMY: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
