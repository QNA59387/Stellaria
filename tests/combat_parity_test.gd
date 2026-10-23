extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(at_time: float = 0) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,8102027)
	s.elapsed = at_time; s.spawning = false; s.player = Vector2(1000,600)
	s.shield = 0; s.shield_lock = 100
	# Since 2026-10-16 living enemies stop growing once the final boss has fallen (surge_time set); before that they grow with time.
	return s
func advance(s: RefCounted, dt: float = 0) -> void:
	s.tick(dt,Vector2.ZERO,s.player,false)
func verify() -> void:
	for kind: int in State.IMPLEMENTED_KINDS:
		# User request 2026-10-15: the 절단자 (26) has a fixed 100,000 hp, so the source health scaling
		# does not apply to it.
		if kind == 26: continue
		var s = fresh()
		var e: Dictionary = s.spawn_enemy(Vector2(200,200),kind)
		e.speed = 0
		var expected: float = float(s.meteors[kind].hp)*e.radius/float(s.meteors[kind].radius)*0.271*(1.25 if kind == 15 else 1.0)
		check(is_equal_approx(e.max_hp,expected*0.8),"source early spawn scale kind %d" % kind)
		e.hp *= 0.4
		var satellites: Array = e.get("satellites",[]).duplicate()
		advance(s)
		check(is_equal_approx(e.max_hp,expected) and is_equal_approx(e.hp/e.max_hp,0.4),"early correction preserves damage ratio kind %d" % kind)
		s.elapsed = 300; advance(s)
		check(is_equal_approx(e.max_hp,expected*1.9),"existing enemy grows to five-minute baseline kind %d" % kind)
		s.surge_time = 300.0
		s.elapsed = 360; advance(s)
		check(is_equal_approx(e.max_hp,expected*1.9),"after the final boss a living enemy no longer grows kind %d" % kind)
		check(e.get("satellites",[]) == satellites,"satellite HP does not share body growth kind %d" % kind)
	var s = fresh(300)
	var e: Dictionary = s.spawn_enemy(Vector2(200,200),0)
	e.speed = 0; var initial: float = e.max_hp
	e.hp *= 0.5
	var amplifier: Dictionary = s.spawn_enemy(Vector2(210,200),10)
	amplifier.buff_timer = 0; amplifier.speed = 0
	s.elapsed = 360; advance(s)
	var growth := (1.0 + 360.0 / 60.0 * 0.18) / (1.0 + 300.0 / 60.0 * 0.18)
	check(is_equal_approx(e.max_hp,initial*1.15*growth),"amplifier and time growth compose once")
	check(is_equal_approx(e.hp,initial*0.65*growth),"amplifier healing and damaged HP scale together")
	var grown: float = e.hp
	advance(s)
	check(e.hp == grown,"same elapsed time never scales twice")
	s.elapsed = 350; advance(s)
	check(e.hp == grown,"time rewind never shrinks health")
	s.paused = true; s.elapsed = 420; advance(s,1)
	check(e.hp == grown,"pause prevents health growth")
	s.paused = false; s.cards.append(s.pool[0]); advance(s,1)
	check(e.hp == grown,"card choice prevents health growth")
	s.cards.clear(); e.hp = 0; advance(s)
	check(not s.enemies.has(e),"growth cannot resurrect dead enemy")
	s = fresh(300); e = s.spawn_enemy(Vector2(200,200),0)
	e.speed = 0; e.hp = 100; e.max_hp = 100; e.burn = 10; e.burn_time = 1
	s.elapsed = 360-0.1; advance(s,0.1)
	var late_growth := (1.0 + 360.0 / 60.0 * 0.18) / (1.0 + 300.0 / 60.0 * 0.18)
	check(is_equal_approx(e.hp,100.0 * late_growth - 1.0 - float(e.max_hp) * 0.01 * 0.1),"time growth precedes raw burn damage (plus the 1%/s max-health base burn since 2026-10-23)")
	for kind: int in [0,1,2,3,6,7,8]:
		s = fresh(300); e = s.spawn_enemy(Vector2(200,200),kind)
		s.player = Vector2(1000,200); e.speed = 100; e.velocity = Vector2(20,0)
		var response := 0.85 if kind == 2 else 1.5
		var decay := exp(-response*0.5)
		var expected_x := 200+70*0.5+(20-70)*(1-decay)/response
		advance(s,0.5)
		check(is_equal_approx(e.pos.x,expected_x) and is_equal_approx(e.velocity.x,70+(20-70)*decay),"source exponential chase kind %d" % kind)
	for fps: int in [15,30,60,120]:
		s = fresh(300); e = s.spawn_enemy(Vector2(200,200),2)
		s.player = Vector2(1000,200); e.speed = 100; e.velocity = Vector2(20,0)
		for frame in fps: advance(s,1.0/fps)
		check(absf(e.pos.x-(270+(20-70)*(1-exp(-0.85))/0.85)) < 0.001,"large meteor same trajectory at %dfps" % fps)
	for kind: int in State.IMPLEMENTED_KINDS:
		s = fresh(300); e = s.spawn_enemy(s.player,kind)
		e.pos = s.player; e.speed = 0; e.velocity = Vector2.ZERO
		# Stop behavior-specific displacement; test physical contact, not a spell.
		if kind == 26: e.rush_stage = "chase"; e.rush_timer = 5
		e.hp = 100; e.max_hp = 100
		s.invincible = 10
		advance(s)
		var expected_hp := 100 if kind in [4,5,26] else 75
		check(e.hp == expected_hp,"body contact recoil and dash exemption kind %d" % kind)
		check(s.hp == 100,"player invulnerability survives contact kind %d" % kind)
	s = fresh(300); e = s.spawn_enemy(s.player,0)
	e.speed = 0; e.hp = 100; e.max_hp = 100; e.burn_time = 1; e.burn = 0
	e.ally_shields = [{"life":4.0,"active":true}]
	s.invincible = 10; advance(s)
	check(e.hp == 100 and e.ally_shields.is_empty(),"contact consumes one ally shield")
	check(s.total_damage == 25,"absorbed contact uses source armor damage accounting")
	advance(s)
	check(e.hp == 100 and s.total_damage == 25,"ramming hurts once per contact (user rule 2026-10-23), no burn bonus or health-damage score")
	s = fresh(300); e = s.spawn_enemy(s.player,0)
	e.speed = 0; e.hp = 20; s.invincible = 10
	advance(s)
	check(s.kills == 1 and s.discovered.has(0) and not s.enemies.has(e),"direct collision defeat settles and unlocks same tick")
	s = fresh(300); e = s.spawn_enemy(Vector2(400,300),23)
	e.speed = 0; e.hp = 100; e.max_hp = 100
	var sat := Special.satellite_position(e,0)
	s.player = Vector2(sat.x,sat.y)
	advance(s)
	check(s.hp < 100 and e.hp == 100,"satellite-only contact cannot recoil on orbit core")
	s = fresh(300); e = s.spawn_enemy(s.player,0)
	e.speed = 0; e.hp = 20; s.hp = 1; s.stats.leech = 20
	advance(s)
	check(s.dying and not s.over and s.hp == 0,"fatal player contact starts the death sequence and leech cannot refill HP")
	check(s.kills == 1,"contact recoil kill in the fatal tick is still counted (source Game.tick continues)")
	# User decision 2026-10-13: without a defeated final boss there is no surge, however late it is.
	check(is_equal_approx(State.difficulty(600,0.18),1+10*0.18) and is_equal_approx(State.difficulty(600,0.18,400),(1+400.0/60*0.18)*3.0) and State.difficulty(300,0.18,400) == State.difficulty(300,0.18),"difficulty grows per minute and surges only from the given moment")
	s = fresh(400); s.surge_time = -1.0
	var calm: Dictionary = s.spawn_enemy(Vector2(200,200),0); calm.speed = 0
	var calm_hp: float = calm.max_hp
	s.elapsed = 460; advance(s)
	check(is_equal_approx(calm.max_hp,calm_hp*(1+460.0/60*0.18)/(1+400.0/60*0.18)) and is_equal_approx(s.threat(0.12),1+460.0/60*0.12),"while the final boss lives a late run only has the per-minute growth")
	var final_boss: Dictionary = State.BossFlow.begin(s,14)
	check(not final_boss.is_empty() and s.surge_time < 0,"fixture: the final boss is alive, no surge yet")
	final_boss.hp = 0; s.enemies.erase(final_boss); State.BossFlow.defeated(s,final_boss)
	check(s.surge_time == s.elapsed and s.final_boss_defeated_at == s.elapsed,"the surge starts at the moment the final boss falls")
	var at_defeat: float = s.threat(0.18)
	s.elapsed += 10.0
	check(is_equal_approx(s.threat(0.18),at_defeat*1.1),"ten seconds later difficulty is 10% higher")
	print("COMBAT_PARITY checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
