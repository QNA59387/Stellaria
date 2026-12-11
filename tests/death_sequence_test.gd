extends SceneTree
## P2-01: death sequence (source start_death / Game.update). Source values are compared
## in compare_arcade_death.py; this suite covers flow, input lock and edge cases.
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(time: float = 100) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,12102026)
	s.elapsed = time; s.spawning = false; s.treasure_next = INF
	s.mid_boss_spawned = true; s.final_boss_spawned = true
	s.player = Vector2(640,380); s.hp = 1; s.max_hp = 100; s.shield = 0; s.stats.shield = 0
	return s

func frame(s: RefCounted, dt: float = 1.0/60, movement: Vector2 = Vector2.ZERO, firing: bool = true) -> void:
	s.advance_frame(dt,movement,s.player,firing)

func settle(s: RefCounted) -> void:
	for i in 20: frame(s,0.25)

func verify() -> void:
	check(State.DEATH_DURATION == 2.6 and State.DEATH_TIME_SCALE == 0.28,"source duration 2.6 s and 0.28x slow motion")

	# --- Start of the sequence.
	var s := fresh()
	var results := [0]
	var feedback: Array[String] = []
	s.finished.connect(func() -> void: results[0] += 1)
	s.feedback.connect(func(kind: String, _at: Vector2) -> void: feedback.append(kind))
	s.combo = 7; s.combo_timer = 2.0; s.destination = Vector2(900,400); s.score = 1000
	s.hurt(50)
	check(s.dying and not s.over and s.hp == 0 and s.death_timer == 2.6 and s.death_pos == Vector2(640,380),"lethal hit starts a 2.6 s death sequence")
	check(s.combo == 0 and s.destination == Vector2.INF and results[0] == 0 and feedback.count("death") == 1,"combo and move target cleared, no result yet")
	check(s.score == 1000,"survival score is not added before the result")

	# --- Input lock and slow motion.
	var target: Dictionary = s.spawn_enemy(Vector2(200,200),0)
	target.speed = 0; target.hp = 100000; target.max_hp = 100000
	var shots: int = s.shots_fired
	var enemy_far: Dictionary = s.spawn_enemy(Vector2(1100,640),0)
	enemy_far.hp = 100000; enemy_far.max_hp = 100000
	var far_start: Vector2 = enemy_far.pos
	for i in 30: frame(s,1.0/60,Vector2.RIGHT,true)
	check(s.player == Vector2(640,380) and s.velocity == Vector2.ZERO,"movement input is ignored while dying")
	check(s.shots_fired == shots,"the ship does not fire while dying")
	check(s.elapsed == 100 and is_equal_approx(s.death_timer,2.1),"run time is frozen while the death clock runs in real time")
	check(enemy_far.pos != far_start,"enemies keep moving during the sequence")
	s.destination = Vector2(100,100)
	frame(s)
	check(s.destination == Vector2.INF and s.player == Vector2(640,380),"click-to-move is cancelled while dying")
	s.paused = true
	var held: float = s.death_timer
	frame(s,0.5)
	check(s.death_timer == held and s.dying,"a paused state holds the death clock")
	s.paused = false

	# --- No draw can open and nothing revives the wreck.
	s.stats.regen = 500; s.stats.leech = 50
	s.xp = s.next_xp*3
	s.chests.append({"pos":s.player,"tier":0,"source":"treasure"})
	s.chests.append({"pos":s.player,"tier":7,"source":"mid_boss","reward":{"claimed":false}})
	var level: int = s.level
	for i in 30: frame(s)
	check(s.cards.is_empty() and s.level == level and s.chests.size() == 2 and not s.chest_choices,"no level-up or chest draw opens during the sequence")
	check(not s.open_chest(0) and not s.open_chest(7) and not s.chests[1].reward.claimed,"chests cannot be opened while dying")
	check(s.hp == 0 and s.dying,"regen cannot refill HP during the sequence")
	var clock: float = s.death_timer
	s.hurt(999); s.start_death()
	check(s.death_timer == clock and is_equal_approx(clock,held-0.5) and feedback.count("death") == 1,"further hits do not restart the sequence")

	# --- Kills during the sequence still count; HP stays at zero.
	var weak: Dictionary = s.spawn_enemy(Vector2(300,500),0)
	weak.speed = 0; weak.hp = 1
	var kills: int = s.kills
	var score: int = s.score
	Effects.damage(s,weak,5)
	frame(s)
	check(s.kills == kills+1 and s.score > score and s.hp == 0,"a kill during the sequence is counted and leech does not heal")

	# --- Exactly one result, after the full duration.
	var guard := 0
	while not s.over and guard < 1000:
		frame(s); guard += 1
	check(s.over and not s.dying and results[0] == 1 and s.death_timer == 0,"the run ends once when the death clock reaches zero")
	check(s.elapsed == 100,"run time never advanced during the sequence")
	var final_score: int = s.score
	check(final_score >= score+1000,"survival score (10 per second) is added at the result")
	check(s.cards.is_empty() and s.chests.size() == 2 and s.level == level,"queued level-up and chests are not granted after death")
	for i in 30: frame(s,0.25,Vector2.RIGHT,true)
	s.finish(); s.hurt(10); s.start_death()
	check(results[0] == 1 and s.score == final_score and not s.dying and s.over,"nothing changes after the result")

	# --- Duration is frame-rate independent; a long frame cannot skip the world far ahead.
	for fps: int in [15,30,60,120,144]:
		s = fresh(); s.hurt(50)
		var real_time := 0.0
		guard = 0
		while not s.over and guard < 5000:
			frame(s,1.0/fps); real_time += 1.0/fps; guard += 1
		check(real_time >= 2.6-0.000001 and real_time < 2.6+1.0/fps+0.000001,"result arrives 2.6 s after death at %d FPS (%.4f s)" % [fps,real_time])
	s = fresh(); s.hurt(50)
	s.hostile.append({"pos":Vector2(100,100),"velocity":Vector2(100,0),"age":0.0,"radius":5.0,"damage":10.0,"source":0})
	frame(s,5.0)
	check(s.over and is_equal_approx(s.hostile[0].pos.x,100+100*0.25*0.28),"one very long frame ends the sequence but advances the world by at most 0.25 s x 0.28")

	# --- Revive, give-up, restart.
	s = fresh(); s.stats.revive = 1
	s.hurt(50)
	check(not s.dying and not s.over and s.hp == 100 and is_equal_approx(s.invincible, 1.0),"revive prevents the sequence (1 s invulnerability since 2026-12-11)")
	s.invincible = 0; s.hurt(500)
	check(s.dying and s.stat("revive") == 0,"second lethal hit starts it")
	s = fresh(); results = [0]
	s.finished.connect(func() -> void: results[0] += 1)
	s.finish()
	check(s.over and not s.dying and results[0] == 1 and s.death_timer == 0,"give-up settles immediately without a death sequence")
	s = fresh(); s.hurt(50); frame(s,1.0)
	results = [0]
	s.finished.connect(func() -> void: results[0] += 1)
	s.finish()
	check(s.over and not s.dying and results[0] == 1,"finish() during the sequence settles once")
	settle(s)
	check(results[0] == 1,"the death clock cannot settle a finished run again")
	var restarted := fresh()
	check(not restarted.dying and restarted.death_timer == 0 and not restarted.over and Engine.time_scale == 1.0,"a new run starts at normal time with no death state")

	# --- Boss and player dying in the same tick are settled once.
	for revive in [0,1]:
		s = fresh(320); s.mid_boss_spawned = false; s.final_boss_spawned = false
		s.stats.revive = revive
		var e: Dictionary = Boss.begin(s,13)
		e.pos = Vector2(300,320); e.speed = 0; e.velocity = Vector2.ZERO; e.hp = 1; e.phase = 2
		e.attack = 100; e.special_timer = INF; e.summon_timer = INF; e.mid_barrage_timer = INF
		s.boss_intro = 0; s.invincible = 0
		results = [0]
		s.finished.connect(func() -> void: results[0] += 1)
		s.fire_bullet(e.pos,Vector2.RIGHT,10)
		s.hostile.append({"pos":s.player,"velocity":Vector2.ZERO,"age":0.0,"radius":5.0,"damage":100.0,"source":13})
		s.tick(0,Vector2.ZERO,s.player,false)
		check(s.kills == 1 and s.pending_special_rewards.size() == 1 and s.chests.is_empty() and s.mid_boss_defeated_at == 320,"boss kill is recorded in the fatal tick (revive %d)" % revive)
		check(s.dying == (revive == 0) and not s.over and results[0] == 0,"player death starts the sequence unless revived (revive %d)" % revive)
		settle(s)
		check(s.over == (revive == 0) and results[0] == (1 if revive == 0 else 0) and s.kills == 1 and s.pending_special_rewards.size() == 1,"one result, one boss record (revive %d)" % revive)

	# --- P4-04: the fatal tick itself already follows the dying rules (recorded difference).
	s = fresh(); s.player_burn_ticks = 1; s.player_burn_timer = 0
	target = s.spawn_enemy(Vector2(200,200),0); target.speed = 0; target.hp = 100000; target.max_hp = 100000
	s.fire_timer = 0
	s.tick(1.0/60,Vector2.RIGHT,target.pos,true)
	check(s.dying and s.shots_fired == 0 and s.player == Vector2(640,380),"a fatal burn tick with a live target neither fires nor moves")
	# A long fatal frame: the rest of the frame keeps the world moving but not the run clock.
	s = fresh()
	s.hostile.append({"pos":s.player,"velocity":Vector2.ZERO,"age":0.0,"radius":5.0,"damage":50.0,"source":0})
	s.hostile.append({"pos":Vector2(100,100),"velocity":Vector2(100,0),"age":0.0,"radius":5.0,"damage":10.0,"source":0})
	frame(s,0.25,Vector2.RIGHT,true)
	check(s.dying and not s.over and s.death_timer == 2.6 and is_equal_approx(s.elapsed,100+1.0/60),"death inside a long frame freezes run time at once and does not start the death clock early")
	check(s.hostile.size() == 1 and s.hostile[0].pos.x > 100 and s.player.x < 641,"the rest of the fatal frame moves the world, not the ship")
	# Pickups and XP on the wreck are consumed like in the source but change nothing.
	s = fresh(); s.hurt(50)
	s.buff_pickups.append({"pos":s.player,"kind":"repair","age":0.0})
	s.buff_pickups.append({"pos":s.player,"kind":"phase","age":0.0})
	s.gems.append({"pos":s.player,"value":100000,"velocity":Vector2.ZERO,"attract":0.0})
	frame(s)
	check(s.buff_pickups.is_empty() and s.powers_collected == 2 and s.gems.is_empty() and s.hp == 0 and s.dying,"buff pickups and XP orbs are collected by the wreck without healing it")
	s.hurt(1)
	check(s.phase_charges == 1 and s.hp == 0,"a phase charge picked up while dying is not spent by later hits")
	guard = 1
	while not s.over and guard < 1000:
		frame(s); guard += 1
	check(s.over and guard == 157 and s.level == 1 and s.cards.is_empty() and s.xp >= s.next_xp,"a level-up earned on the wreck never opens a draw and the run still ends on time (%d frames)" % guard)
	# Spawning goes on while dying (source: only the player side is frozen).
	s = fresh(); s.spawning = true; s.spawn_timer = 0; s.elapsed = 150.0; s.hurt(50)   # past the thinned-out opening (user request 2026-10-15)
	for i in 120: frame(s)
	check(s.enemies.size() == 2,"ordinary spawning continues at slow-motion pace during the sequence")
	# A modal state cannot coexist with the sequence: every draw entry point refuses.
	s = fresh(); s.hurt(50); s.xp = s.next_xp*5
	s._check_level()
	check(s.cards.is_empty() and not s.choose_card(0) and not s.select_chest_card(0) and not s.confirm_chest_card() and not s.apply_special(0) and not s.reroll_card(0),"no card API can open or change a draw while dying")

	# --- Run scene: input lock, overlay, result, music.
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); await process_frame
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	run.state.elapsed = 100; run._update_music(); run._update_hud()
	check(not run.death_fade.visible and run.music.key == "mid2","no death overlay during play")
	run.state.shield = 0; run.state.stats.shield = 0; run.state.hurt(100000)
	run._update_hud(); run._update_music()
	check(run.state.dying and run.death_fade.visible and run.modal_kind == "" and not run.overlay.visible,"death overlay shows instead of the result")
	check(run.music.key == "mid2","music does not change during the sequence")
	run._show_pause()
	check(not run.state.paused and run.modal_kind == "","pause is refused while dying")
	run._show_codex(); run._show_probability()
	check(not run.state.paused and run.modal_kind == "" and not run.overlay.visible,"codex and probability screens are refused while dying")
	var pause_key := InputEventAction.new()
	pause_key.action = "pause_codex"; pause_key.pressed = true
	run._unhandled_input(pause_key)
	var click := InputEventAction.new()
	click.action = "move_to_pointer"; click.pressed = true
	run._unhandled_input(click)
	check(not run.state.paused and run.state.destination == Vector2.INF,"keys and clicks are ignored while dying")
	var early_alpha: float = run.death_fade.color.a
	for i in 60: run.state.advance_frame(1.0/60,Vector2.ZERO,run.state.player,false)
	run._update_hud()
	check(run.death_fade.color.a > early_alpha and run.death_fade.color.a <= 210/255.0+0.001,"overlay darkens with progress, capped like the source")
	check(run.modal_kind == "" and not run.state.over,"result is not shown before the clock ends")
	settle(run.state); run._update_hud(); run._update_music()
	check(run.state.over and run.modal_kind == "result" and run.overlay.visible and not run.death_fade.visible,"result opens when the sequence ends")
	check(run.music.key == "early1","result screen returns to early1")
	run.queue_free(); await process_frame
	# --- P4-04: the real scene loop (_physics_process) carries a death to the result.
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); await process_frame
	run.state.spawning = false; run.state.treasure_next = INF
	run.state.shield = 0; run.state.stats.shield = 0
	await physics_frame
	run.state.invincible = 0; run.state.hurt(100000)
	var loop_frames := 0
	var pause_button: Button = null
	for node: Node in run.find_children("*","Button",true,false):
		if node.name == "PauseButton": pause_button = node
	while not run.state.over and loop_frames < 1000:
		if loop_frames == 30 and pause_button != null: pause_button.pressed.emit()
		if loop_frames == 60: run._unhandled_input(pause_key)
		await physics_frame; loop_frames += 1
	var expected_frames: int = ceili(2.6*Engine.physics_ticks_per_second)
	check(run.state.over and loop_frames >= expected_frames and loop_frames <= expected_frames+2,"scene loop reaches the result %d physics frames after death despite pause attempts (expected about %d)" % [loop_frames,expected_frames])
	check(run.modal_kind == "result" and run.overlay.visible and not run.death_fade.visible and not run.state.paused and run.music.key == "early1","scene loop ends on the result screen with the overlay gone")
	run.queue_free(); await process_frame
	print("DEATH_SEQUENCE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
