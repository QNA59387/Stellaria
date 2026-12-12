extends SceneTree
## P3-02: regression cases for the P3-01 audit findings E1, E2, E4, E5 and note N1
## (docs/ai/P3-01_ENEMY_AUDIT.md), and the recorded policy of the temporal extension.
## Source values are compared in compare_arcade_enemies.py.
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(time: float = 100.0) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,12102026)
	s.elapsed = time; s.spawning = false; s.treasure_next = INF
	s.mid_boss_spawned = true; s.final_boss_spawned = true
	s.player = Vector2(640,380); s.hp = 1e9; s.max_hp = 1e9; s.shield = 0; s.stats.shield = 0
	s.stats.buff_drop = -1.0; s.next_xp = 1000000000000
	return s

func place(s: RefCounted, kind: int, at: Vector2, hp: float = 1e6) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at,kind)
	e.radius = float(s.meteors[kind].radius); e.hp = hp; e.max_hp = hp; e.velocity = Vector2.ZERO
	e.speed = float(s.meteors[kind].speed); e.screen_time = 3.0; e.attack = 100.0
	return e

func tick(s: RefCounted, dt: float = 0.0) -> void:
	s.tick(dt,Vector2.ZERO,s.player,false)

func verify() -> void:
	# --- E1: the temporal meteor glides to a halt during its teleport warning. The source response is checked without the later
	# meteor steering (MeteorAI rolls its own dice; with them on, the glide check failed about one run in three).
	Special.MeteorAI.enabled = false
	var s := fresh()
	var e := place(s,19,Vector2(300,380)); e.velocity = Vector2(100,0); e.attack = 1.2
	tick(s,1.0/60)
	check(e.warning > 0.98 and e.velocity.x > 97 and e.velocity.x < 102,"the warning starts while the meteor is still moving")
	var start: Vector2 = e.pos
	var speed_then: float = e.velocity.x
	for i in 30: tick(s,1.0/60)
	check(is_equal_approx(e.velocity.x,speed_then*exp(-1.5*0.5)) and absf(e.velocity.y) < 0.001,"during the warning it decelerates with the source response of 1.5")
	check(e.pos.x-start.x > 30 and e.pos.x-start.x < 40,"it keeps travelling while it slows (about 35 px in the first half second)")
	var aim: Vector2 = e.aim
	var steps := 31
	while e.warning > 0 and steps < 200:
		tick(s,1.0/60); steps += 1
	check(steps >= 59 and steps <= 61 and e.pos == aim and e.velocity == Vector2.ZERO and e.attack == 3.0,"after 1.0 s it teleports to the locked point, stops, and waits three seconds")
	check(s.hostile.size() == Special.TEMPORAL_BULLET_COUNT,"the teleport fires its volley")
	Special.MeteorAI.enabled = true
	# The teleport point: 150 px from the player at the source angle, mirrored into y-down space, clamped like the source.
	for age: float in [0.0,0.5,PI/2,2.0,4.0]:
		s = fresh(); e = place(s,19,Vector2(300,300)); e.attack = 1.2; e.age = age; e.speed = 0.0
		Special.step_temporal(s,e,0.0,0.0)
		var expected: Vector2 = (s.player+Vector2(cos(age),-sin(age))*150.0).clamp(Vector2(35,100),Vector2(1245,685))
		check(e.aim.distance_to(expected) < 0.001,"teleport point for age %.2f is mirrored into screen space" % age)
	s = fresh(); s.player = Vector2(20,96); e = place(s,19,Vector2(300,300)); e.attack = 1.2; e.age = PI*0.75; e.speed = 0.0
	Special.step_temporal(s,e,0.0,0.0)
	check(is_equal_approx(e.aim.x,35.0) and is_equal_approx(e.aim.y,100.0),"teleport point is clamped to x >= 35 and to the top limit (Arcade y 620)")
	s = fresh(); s.player = Vector2(1270,690); e = place(s,19,Vector2(300,300)); e.attack = 1.2; e.age = -PI*0.25; e.speed = 0.0
	Special.step_temporal(s,e,0.0,0.0)
	check(is_equal_approx(e.aim.x,1245.0) and is_equal_approx(e.aim.y,685.0),"teleport point is clamped to x <= 1245 and to the bottom limit (Arcade y 35)")

	# --- E2: age-driven rotations turn the source way on screen.
	s = fresh(); e = place(s,23,Vector2(400,300))
	for age: float in [0.0,0.3,1.0,2.5]:
		e.age = age
		for index in 3:
			var sat := Special.satellite_position(e,index)
			var angle := age*1.8+index*TAU/3.0
			var expected := Vector2(400,300)+Vector2(cos(angle),-sin(angle))*(float(e.radius)+18)
			check(Vector2(sat.x,sat.y).distance_to(expected) < 0.001 and is_equal_approx(sat.z,float(e.radius)*0.28),"satellite %d at age %.1f sits at the mirrored source angle" % [index,age])
	e.age = 0.0
	var first := Special.satellite_position(e,0)
	e.age = 0.2
	var later := Special.satellite_position(e,0)
	check(later.y < first.y,"satellites move up from the right side: counter-clockwise on screen, as in the source")
	s = fresh(); e = place(s,17,Vector2(400,300)); e.prism_age = 1.0
	var edge := {"side":0,"radius":50.0}
	var line := Special.prism_line(e,edge)
	var base := Special.prism_angle(1.0)
	check(line[0].distance_to(Vector2(400,300)+Vector2(cos(base),-sin(base))*50.0) < 0.001 and line[1].distance_to(Vector2(400,300)+Vector2(cos(base+TAU/6),-sin(base+TAU/6))*50.0) < 0.001,"prism edges use the mirrored source angles")

	# --- E4: hostile shots live from 50 px above to 40 px below the screen.
	for row: Array in [[Vector2(640,-55),0],[Vector2(640,-45),1],[Vector2(640,765),0],[Vector2(640,755),1],[Vector2(-45,380),0],[Vector2(-35,380),1],[Vector2(1325,380),0],[Vector2(1315,380),1]]:
		s = fresh()
		s.hostile.append({"pos":row[0],"velocity":Vector2.ZERO,"age":0.0,"radius":4.0,"damage":10.0,"source":0})
		tick(s)
		check(s.hostile.size() == row[1],"hostile shot at %s is %s" % [row[0],"kept" if row[1] == 1 else "removed"])

	# --- E5: meteors far outside the screen are removed without credit.
	for row: Array in [[0,Vector2(-160,380),false],[0,Vector2(-140,380),true],[0,Vector2(1440,380),false],[0,Vector2(1420,380),true],
			[0,Vector2(640,830),false],[0,Vector2(640,810),true],[0,Vector2(640,-400),true],[4,Vector2(-160,380),false],[24,Vector2(-160,380),false],
			[13,Vector2(-160,380),true],[14,Vector2(-160,380),true]]:
		s = fresh(320); s.mid_boss_spawned = false; s.final_boss_spawned = false
		e = place(s,int(row[0]),row[1])
		if int(row[0]) in [13,14]: s.boss_intro = 0
		tick(s)
		check(s.enemies.has(e) == row[2],"kind %d at %s is %s" % [row[0],row[1],"kept" if row[2] else "removed"])
		if not row[2]: check(s.kills == 0 and s.score == 0 and not s.discovered.has(int(row[0])) and s.gems.is_empty() and s.chests.is_empty(),"removal of kind %d gives no kill, score, codex entry or drop" % row[0])
	s = fresh(); e = place(s,26,Vector2(-300,380)); e.rush_stage = "chase"; e.rush_timer = 5.0
	tick(s)
	check(s.enemies.has(e),"the rush meteor is exempt while it is outside")
	s = fresh(); s.spawning = true; s.spawn_timer = INF
	for i in 10: place(s,0,Vector2(100+80*i,200)) # ORDINARY_CAP is 10 (user's 작업본)
	check(not s.has_spawn_slot(),"fixture: the enemy list is full")
	s.enemies[0].pos = Vector2(-200,300)
	s.enemies[0].thrown = true # a meteor that came in is held by the walls since 2026-10-29; only a thrown one flies out
	tick(s)
	check(s.enemies.size() == 9 and s.has_spawn_slot(),"a meteor pushed far outside frees its slot")
	s = fresh(); s.stats.knockback = 3; e = place(s,1,Vector2(-140,380),1000.0); e.speed = 0.0
	e.thrown = true # outside and free: otherwise it would come in first (2026-12-11) and the walls would hold it
	s.player = Vector2(200,380)
	s.fire_bullet(e.pos,Vector2.LEFT,1.0); tick(s)
	check(e.velocity.x < -100,"fixture: knockback pushes the meteor away from the player")
	for i in 30: tick(s,1.0/60)
	check(not s.enemies.has(e) and s.kills == 0,"a meteor knocked far off screen disappears without a kill")

	# --- N1: invincibility counts down after mine zones in the same tick, before contacts.
	s = fresh(); s.mine_zones.append({"pos":s.player,"age":0.0,"burst":1,"burst_at":0.0,"hits":0,"damage":5.0,"instant":true})
	tick(s,1.0/60)
	check(s.hits_taken == 1 and is_equal_approx(s.invincible,1.0-1.0/60),"a mine hit leaves 1 s minus the current step of invincibility")
	s = fresh(); e = place(s,0,s.player); e.speed = 0.0
	tick(s,1.0/60)
	check(s.hits_taken == 1 and is_equal_approx(s.invincible,1.0),"a contact hit leaves the full second")

	# --- Temporal extension (user rule) and its recorded cap policy.
	s = fresh(); e = place(s,19,Vector2(300,300)); e.speed = 0.0
	Special.fire_temporal_volley(s,e)
	check(s.hostile.size() == Special.TEMPORAL_BULLET_COUNT and Special.TEMPORAL_BULLET_COUNT == 10,"the volley has ten shots")
	var delays := {}
	for shot: Dictionary in s.hostile: delays[snappedf(float(shot.retarget_at),0.001)] = true
	check(delays.size() == 10 and delays.keys().min() == 1.0 and delays.keys().max() == 2.0,"each shot retargets once, between 1 and 2 s")
	s = fresh()
	for i in 5: s.queue_temporal_summon(Vector2(200+40*i,300))
	check(s.temporal_summons.size() == 5,"five hits reserve five summons")
	for i in 47: tick(s,1.0/60)
	check(s.enemies.is_empty() and s.temporal_summons.size() == 5,"summons wait for their 0.8 s warning")
	for i in 3: tick(s,1.0/60)
	var kinds: Array = []
	for enemy: Dictionary in s.enemies: kinds.append(int(enemy.kind))
	check(s.enemies.size() == 5 and kinds.count(19) == 5 and s.temporal_summons.is_empty(),"after the warning five temporal meteors appear")
	# User rules (2026-10-12): summoned meteors are weakened; they and hatchlings are minions
	# outside the ordinary twenty, without a count limit, and live ten seconds.
	var reference: Dictionary = s.meteors[19]
	check(s.enemies.all(func(n: Dictionary) -> bool: return n.summoned and float(n.radius) <= float(reference.radius)*1.2*State.SUMMON_SIZE+0.001 and float(n.radius) >= float(reference.radius)*0.8*State.SUMMON_SIZE-0.001),"summoned meteors are marked and smaller")
	var seed_state := State.new(); seed_state.setup(root.get_node("App").source_catalog,7); seed_state.elapsed = 100.0
	var twin := State.new(); twin.setup(root.get_node("App").source_catalog,7); twin.elapsed = 100.0
	var normal: Dictionary = seed_state.spawn_enemy(Vector2(300,300),19)
	twin.spawning = false; twin.treasure_next = INF; twin.mid_boss_spawned = true; twin.final_boss_spawned = true; twin.player = Vector2(1000,600); twin.next_xp = 1000000000000
	twin.temporal_summons.append({"pos":Vector2(300,300),"life":0.0,"duration":0.8})
	twin.tick(0.0,Vector2.ZERO,twin.player,false)
	check(twin.enemies.size() == 1 and is_equal_approx(twin.enemies[0].max_hp,normal.max_hp*0.4) and is_equal_approx(twin.enemies[0].radius,normal.radius*0.7),"a summoned meteor has 40% health and 70% size of the same roll")
	s = fresh(); e = place(s,19,Vector2(300,300)); e.speed = 0.0; e.summoned = true
	Special.fire_temporal_volley(s,e)
	var summoned_delays: Array = []
	for shot: Dictionary in s.hostile: summoned_delays.append(float(shot.retarget_at))
	check(s.hostile.size() == 5 and is_equal_approx(summoned_delays.min(),1.0) and is_equal_approx(summoned_delays.max(),2.0),"a summoned meteor fires five shots with the same 1 to 2 s retarget spread")
	s = fresh(); s.player = Vector2(1000,600)
	for i in 10: place(s,0,Vector2(100+80*i,200)).speed = 0.0
	for i in 14: s.queue_temporal_summon(Vector2(300,300))
	check(s.temporal_summons.size() == s.MINION_CAP and not s.has_spawn_slot(),"every hit reserves a summon up to MINION_CAP (10), with the ordinary list full")
	for i in 50: tick(s,1.0/60)
	check(s.minion_count() == s.MINION_CAP and s.enemies.size() == 10 + s.MINION_CAP and not s.has_spawn_slot(),"the summons appear beside the full ordinary list")
	s.enemies = s.enemies.filter(func(n: Dictionary) -> bool: return n.get("summoned",false) or int(n.id) % 2 == 0)
	check(s.has_spawn_slot(),"minions do not use ordinary slots")
	# Lifetime: a tenth of the maximum health per second, faster when the player also hits.
	s = fresh(); s.player = Vector2(1000,600)
	s.temporal_summons.append({"pos":Vector2(300,300),"life":0.0,"duration":0.8})
	tick(s)
	var minion: Dictionary = s.enemies[0]; minion.speed = 0.0; minion.attack = 100.0; minion.warped_once = true; minion.warning = 0.0   # the first tick already started its leap warning (user request 2026-10-15)
	
	var full: float = minion.max_hp
	# Summons live MINION_LIFETIME (3 s): a third of their health a second.
	for i in 60: tick(s,1.0/60)
	check(absf(float(minion.hp)/float(minion.max_hp)-(1.0-1.0/s.MINION_LIFETIME)) < 0.002,"after one second a summon has lost a third of its maximum health")
	minion.hp = float(minion.hp)-float(minion.max_hp)*0.5
	for i in 6: tick(s,1.0/60)
	check(s.enemies.has(minion) and float(minion.hp)/float(minion.max_hp) < 0.17,"damage from the player adds to the decay")
	for i in 70: tick(s,1.0/60)
	check(not s.enemies.has(minion) and s.kills == 1 and s.score > 0 and s.discovered.has(19),"when its time runs out it counts as an ordinary kill (user decision 2026-10-13)")
	s = fresh(); s.player = Vector2(1000,600)
	s.temporal_summons.append({"pos":Vector2(300,300),"life":0.0,"duration":0.8})
	tick(s); minion = s.enemies[0]; minion.speed = 0.0; minion.attack = 100.0
	var ticks := 0
	while s.enemies.has(minion) and ticks < 700:
		tick(s,1.0/60); ticks += 1
	check(ticks >= 179 and ticks <= 181,"an untouched summon lives three seconds (MINION_LIFETIME)")
	s = fresh(); s.player = Vector2(1000,600)
	s.temporal_summons.append({"pos":Vector2(300,300),"life":0.0,"duration":0.8})
	tick(s); minion = s.enemies[0]; minion.speed = 0.0; minion.attack = 100.0
	minion.hp = 0.0; tick(s)
	check(not s.enemies.has(minion) and s.kills == 1,"a summon killed by the player still counts as a kill")
	s = fresh(); s.player = Vector2(1000,600)
	for i in 10: place(s,0,Vector2(100+80*i,200)).speed = 0.0
	var nest := place(s,21,Vector2(400,400)); nest.speed = 0.0
	Special.hatch(s,nest,[-1.0,0.0,1.0])
	var young: Array = s.enemies.filter(func(n: Dictionary) -> bool: return n.get("hatchling",false))
	check(young.size() == 3 and s.minion_count() == 3,"hatchlings appear even when the ordinary list is full")
	for child: Dictionary in young: child.speed = 0.0
	var young_full: float = young[0].max_hp
	for i in 90: tick(s,1.0/60)
	check(young_full > 0 and absf(float(young[0].hp)/float(young[0].max_hp)-0.5) < 0.002,"a hatchling has lost half its health after half its lifetime (1.5 s)")
	for i in 310: tick(s,1.0/60)
	check(s.enemies.filter(func(n: Dictionary) -> bool: return n.get("hatchling",false)).is_empty() and s.kills == 3 and s.enemies.has(nest),"hatchlings expire after ten seconds as three kills; the parent stays")
	# Sniper (user rule): the aim follows the player until SNIPER_LOCK before the shot.
	check(is_equal_approx(Special.SNIPER_LOCK,0.10),"sniper aim freezes for the requested final 0.1 seconds")
	for moving: bool in [false,true]:
		for late: bool in [false,true]:
			s = fresh(700.0 if late else 100.0); s.hp = 1e9; s.player = Vector2(640,380)
			var sniper := place(s,22,Vector2(640-320,380)); sniper.speed = 0.0; sniper.attack = 0.0
			var shot_steps := 0
			while shot_steps < 240 and (shot_steps < 60 or not s.hostile.is_empty()):
				s.tick(1.0/60,Vector2.DOWN if moving else Vector2.ZERO,s.player,false); shot_steps += 1
				if shot_steps == 2: check(sniper.warning > 0,"fixture: the sniper is taking aim")
			check((s.hits_taken == 0) == moving,"sniper %s a player who %s (%s)" % ["misses" if moving else "hits","keeps moving" if moving else "stands still","late run" if late else "early run"])
	s = fresh(); s.player = Vector2(640,380)
	var marksman := place(s,22,Vector2(320,380)); marksman.speed = 0.0; marksman.attack = 0.0
	tick(s,1.0/60)
	s.player = Vector2(640,480); tick(s,1.0/60)
	check(marksman.aim == Vector2(640,480),"the aim follows the player during the warning")
	while marksman.warning > Special.SNIPER_LOCK: tick(s,1.0/60)
	var locked: Vector2 = marksman.aim
	s.player = Vector2(640,300); tick(s,0.01)
	check(marksman.aim == locked and marksman.warning > 0,"the aim is locked shortly before the shot")
	# Moving late: a player who starts moving only when the shot is fired is still hit.
	s = fresh(); s.player = Vector2(640,380)
	marksman = place(s,22,Vector2(320,380)); marksman.speed = 0.0; marksman.attack = 0.0
	var guard := 0
	while s.hostile.is_empty() and guard < 200:
		tick(s,1.0/60); guard += 1
	for i in 30: s.tick(1.0/60,Vector2.DOWN,s.player,false)
	check(s.hits_taken == 1,"starting to move only after the shot is fired is too late")
	s = fresh(320); s.mid_boss_spawned = false
	Boss.begin(s,13)
	s.queue_temporal_summon(Vector2(300,300))
	check(s.temporal_summons.is_empty(),"cap policy: no reservation during a boss fight")
	print("ENEMY_LOGIC_FIXES checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
