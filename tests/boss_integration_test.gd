extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new(); s.setup(root.get_node("App").source_catalog,12102026)
	s.elapsed = 180; s.spawning = false; s.player = Vector2(1000,580)
	return s
func verify() -> void:
	check(DisplayServer.get_name() == "headless","integration test must run without a game window")
	var s := fresh(); var e: Dictionary = s.BossFlow.begin(s,13)
	var before := [s.elapsed,s.player,s.invincible,s.hp,s.shield,e.pos,e.age,e.special_timer]
	s.advance_frame(0.5,Vector2.LEFT,e.pos,true)
	check(is_equal_approx(s.boss_intro,1.7),"intro clock advances in real time")
	check(before == [s.elapsed,s.player,s.invincible,s.hp,s.shield,e.pos,e.age,e.special_timer],"intro freezes battle, player and grace time")
	check(s.bullets.is_empty() and s.hostile.is_empty(),"intro cannot fire")
	s.paused = true; s.advance_frame(10,Vector2.LEFT,e.pos)
	check(is_equal_approx(s.boss_intro,1.7),"pause freezes intro")
	s.paused = false; s.cards.append(s.pool[0]); s.advance_frame(10,Vector2.ZERO,e.pos)
	check(is_equal_approx(s.boss_intro,1.7),"card selection freezes intro")
	s.cards.clear(); s.advance_frame(2,Vector2.ZERO,e.pos)
	check(s.boss_intro == 0 and s.elapsed == before[0],"intro ending frame does not simulate excess time")
	s.advance_frame(1.0/60,Vector2.ZERO,e.pos,false)
	check(is_equal_approx(s.elapsed,before[0]+1.0/60),"combat resumes next frame")
	s = fresh(); var old_time: float = s.elapsed
	s.advance_frame(3,Vector2.ZERO,s.player,false)
	check(is_equal_approx(s.elapsed,old_time+0.25),"catch-up is bounded to quarter second")
	# User request 2026-10-20: on its second bar the final boss closes the arena in slowly.
	s = fresh(); e = s.spawn_enemy(Vector2(800,250),14)
	e.phase = 2; e.bar = 1; e.screen_time = 3; e.speed = 0; e.attack = 100
	s.advance_frame(0.2,Vector2.ZERO,s.player,false)
	check(s.boss_arena_radius == 730,"the arena stays open on the first bar")
	e.phase = 3; e.bar = 2 # the evolved form (one phase since 2026-10-21)
	s.player = Vector2(1260,690)
	s.advance_frame(0.2,Vector2.ONE,s.player,false)
	check(s.boss_arena_radius < 730 and s.boss_arena_radius > 725,"the arena starts closing slowly on the second bar (%.1f)" % s.boss_arena_radius)
	s.boss_arena_radius = 430
	s.advance_frame(0.2,Vector2.ONE,s.player,false)
	check(s.boss_arena_radius >= 420 and s.player.distance_to(Vector2(640,360)) <= s.boss_arena_radius,"the player is kept inside the closing arena")
	e.hp = 0; s.Effects.damage(s,e,1,false)
	s.enemies.erase(e); s.advance_frame(0.2,Vector2.ZERO,s.player,false)
	check(s.boss_arena_radius > 430,"the arena opens again without the boss")
	# Scene adapter must use the frame gate, not bypass it by calling tick.
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); await process_frame; run.set_physics_process(false)
	run.state.spawning = false; run.state.elapsed = 180
	e = run.state.BossFlow.begin(run.state,13); old_time = run.state.elapsed
	run._physics_process(0.25)
	check(run.state.elapsed == old_time and is_equal_approx(run.state.boss_intro,1.95),"live Run adapter honors intro gate")
	check(run.audio.is_empty(),"headless Run does not instantiate sound players")
	check(run.boss_label.text.contains("BOSS"),"headless HUD reflects entrance without opening a window")
	run.queue_free(); await process_frame
	# A long display frame must be equivalent to successive source-sized ticks.
	for fps in [10,15,30,60,120]:
		s = fresh(); var control := fresh()
		for target: RefCounted in [s,control]:
			e = target.spawn_enemy(Vector2(450,280),14)
			# Already in the last phase: a phase change would freeze only the frame-driven state.
			e.phase = 3; e.bar = 2; e.hp = e.max_hp*0.3; e.speed = 30
			e.attack = 0.7; e.special_timer = 0; e.core_cycle = 0; e.screen_time = 3
			target.invincible = 100; target.boss_arena_radius = 400
			target.BossSpecial.rotating(target,e,2)
		for frame in fps*3: s.advance_frame(1.0/fps,Vector2.RIGHT,Vector2(450,280),false)
		# At <=60Hz the wrapper uses 60Hz; at120Hz preserve that native step.
		for frame in maxi(60,fps)*3: control.tick(1.0/maxi(60,fps),Vector2.RIGHT,Vector2(450,280),false)
		var a: Dictionary = s.BossFlow.current(s); var b: Dictionary = control.BossFlow.current(control)
		check(a.pos.distance_to(b.pos) < 0.01 and absf(a.attack-b.attack) < 0.0001,"frame subdivision follows equivalent ticks at%d FPS" % fps)
		check(s.boss_hazards.size() == control.boss_hazards.size() and is_equal_approx(s.boss_arena_radius,control.boss_arena_radius),"compound hazard/arena cadence at%d FPS" % fps)
	# Three card builds, both boss phases, pause/card interruption, defeat and restart.
	var builds := [
		{"damage":2.0,"rate":2.0,"shots":2.0,"pierce":2.0,"homing":1.0,"boss":1.0},
		{"drone":3.0,"freeze":2.0,"slow":0.4,"orbit":2.0,"storm":1.0,"gravity":2.0},
		{"missile":2.0,"cascade":2.0,"incendiary":2.0,"shrapnel":2.0,"rebound":1.0,"judgment":1.0}]
	for kind in [13,14]:
		for build_index in builds.size():
			s = fresh(); s.elapsed = 180 if kind == 13 else 320
			s.stats.merge(builds[build_index],true); s.hp = 1000000; s.max_hp = s.hp
			e = s.BossFlow.begin(s,kind); e.pos = Vector2(480,260); e.screen_time = 3
			# High enemy health keeps the full 65s schedule reachable; this is not a balance test.
			e.hp = 10000000; e.max_hp = e.hp
			var peaks := [0,0,0]; var patterns_seen := {}; var modal_frozen := true
			var phase_seen := 1
			for frame in 65*30:
				if frame == 20*30: e.hp = e.max_hp*0.49
				# The final boss: empty its first bar (transformation to bar 2, phase 3), then halve bar 2.
				if frame == 35*30 and kind == 14: e.hp = 0.0
				if frame == 50*30 and kind == 14: e.hp = e.max_hp*0.49
				if frame in [25*30,45*30]:
					var frozen := [s.elapsed,e.attack,e.special_timer,s.boss_arena_radius,s.hostile.size()]
					s.paused = true; s.advance_frame(1,Vector2.ONE,e.pos); s.paused = false
					s.cards.append(s.pool[0]); s.advance_frame(1,Vector2.ONE,e.pos); s.cards.clear()
					modal_frozen = modal_frozen and frozen == [s.elapsed,e.attack,e.special_timer,s.boss_arena_radius,s.hostile.size()]
				# The final boss's corner sweeps and every rush body kill on touch (2026-10-16): this fixture is about the schedule, not survival.
				s.invincible = maxf(s.invincible,1.0)
				var mouse: Vector2 = s.boss_cores[0].pos if not s.boss_cores.is_empty() else e.pos
				# Naturally earned level-up cards also pause play; let the test bot select.
				if not s.cards.is_empty(): s.choose_card(0)
				s.advance_frame(1.0/30,Vector2(cos(frame*0.017),sin(frame*0.017)),mouse)
				if int(e.get("move",0)) != 0: patterns_seen[int(e.move)] = true
				phase_seen = maxi(phase_seen,int(e.phase))
				peaks[0] = maxi(peaks[0],s.bullets.size()); peaks[1] = maxi(peaks[1],s.hostile.size()); peaks[2] = maxi(peaks[2],s.enemies.size())
			check(not s.over and s.total_damage > 0,"build%d damages boss%d and survives fixture" % [build_index,kind])
			check(patterns_seen.size() >= 4 and phase_seen == (2 if kind == 13 else 3),"build%d runs many patterns and reaches boss%d's last phase (%d patterns)" % [build_index,kind,patterns_seen.size()])
			check(modal_frozen,"build%d freezes compound encounter in modals" % build_index)
			check(peaks[0] <= 180 and peaks[1] <= 240 and peaks[2] <= 20,"card/boss combination remains bounded")
			check(s.enemies.all(func(v: Dictionary) -> bool: return int(v.kind) in [13,14] or v.get("boss_summoned",false)),"no random enemy leaks into boss encounter")
			for core: Dictionary in s.boss_cores.duplicate(): s.BossSpecial.hit_core(s,core,core.hp)
			for selection in 32:
				if s.cards.is_empty(): break
				s.choose_card(0)
			if kind == 14: e.bar = 2; e.finale_done = true # past its last stand
			s.Effects.damage(s,e,e.hp+1,false); s.advance_frame(1.0/30,Vector2.ZERO,s.player,false)
			check(s.pending_special_rewards.size() == 1 and s.discovered.has(kind),"compound encounter settles exactly one boss reward")
			check(s.boss_hazards.is_empty() and s.boss_cores.is_empty() and s.boss_marks.is_empty() and s.boss_summons.is_empty() and s.boss_teleports.is_empty() and s.boss_zones.is_empty() and s.boss_fields.is_empty() and s.boss_safe.is_empty() and s.boss_clones.is_empty() and s.boss_shots.is_empty(),"compound death clears every owner hazard")
			check(s.has_spawn_slot() and s.boss_arena_radius == 730,"defeat releases spawn lock and arena")
			s.spawning = true; s.spawn_timer = 0; s.treasure_next = INF
			for selection in 32:
				if s.cards.is_empty(): break
				s.choose_card(0)
			# The final boss grants a five-second recovery window before ordinary spawns resume.
			# Staged death completes first; the final boss then owns a five-second
			# spawn grace. Close the three-pick reward that opens after the sequence.
			for frame in 300: s.advance_frame(1.0 / 30.0,Vector2.ZERO,s.player,false)
			for selection in 32:
				if s.cards.is_empty(): break
				s.choose_card(0)
			s.advance_frame(0.1,Vector2.ZERO,s.player,false)
			var resumed: bool = s.enemies.any(func(v: Dictionary) -> bool: return int(v.kind) not in [13,14] and not v.get("boss_summoned",false))
			check(resumed,"ordinary spawning resumes after boss death (kind=%d elapsed=%.2f final_at=%.2f cards=%d dying=%s slot=%s)" % [kind, s.elapsed, s.final_boss_defeated_at, s.cards.size(), str(s.boss_dying), str(s.has_spawn_slot())])
			var restarted := fresh()
			check(restarted.boss_cores.is_empty() and restarted.pending_special_rewards.is_empty() and restarted.boss_intro == 0 and restarted.boss_arena_radius == 730,"restart has no inherited encounter state")
	for kind in [13,14]:
		for revive in [false,true]:
			s = fresh(); e = s.BossFlow.begin(s,kind); s.boss_intro = 0
			e.pos = Vector2(400,300); e.speed = 0; e.hp = 1; e.special_timer = INF; e.attack = 100
			e.phase = 2 if kind == 13 else 3
			if kind == 14: e.bar = 2; e.finale_done = true
			s.hp = 1; s.shield = 0; s.stats.shield = 0; s.invincible = 0
			if revive: s.stats.revive = 1
			s.fire_bullet(e.pos,Vector2.RIGHT,10)
			s.hostile.append({"pos":s.player,"velocity":Vector2.ZERO,"age":0.0,"radius":5.0,"damage":100.0,"source":kind})
			var observer := {"kills":-1,"rewards":-1}
			var inspect_result := func() -> void: observer.kills = s.kills; observer.rewards = s.pending_special_rewards.size()
			s.finished.connect(inspect_result)
			s.tick(0,Vector2.ZERO,s.player,false)
			check(s.kills == 1 and s.discovered.has(kind) and s.pending_special_rewards.size() == 1,"same-tick boss death retained for kind%d revive%s" % [kind,revive])
			check(s.dying != revive and not s.over,"same-tick player lethal hit starts the death sequence unless revived")
			if not revive:
				check(observer.kills == -1,"result signal waits for the death sequence")
				for frame in 20: s.advance_frame(0.25,Vector2.ZERO,s.player,false)
				check(s.over and observer.kills == 1 and observer.rewards == 1,"result signal sees finalized boss record")
				var final_score: int = s.score
				s.finish(); s.advance_frame(1,Vector2.ZERO,s.player,false)
				check(s.score == final_score and s.kills == 1 and s.pending_special_rewards.size() == 1,"repeated finish cannot duplicate boss records")
			s.finished.disconnect(inspect_result)
	print("BOSS_INTEGRATION checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
