extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(time: float = 0) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,10102026)
	s.elapsed = time; s.spawning = false; s.player = Vector2(1000,600)
	return s
func tick(s: RefCounted, dt: float = 0) -> void:
	if s.special_draw: s.apply_special(0) # a fallen boss pays a special draw; take it and go on
	s.tick(dt,Vector2.ZERO,s.player,false)
func defeat(s: RefCounted, e: Dictionary) -> void:
	# Boss redesign v2: the final boss dies only on its second bar after its last stand.
	if int(e.kind) == 14: e.bar = 2; e.finale_done = true
	Effects.damage(s,e,e.hp+1)
	tick(s)
func verify() -> void:
	var s = fresh(119.9); s.spawning = true; s.spawn_timer = 10; s.treasure_next = INF
	tick(s,0.09)
	check(Boss.current(s).is_empty(),"mid boss cannot spawn early")
	var straggler: Dictionary = s.spawn_enemy(Vector2(400,200),0)
	tick(s,0.02)
	check(Boss.current(s).is_empty() and s.boss_waiting == 13 and not s.has_spawn_slot(),"at 120 s the mid boss waits for the meteors left on the field (2026-10-24)")
	s.enemies.erase(straggler)
	s.hostile.append({"pos":Vector2.ZERO}); s.temporal_summons.append({"life":5.0})
	s.mine_zones.append({}); s.waves.append({}); s.trails.append({}); s.prism_waves.append({})
	Boss.advance(s, 0.02)
	var e := Boss.current(s)
	check(not e.is_empty() and e.kind == 13 and s.enemies.size() == 1 and s.boss_waiting == 0,"once they are gone it enters")
	check(s.hostile.is_empty() and s.temporal_summons.is_empty() and s.mine_zones.is_empty() and s.waves.is_empty() and s.trails.is_empty() and s.prism_waves.is_empty(),"entrance clears ordinary hazards and reservations")
	check(s.kills == 0,"the waiting is not a defeat")
	check(s.mid_boss_spawned and s.encounter_stage == "mid_boss","mid encounter state is explicit")
	check(is_equal_approx(e.max_hp,10000.0) and e.radius == 57,"mid boss: fixed radius and exactly 10000 health (2026-10-29)")
	check(s.invincible >= 2.5 and s.boss_intro == 2.2,"source intro and player grace")
	check(Boss.begin(s,14).is_empty(),"cannot create concurrent bosses")
	s.spawn_timer = 0; s.treasure_next = 0
	s.queue_temporal_summon(s.player)
	tick(s,0.1)
	check(s.enemies.size() == 1 and s.temporal_summons.is_empty(),"normal treasure and temporal spawning stay blocked during boss")
	s.SpecialEnemies.hatch(s,e,[-1,0,1])
	check(s.enemies.size() == 1 and not s.has_spawn_slot(),"hatch/spawn helper cannot bypass boss lock")
	var speed: float = e.speed
	e.hp = e.max_hp*0.5001; tick(s)
	check(e.phase == 1,"mid phase remains one above50percent")
	e.hp = e.max_hp*0.5
	s.hostile.append({"pos":Vector2.ZERO})
	tick(s)
	check(e.phase == 2 and is_equal_approx(e.speed,speed*1.18),"mid phase two threshold and speed")
	check(s.hostile.is_empty() and e.phase_flash == 1.5,"phase change clears hostile shots and flashes")
	tick(s)
	check(is_equal_approx(e.speed,speed*1.18),"phase speed cannot stack on repeated ticks")
	s.paused = true; var frozen: float = s.elapsed; var flash: float = e.phase_flash
	tick(s,10)
	check(s.elapsed == frozen and e.phase_flash == flash,"pause freezes boss clock")
	s.paused = false; s.cards.append(s.pool[0]); tick(s,10)
	check(s.elapsed == frozen and e.phase_flash == flash,"card modal freezes boss clock")
	s.cards.clear(); s.spawning = false; s.elapsed = 200
	defeat(s,e)
	check(s.kills == 1 and s.discovered.has(13) and s.final_due == 320,"mid defeat schedules final120seconds later")
	check(s.encounter_stage == "intermission" and not Boss.fighting(s),"mid defeat releases spawn lock")
	check(s.special_pending == 1 and not s.special_draw,"the fallen boss queues a special draw behind its death sequence (user request 2026-10-16)")
	for i in int((Boss.DEATH_BODY + 0.05) * 60.0): tick(s, 1.0 / 60.0)
	var shower: int = s.gems.size()
	tick(s,3.2)
	check(s.special_draw and s.cards.size() == 3,"which opens after the slower death (2026-10-24)")
	s.apply_special(0)
	check(s.pending_special_rewards.size() == 1 and bool(s.pending_special_rewards[0].claimed) and s.chests.is_empty(),"the boss pays out at once in experience, with no chest (user request 2026-10-15)")
	check(shower == 19 and s.gems.any(func(g: Dictionary) -> bool: return g.value == int(180*pow(1+200.0/180,1.25))),"boss still drops the source 180 base XP gem, plus its 18-piece experience shower (%d gems)" % shower)
	Boss.defeated(s,e); tick(s)
	check(s.pending_special_rewards.size() == 1 and s.final_due == 320 and s.kills == 1,"defeat hook cannot duplicate rewards or shift deadline")
	check(Boss.begin(s,13).is_empty(),"defeated mid boss cannot restart")
	s.spawning = true; s.elapsed = 319.9; s.spawn_timer = 0
	tick(s)
	check(Boss.current(s).is_empty() and not s.enemies.is_empty(),"ordinary combat resumes during intermission")
	s.elapsed = 320; tick(s)
	check(Boss.current(s).is_empty() and s.boss_waiting == 14,"the final boss waits for the meteors on the field")
	s.enemies.clear(); Boss.advance(s, 0.01)
	e = Boss.current(s)
	check(not e.is_empty() and e.kind == 14 and s.enemies.size() == 1,"final entrance uses defeat-relative deadline")
	check(e.radius == 65 and is_equal_approx(e.max_hp,Boss.FINAL_BOSS_HEALTH) and int(e.bar) == 1,"final boss: fixed size and a first bar of FINAL_BOSS_HEALTH")
	speed = e.speed
	e.hp = e.max_hp*0.5001; tick(s)
	check(e.phase == 1,"final phase one above 50 percent of bar 1")
	e.hp = e.max_hp*0.5; tick(s)
	check(e.phase == 2 and is_equal_approx(e.speed,speed*1.28),"final phase two at 50 percent of bar 1")
	e.hp = 0.0; tick(s)
	check(e.phase == 3 and int(e.bar) == 2 and is_equal_approx(e.hp,e.max_hp) and s.final_boss_defeated_at < 0,"bar 1 empty: transformation, bar 2 full, phase three")
	for i in 300: # the evolution lasts 4.2 s
		if not s.cards.is_empty(): s.choose_card(0) # level-up cards from the mid boss's experience would hold the clock
		tick(s,1.0/60.0)
	e.hp = e.max_hp*0.5; tick(s)
	check(e.phase == 3 and is_equal_approx(e.speed,speed*1.28),"the evolved form keeps one phase (no phase four, 2026-10-21)")
	s.elapsed = 400; s.spawning = false; defeat(s,e)
	check(s.final_boss_defeated_at == 400 and s.rush_next == 430 and s.encounter_stage == "survival","final defeat enables rush30seconds later")
	check(s.pending_special_rewards.size() == 2 and s.discovered.has(14),"each boss has a separate special reward and discovery")
	s.spawning = true; s.elapsed = 429.99; s.spawn_timer = INF; s.treasure_next = 0
	tick(s)
	check(s.enemies.is_empty(),"rush does not start early and treasure stops after final entrance %s" % [s.enemies.map(func(x: Dictionary) -> int: return int(x.kind))])
	s.elapsed = 430; tick(s)
	check(s.enemies.size() == 1 and s.enemies[0].kind == 26,"first post-final rush naturally spawns")
	check(is_equal_approx(s.rush_next,430+25.0),"after the first 절단자 the next comes 25 s later (then 20, 15, 10, 5 s)")
	var deadline: float = s.rush_next
	tick(s)
	check(s.enemies.size() == 1 and s.rush_next == deadline,"rush schedule cannot duplicate per tick")
	for i in 19: s.spawn_enemy(Vector2(200,200),0)
	s.elapsed = deadline; tick(s)
	check(s.enemies.size() == 20 and s.rush_next == deadline,"full cap preserves due rush without overfilling")
	while s.enemies.size() >= s.ORDINARY_CAP: s.enemies.pop_back() # below the cap (10 since 2026-10-23)
	var before_rush: int = s.enemies.size()
	tick(s)
	check(s.enemies.size() == before_rush + 1 and s.rush_next > deadline,"due rush uses next available slot")
	s = fresh(120); s.spawning = true
	for i in 20: s.spawn_enemy(Vector2(200,200),0)
	tick(s)
	check(not s.mid_boss_spawned,"mid entrance waits while meteors remain")
	s.enemies.clear(); tick(s)
	check(s.mid_boss_spawned and s.enemies.size() == 1,"and enters once the field is clear (2026-10-24)")
	s = fresh(120); e = Boss.begin(s,13)
	check(not s.discovered.has(13),"seeing boss alone does not unlock codex")
	e.pos = Vector2(500,200); e.speed = 0
	s.stats.boss = 1
	var before: float = e.hp
	Effects.impact(s,{"damage":10.0,"hit":{}},e)
	check(is_equal_approx(before-e.hp,20),"boss damage card recognizes real boss")
	s.stats.execute = 100; e.hp = e.max_hp*0.01
	Effects.impact(s,{"damage":1.0,"execute":100.0,"hit":{}},e)
	check(e.hp > 0,"execution cannot instantly kill a boss")
	s = fresh(320); e = Boss.begin(s,14)
	e.hp = e.max_hp*0.1
	tick(s)
	check(e.phase == 2,"large hit advances final boss only one phase per tick")
	tick(s)
	check(e.phase == 2 and int(e.bar) == 1,"phase three comes only with the second bar")
	var restarted = fresh()
	check(not restarted.mid_boss_spawned and not restarted.final_boss_spawned and restarted.final_due < 0 and is_inf(restarted.rush_next),"new run resets the entire boss timeline")
	check(restarted.pending_special_rewards.is_empty(),"new run cannot inherit deferred boss rewards")
	# Fixed-step lifecycle soak: no clock jumps; ordinary enemies are suppressed
	# in this scheduling fixture and bosses are defeated after five seconds.
	for fps: int in [15,60,120]:
		s = fresh(); s.spawning = true; s.spawn_timer = INF; s.treasure_next = INF
		s.hp = 1000000; s.max_hp = 1000000
		var rush_seen := false
		var spawn_lock_ok := true
		for frame in 345*fps:
			if not s.cards.is_empty(): s.choose_card(0)
			tick(s,1.0/fps)
			e = Boss.current(s)
			if not e.is_empty():
				# The final boss's healing crystals are part of its fight, not spawns.
				spawn_lock_ok = spawn_lock_ok and s.enemies.filter(func(x: Dictionary) -> bool: return not x.get("heal_crystal",false)).size() == 1 and not s.has_spawn_slot()
				if e.age >= 5: Effects.damage(s,e,e.hp+1)
			for enemy: Dictionary in s.enemies:
				if enemy.kind == 26: rush_seen = true
		check(s.mid_boss_started_at >= 120 and s.mid_boss_started_at <= 120+1.01/fps,"fixed-step mid deadline at%d FPS" % fps)
		check(s.final_boss_started_at >= s.final_due and s.final_boss_started_at <= s.final_due+1.01/fps,"fixed-step final deadline at%d FPS" % fps)
		check(s.mid_boss_defeated_at > 0 and s.final_boss_defeated_at > 0 and rush_seen,"fixed-step full boss-to-rush lifecycle at%d FPS" % fps)
		check(spawn_lock_ok and s.pending_special_rewards.size() == 2 and not s.over,"fixed-step lock rewards and survival at%d FPS" % fps)
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); await process_frame
	run.set_physics_process(false); run.state.spawning = false
	run.state.elapsed = 120; e = Boss.begin(run.state,13); run._update_hud()
	check(run.boss_health.visible and run.boss_label.text.contains(String(run.state.meteors[13].name)) and run.boss_label.text.contains("1/2"),"live boss HUD shows name and phase")
	check(is_equal_approx(run.boss_health.max_value,e.max_hp) and is_equal_approx(run.boss_health.value,e.hp),"HUD health uses actual boss values")
	e.hp = e.max_hp*0.5; tick(run.state); run._update_hud()
	check(run.boss_label.text.contains("2/2"),"HUD follows phase transition")
	defeat(run.state,e); run._update_hud()
	check(not run.boss_health.visible and run.boss_label.text.contains("최종 보스까지"),"HUD switches to final countdown on defeat")
	run.state.discovered[13] = true; run._show_codex()
	check(run.modal_column.find_child("MeteorCodexScroll",true,false) != null,"expanded meteor codex is scrollable")
	run.queue_free(); await process_frame
	print("BOSS_FOUNDATION checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
