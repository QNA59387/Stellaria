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
func fresh(seed: int = 16160) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,seed)
	s.spawning = false
	s.shield = 0
	s.shield_lock = 10
	return s
func zone(at: Vector2, damage: float = 28.0, bursts: int = 2, burst_at: float = 0.0) -> Dictionary:
	return {"pos":at,"age":0.0,"burst":bursts,"burst_at":burst_at,"hits":0,"damage":damage,"instant":true}
func verify() -> void:
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(300,300),16)
	check(e.screen_time == 0 and e.warning == 0,"mine layer state initializes")
	check(e.attack >= 0.8 and e.attack <= 1.6,"source first attack range remains random")
	check(e.radius >= 17.6 and e.radius <= 26.4 and e.hp > 0,"catalog radius and health variation")
	check(Special.CONTACT_DAMAGE[16] == 22 and Special.COLORS[16] == Color("479fff"),"source contact damage and fallback color")
	var start: Vector2 = e.pos
	Special.step(s,e,2.9)
	check(e.warning == 0 and e.pos != start,"three-second grace moves without arming")
	e.pos = Vector2(-10,300); Special.step(s,e,1.0)
	check(e.screen_time == 0 and e.warning == 0,"offscreen time resets grace")
	e.pos = Vector2(400,300); e.velocity = Vector2.ZERO; e.screen_time = 3; e.attack = 0
	start = e.pos; Special.step(s,e,0.10)
	check(e.warning == 0.0,"void mine no longer starts the retired ground-zone attack")
	check(e.pos != start and e.velocity != Vector2.ZERO,"mine continues approaching the player")
	Special.step(s,e,0.25)
	check(s.mine_zones.is_empty(),"movement leaves no explosion zones")
	s.player = e.pos
	Special.step_mine_layer(s,e,0.0)
	check(e.mine_armed and is_equal_approx(e.warning,1.0),"approach arms the one-second white warning")
	Special.step_mine_layer(s,e,1.0)
	check(e.mine_detonated and e.hp == 0.0 and s.mine_zones.is_empty(),"mine body detonates once without a ground zone")
	s = fresh(); s.invincible = 10; s.mine_zones.append(zone(s.player))
	Special.step_mines(s,0)
	check(s.hp == 72,"instant mine resets existing invincibility before damage")
	s = fresh(); s.shield = 20; s.shield_lock = 0; s.mine_zones.append(zone(s.player))
	Special.step_mines(s,0.16)
	check(s.shield == 0 and s.hp == 72,"two bursts consume shield once then damage health")
	s = fresh(); s.mine_zones.append(zone(s.hit_center()+Vector2(Special.MINE_RADIUS+s.hit_radius()+1.0,0))) # just outside, whatever the hull size
	Special.step_mines(s,0.16)
	check(s.hp == 100 and s.mine_zones.is_empty(),"player outside radius plus ship radius takes no damage")
	s = fresh(); s.elapsed = 100
	e = s.spawn_enemy(Vector2(400,300),16); e.screen_time = 3; e.attack = 0
	Special.step(s,e,0.35)
	check(s.mine_zones.is_empty(),"sector growth does not restore the retired ground-zone attack")
	s = fresh(); e = s.spawn_enemy(Vector2(400,300),16); e.screen_time = 3; e.attack = 0
	for i in 24: s.mine_zones.append(zone(Vector2(100+i,100),0,1,99))
	Special.step(s,e,0.35)
	check(s.mine_zones.size() == 24,"mine zone pool stays capped at twenty-four")
	s = fresh(); s.stats.slow = 0.5; e = s.spawn_enemy(Vector2(400,300),16); e.screen_time = 3; e.attack = 0
	s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":10.0})
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(e.warning == 0.0 and s.mine_zones.is_empty(),"slowed movement does not restore ground-zone windup")
	s = fresh(); s.stats.slow = 0.5; s.fields.append({"pos":s.player,"radius":100.0,"power":0.5,"life":10.0})
	s.stats["regen"] = -0.5
	s.mine_zones.append(zone(s.player,28,1,0.16)); s.tick(0.16,Vector2.ZERO,Vector2.ZERO,false)
	check(s.hp == 72 and s.mine_zones.is_empty(),"world mine burst clock ignores movement slow")
	s = fresh(); s.mine_zones.append(zone(s.player,28,1,0.5)); s.paused = true
	s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(s.mine_zones[0].age == 0,"pause freezes mine zone")
	s.paused = false; s.cards.append(s.pool[0]); s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(s.mine_zones[0].age == 0,"card modal freezes mine zone")
	s = fresh(); e = s.spawn_enemy(s.player,16); s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.hp == 78,"source contact damage is 22")
	e.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(s.discovered.has(16),"direct kill unlocks void mine codex entry")
	# 2026-10-29 (user): a killed mine is no target, takes no damage (no numbers) and lets shots through.
	s = fresh(); e = s.spawn_enemy(Vector2(640, 200),16); e.hp = 0.0; Special.arm_void_mine(e)
	check(bool(e.get("mine_dead", false)) and bool(e.get("untargetable", false)), "a killed mine is marked untargetable")
	var hits := [0]
	s.damaged.connect(func(_a, _b, _c, _d, _e) -> void: hits[0] += 1)
	s.Effects.hit(s, "test", e, 50.0)
	check(hits[0] == 0, "a killed mine shows no damage numbers")
	s = fresh(); s.elapsed = 74.9
	var early: Dictionary = {}
	for i in 1500: early[int(EnemyCombat.roll_kind(s))] = true
	check(not early.has(16),"natural pool excludes void mine before 75 seconds")
	s.elapsed = 100
	var late: Dictionary = {}
	for i in 3000: late[int(EnemyCombat.roll_kind(s))] = true
	check(late.has(16),"natural pool includes void mine from 100 seconds")
	print("VOID_MINE_ENEMY: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
