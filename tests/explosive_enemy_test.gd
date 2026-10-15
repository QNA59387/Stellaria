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
func fresh(seed: int = 12120) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,seed)
	s.spawning = false
	s.shield = 0
	s.shield_lock = 10
	return s
func verify() -> void:
	var s = fresh()
	var e: Dictionary = s.spawn_enemy(Vector2(400,300),12)
	check(e.attack == 0 and e.screen_time == 0 and e.warning == 0 and not e.exploded,"explosive state initializes")
	check(Special.CONTACT_DAMAGE[12] == 26 and Special.COLORS[12] == Color("ff5d82"),"source contact damage and color")
	var start: Vector2 = e.pos
	Special.step(s,e,1.0)
	check(e.warning == 0 and e.pos != start,"three-second grace moves without charging")
	e.pos = Vector2(-10,300); Special.step(s,e,3.0)
	check(e.screen_time == 0 and e.warning == 0,"offscreen time resets grace")
	e.pos = s.player+Vector2(149,0); e.velocity = Vector2.ZERO
	Special.step(s,e,2.99)
	check(e.warning == 0,"grace blocks trigger before three seconds")
	Special.step(s,e,0.02)
	check(e.warning > 0 and e.warning < 1 and e.velocity == Vector2.ZERO,"nearby ready enemy begins one-second warning")
	var warning_pos: Vector2 = e.pos
	Special.step(s,e,0.4)
	check(e.pos == warning_pos and e.warning < 0.6,"warning freezes movement and advances clock")
	var before_hp: float = s.hp
	Special.step(s,e,0.7)
	check(e.hp == 0 and e.exploded,"warning completion detonates and marks death")
	check(is_equal_approx(before_hp-s.hp,28),"timed explosion deals source ranged damage once")
	var after_blast: float = s.hp
	s.invincible = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,after_blast),"death cleanup does not duplicate timed player damage")
	check(not s.discovered.has(12) and s.kills == 1,"timed self-detonation preserves source score but does not unlock codex")
	s = fresh(); e = s.spawn_enemy(s.player+Vector2(149,0),12); e.hp = 0
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,72),"early kill inside radius still explodes for 28")
	s = fresh(); e = s.spawn_enemy(s.player+Vector2(151,0),12); e.hp = 0
	s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,100),"early kill outside radius does not hurt player")
	s = fresh(); s.player = Vector2(900,600)
	var explosive: Dictionary = s.spawn_enemy(Vector2(300,300),12)
	var near: Dictionary = s.spawn_enemy(Vector2(380,300),0)
	var far: Dictionary = s.spawn_enemy(Vector2(401,300),0)
	# Source corrects the opening 0.8 spawn scale before this tick's damage.
	var near_hp: float = near.hp/0.8; var far_hp: float = far.hp/0.8
	var expected_blast: float = s.attack_damage()*1.5
	explosive.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(near_hp-near.hp,expected_blast),"explosive death damages nearby enemies within 100")
	check(is_equal_approx(far.hp,far_hp),"explosive death excludes enemies beyond 100")
	s = fresh(); s.player = Vector2(900,600); s.stats.creation = 1
	explosive = s.spawn_enemy(Vector2(300,300),12); near = s.spawn_enemy(Vector2(350,300),0)
	near.hp = 1000; near.max_hp = 1000
	near_hp = near.hp/0.8; s.hp = 50; explosive.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(near_hp-near.hp,s.attack_damage()*1.5),"creation and explosive overlap applies enemy blast only once")
	check(is_equal_approx(s.hp,52),"creation heal remains separate")
	s = fresh(); s.stats.creation = 1; s.hp = 100
	explosive = s.spawn_enemy(s.player,12); explosive.hp = 0; s.tick(0,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(s.hp,74),"source order applies explosion damage before creation heal")
	s = fresh(); e = s.spawn_enemy(s.player,12); e.screen_time = 3; s.stats.slow = 0.5
	s.fields.append({"pos":e.pos,"radius":100.0,"power":0.5,"life":10.0})
	s.tick(0.2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.warning,0.95),"global and local slow scale warning clock once")
	s.paused = true; var frozen_warning: float = e.warning; s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.warning,frozen_warning),"pause freezes warning")
	s.paused = false; s.cards.append(s.pool[0]); s.tick(2,Vector2.ZERO,Vector2.ZERO,false)
	check(is_equal_approx(e.warning,frozen_warning),"card modal freezes warning")
	s = fresh(); s.elapsed = 89.9
	var early: Dictionary = {}
	for i in 1500: early[int(EnemyCombat.roll_kind(s))] = true
	check(not early.has(12),"natural pool excludes explosive before 90 seconds")
	s.elapsed = 90
	var late: Dictionary = {}
	for i in 3000: late[int(EnemyCombat.roll_kind(s))] = true
	check(late.has(12),"natural pool includes explosive from 90 seconds")
	print("EXPLOSIVE_ENEMY: ","PASS" if failures == 0 else "FAIL"," (",checks," checks, ",failures," failures)")
	quit(0 if failures == 0 else 1)
