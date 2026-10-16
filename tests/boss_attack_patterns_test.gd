extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(kind: int, phase: int = 1) -> Array:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,11102026+kind*10+phase)
	s.elapsed = 180 if kind == 13 else 320
	s.spawning = false; s.player = Vector2(900,320)
	s.hp = 1000; s.max_hp = 1000; s.shield = 0; s.invincible = 0
	var e: Dictionary = Boss.begin(s,kind)
	e.pos = Vector2(300,320); e.speed = 0; e.velocity = Vector2.ZERO
	s.invincible = 0
	e.screen_time = 3; e.phase = phase; e.attack = 0; e.warning = 0; e.dash = 0
	# Isolate basic rotations; advanced combined combat has its own soak suite.
	e.special_timer = INF; e.summon_timer = INF
	if kind == 13 and phase == 2: e.mid_barrage_timer = INF
	return [s,e]
func release(s: RefCounted, e: Dictionary, warning: float) -> void:
	Boss.step(s,e,0,0)
	Boss.step(s,e,0,warning+0.001)
func verify() -> void:
	var pair := fresh(13)
	var s: RefCounted = pair[0]; var e: Dictionary = pair[1]
	release(s,e,0.95)
	check(s.boss_hazards.size() == 3 and e.boss_pattern == 1,"mid pattern0 creates three staged lasers")
	check(is_equal_approx(s.boss_hazards[0].delay,0.08) and is_equal_approx(s.boss_hazards[1].delay,0.56) and is_equal_approx(s.boss_hazards[2].delay,1.04),"triple laser source delays")
	check(s.boss_hazards.all(func(h: Dictionary) -> bool: return h.width == 26 and h.damage == 32*State.difficulty(180,0.12)),"phase1 laser width and damage")
	var hp: float = s.hp
	Boss.advance_attacks(s,0.56)
	check(s.hp == hp-32*State.difficulty(180,0.12),"center laser damages on activation")
	Boss.advance_attacks(s,0.2)
	check(s.hp == hp-32*State.difficulty(180,0.12),"laser corridor damages at most once")
	Boss.advance_attacks(s,1)
	check(s.boss_hazards.is_empty(),"triple laser hazards expire")

	pair = fresh(13); s = pair[0]; e = pair[1]; e.boss_pattern = 1
	release(s,e,0.95)
	check(e.dash == 0.62 and e.velocity.length() == 880 and e.boss_pattern == 2,"mid pattern1 locks phase1 dash")
	var start: Vector2 = e.pos
	Boss.step(s,e,0.62,0.62)
	check(is_equal_approx(e.pos.distance_to(start),880*0.62) and e.dash == 0 and e.attack == 2.5,"mid dash duration movement and recovery")

	pair = fresh(13); s = pair[0]; e = pair[1]; e.boss_pattern = 2
	release(s,e,0.95)
	check(s.pending_boss_volleys.size() == 4 and s.pending_boss_volleys[0].angles.size() == 14,"mid pattern2 queues four fourteen-shot rings")
	Boss.advance_attacks(s,0)
	check(s.hostile.size() == 14 and s.hostile.all(func(b: Dictionary) -> bool: return b.source == 13),"due mid volley emits boss bullets")
	Boss.advance_attacks(s,1)
	check(s.hostile.size() == 28,"second staged mid ring emits after one second")

	pair = fresh(13,2); s = pair[0]; e = pair[1]
	e.attack = 10; e.mid_barrage_timer = 0
	Boss.step(s,e,0,0)
	# User request 2026-10-15: fewer bullets in the second phase (source: ten shots every 0.75 s).
	check(s.hostile.size() == Boss.MID_BARRAGE_COUNT and Boss.MID_BARRAGE_COUNT == 6 and is_equal_approx(e.mid_barrage_timer,Boss.MID_BARRAGE_PERIOD) and Boss.MID_BARRAGE_PERIOD == 1.2,"mid phase2 continuous six-shot barrage cadence")
	s.hostile.clear(); Boss.step(s,e,0,1.19)
	check(s.hostile.is_empty(),"phase2 barrage cannot repeat early")
	Boss.step(s,e,0,0.011)
	check(s.hostile.size() == Boss.MID_BARRAGE_COUNT,"phase2 barrage repeats after 1.2 seconds")

	var expected_queues := {0:[4,16],1:[4,16],3:[4,9],4:[3,20]}
	for pattern: int in [0,1,3,4]:
		pair = fresh(14); s = pair[0]; e = pair[1]; e.boss_pattern = pattern
		release(s,e,0.8)
		check(s.pending_boss_volleys.size() == expected_queues[pattern][0],"final pattern%d queue count" % pattern)
		check(s.pending_boss_volleys[0].angles.size() == expected_queues[pattern][1],"final pattern%d projectile count" % pattern)
		check(e.boss_pattern == pattern+1 and e.attack == 2.1,"final pattern%d progression and phase1 cadence" % pattern)
	pair = fresh(14); s = pair[0]; e = pair[1]; e.boss_pattern = 2
	release(s,e,0.8)
	check(e.dash == 0.58 and e.velocity.length() == 1050 and e.boss_pattern == 3,"final pattern2 dash")
	Boss.step(s,e,0.58,0.58)
	check(e.dash == 0 and e.attack == 2.5,"final phase1 dash recovery")

	for phase: int in [1,2,3]:
		pair = fresh(14,phase); s = pair[0]; e = pair[1]
		release(s,e,0.8)
		check(s.pending_boss_volleys[0].angles.size() == [16,18,20][phase-1],"final radial count follows phase%d" % phase)
		check(e.attack == [2.1,1.45,1.1][phase-1],"final attack cadence follows phase%d" % phase)

	pair = fresh(13); s = pair[0]; e = pair[1]; e.boss_pattern = 2
	release(s,e,0.95)
	e.hp = 0
	Boss.advance_attacks(s,4)
	check(s.hostile.is_empty() and s.pending_boss_volleys.is_empty(),"dead owner cancels every pending volley")
	s.boss_hazards.append({"owner":e.id,"from":e.pos,"to":s.player,"delay":0.0,"age":0.0,"hit":false,"width":30.0,"source":13,"damage":99.0})
	Boss.advance_attacks(s,0)
	check(s.boss_hazards.is_empty(),"dead owner cancels beam hazards")

	pair = fresh(14); s = pair[0]; e = pair[1]
	Boss.step(s,e,0,0)
	var frozen_warning: float = e.warning
	s.paused = true; s.tick(2,Vector2.ZERO,s.player,false)
	check(e.warning == frozen_warning and s.pending_boss_volleys.is_empty(),"pause freezes boss warnings and queues")
	for kind: int in [13,14]:
		for fps: int in [15,60,120]:
			pair = fresh(kind,2); s = pair[0]; e = pair[1]
			s.hp = 1000000000; s.max_hp = s.hp; s.invincible = 0
			e.hp = 1000000000; e.max_hp = e.hp; e.speed = 150
			var peak_hostile := 0
			var peak_pending := 0
			for frame in 45*fps:
				s.tick(1.0/fps,Vector2.ZERO,s.player,false)
				peak_hostile = maxi(peak_hostile,s.hostile.size())
				peak_pending = maxi(peak_pending,s.pending_boss_volleys.size())
			check(int(e.boss_pattern) >= 5,"boss%d cycles patterns in fixed-step soak at%d FPS" % [kind,fps])
			check(peak_hostile > 0 and peak_hostile <= 240,"boss%d projectile cap at%d FPS" % [kind,fps])
			check(peak_pending <= 12 and s.boss_hazards.size() <= 3,"boss%d bounded deferred attacks at%d FPS" % [kind,fps])
			check(not s.over and s.enemies.size() == 1,"boss%d stable forty-five-second duel at%d FPS" % [kind,fps])
	print("BOSS_ATTACK_PATTERNS checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
