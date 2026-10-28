extends SceneTree
## P6-08 checkpoint B: the hands-on tutorial (user decision 2026-10-13). Each step ends by
## doing, the spotlight leaves the right things bright, the player cannot lose, and nothing
## of a tutorial run reaches the result screen, the records or the stored discoveries.
## Writes only inside a fresh folder under the OS temp directory and removes it at the end.
const State = preload("res://scripts/core/run_state.gd")
const Tutorial = preload("res://scripts/ui/tutorial.gd")
const Spotlight = preload("res://scripts/ui/spotlight.gd")
const Store = preload("res://scripts/meta/score_store.gd")
var checks := 0
var failures := 0
var work := ""
var app: Node
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func press(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code; event.physical_keycode = code; event.pressed = down
		root.push_input(event)

func frames(count: int = 2) -> void:
	for i in count: await process_frame

func lesson(seed_value: int = 608) -> Array:
	var s := State.new(); s.setup(app.source_catalog,seed_value)
	var t := Tutorial.new(); t.start(s)
	return [s,t]

func step(s: RefCounted, t: RefCounted, movement: Vector2 = Vector2.ZERO, dt: float = 1.0/60) -> void:
	s.advance_frame(dt,movement,s.player,true)
	t.update(dt)

## Plays until the given step is reached (or the tutorial is done) with a simple pilot.
func play_to(s: RefCounted, t: RefCounted, target: int, limit: int = 6000) -> int:
	var ticks := 0
	while ticks < limit and not t.done and t.step < target:
		var movement := Vector2.ZERO
		match t.step:
			Tutorial.MOVE: movement = Vector2.RIGHT
			Tutorial.SHOOT:
				# Fly to the nearest orb once the targets are down.
				if not s.gems.is_empty(): movement = s.player.direction_to(s.gems[0].pos)
			Tutorial.CARD:
				if not s.cards.is_empty(): s.choose_card(0)
			Tutorial.DASH: s.try_dash(Vector2.RIGHT, s.player)
			Tutorial.ULT: s.try_ultimate()
			Tutorial.DODGE:
				# Step aside while the dasher warns or dashes.
				if s.enemies.has(t.dasher) and (float(t.dasher.warning) > 0 or float(t.dasher.dash) > 0):
					movement = (t.dasher.aim - t.dasher.pos).orthogonal().normalized()
					if (s.player + movement * 60).y < 150 or (s.player + movement * 60).y > 650: movement = -movement
			Tutorial.BOSS:
				if s.enemies.has(t.boss): movement = Vector2.from_angle(ticks * 0.05)
		step(s,t,movement)
		ticks += 1
	return ticks

func verify() -> void:
	app = root.get_node("App")
	work = OS.get_temp_dir().path_join("stellaria-godot-tutorial-%08x%08x" % [randi(),randi()])
	DirAccess.make_dir_recursive_absolute(work)
	var real_scores := FileAccess.get_file_as_string("user://scores.json") if FileAccess.file_exists("user://scores.json") else "<none>"
	app.score_store_path = work.path_join("scores.json")
	app.settings_path = work.path_join("settings.json")
	check(not app.tutorial_mode,"a normal start is not a tutorial")

	# --- Step logic on the bare state.
	var pair := lesson(); var s: RefCounted = pair[0]; var t: RefCounted = pair[1]
	check(t.step == Tutorial.MOVE and not t.done and t.goal().contains("WASD") and t.progress() == "튜토리얼 1 / %d" % Tutorial.STEP_COUNT,"starts with the move step")
	check(not s.spawning and s.treasure_next == INF and s.enemies.is_empty() and ",".join(t.highlights()) == "player","nothing appears by itself; the ship is lit")
	for i in 120: step(s,t)
	check(t.step == Tutorial.MOVE and s.enemies.is_empty() and s.elapsed > 1.9,"standing still does not end the move step")
	var ticks := play_to(s,t,Tutorial.SHOOT)
	check(t.step == Tutorial.SHOOT and t.moved >= Tutorial.MOVE_DISTANCE and ticks < 200,"moving about 300 px ends it")
	check(s.enemies.size() == 3 and s.enemies.all(func(e: Dictionary) -> bool: return int(e.kind) == 0 and e.max_hp == Tutorial.TARGET_HEALTH and Rect2(0,95,1280,625).has_point(e.pos)) and ",".join(t.highlights()) == "player,experience","three weak meteors appear on screen; ship and experience bar are lit")
	var level_before: int = s.level
	play_to(s,t,Tutorial.CARD)
	check(t.step == Tutorial.CARD and s.kills == 3 and s.orbs_collected >= 1 and s.gems.is_empty() and s.level == level_before+1 and s.cards.size() == 3,"three kills and the orbs collected lead to a level-up with three cards")
	check(t.highlights().is_empty() and t.goal().contains("카드"),"the card choice is not shaded")
	for i in 60: step(s,t)
	check(t.step == Tutorial.CARD and s.cards.size() == 3,"the card step waits for a choice")
	play_to(s,t,Tutorial.DODGE)
	check(t.step == Tutorial.DODGE and s.owned.size() == 1 and s.cards.is_empty() and s.next_xp == 1000000000,"picking a card continues; no further level-ups")
	check(s.enemies.size() == 1 and int(t.dasher.kind) == 4 and t.focus_enemy() == t.dasher and ",".join(t.highlights()) == "player,enemy","one dasher appears and is lit with the ship")
	check(absf(t.dasher.pos.x - s.player.x) > 300 or t.dasher.pos.x in [80.0,1200.0],"the dasher starts at a distance")
	# Standing still gets hit: the step repeats with a hint.
	var hits: int = s.hits_taken
	var guard := 0
	while guard < 900 and s.hits_taken == hits:
		step(s,t); guard += 1
	while guard < 1200 and float(t.dasher.get("dash",0)) > 0:
		step(s,t); guard += 1
	step(s,t)
	check(s.hits_taken > hits and t.step == Tutorial.DODGE and t.note == Tutorial.RETRY_TEXT and s.enemies.has(t.dasher),"being hit by the dash repeats the step with a hint")
	check(s.hp >= s.max_hp * 0.35 and not s.dying and not s.over,"the player cannot lose in the tutorial")
	play_to(s,t,Tutorial.VITALS)
	check(t.step == Tutorial.VITALS and t.note == "" and ",".join(t.highlights()) == "player,vitals","a clean dodge ends the step; the health bars are lit")
	check(s.enemies.size() == 1 and int(s.enemies[0].kind) == 1 and not s.enemies.has(t.dasher),"the dasher is gone and one small meteor comes for the lesson hit")
	hits = s.hits_taken
	guard = 0
	while guard < 900 and not t.hit_seen:
		step(s,t); guard += 1
	check(t.hit_seen and s.hits_taken == hits+1 and s.enemies.is_empty() and t.step == Tutorial.VITALS,"the hit is shown and the meteor removed; the step waits so the bars can be read")
	for i in int(Tutorial.READ_TIME*60)-5: step(s,t)
	check(t.step == Tutorial.VITALS,"it waits the whole reading time")
	for i in 10: step(s,t)
	check(t.step == Tutorial.PERK and t.goal().contains("ALT"),"then one line about perks (2026-10-23)")
	play_to(s,t,Tutorial.BOSS)
	check(t.step == Tutorial.BOSS and s.enemies.size() == 1 and int(t.boss.kind) == 13 and t.boss.max_hp == Tutorial.BOSS_HEALTH and s.encounter_stage == "mid_boss","then the practice boss enters with reduced health")
	check(",".join(t.highlights()) == "enemy,boss_bar" and t.focus_enemy() == t.boss,"boss and boss bar are lit")
	var kills_before: int = s.kills
	ticks = play_to(s,t,Tutorial.STEP_COUNT,60*120)
	check(t.done and s.mid_boss_defeated_at >= 0 and s.kills >= kills_before+1 and ticks < 60*90,"the boss can be beaten well inside ninety seconds (done %s, defeated %s, kills %d/%d, ticks %d, boss hp %s)" % [t.done, s.mid_boss_defeated_at, s.kills, kills_before + 1, ticks, str(t.boss.hp)])
	check(s.chests.is_empty() and s.pending_special_rewards.is_empty() and s.hostile.is_empty(),"the practice boss leaves no reward")
	check(t.goal() == Tutorial.DONE_TEXT and t.progress() == "튜토리얼 완료" and t.highlights().is_empty(),"the tutorial ends with the start prompt and no shade")
	check(not s.over and not s.dying and s.hp > 0,"the run never ended")
	var total: float = s.elapsed
	check(total < 150.0,"the whole tutorial took under two and a half minutes with a simple pilot (%.0f s)" % total)

	# Pausing freezes the lesson.
	pair = lesson(609); s = pair[0]; t = pair[1]
	s.paused = true
	for i in 60:
		s.player += Vector2(10,0); t.update(1.0/60)
	check(t.step == Tutorial.MOVE and t.moved == 0.0 and t.highlights().is_empty(),"a paused tutorial does not advance and is not shaded")
	s.paused = false
	# The safety net works at any step.
	s.hp = 0.0; t.update(0.0)
	check(s.hp == 1.0,"tutorial hull is clamped at one instead of being refilled")

	# --- Spotlight geometry.
	var light := Spotlight.new()
	var area := Rect2(0,0,1280,720)
	light.holes = [Rect2(100,100,200,100)] as Array[Rect2]
	var shade: Array[Rect2] = light.shade_rects(area)
	var covered := 0.0
	for rect: Rect2 in shade: covered += rect.get_area()
	check(is_equal_approx(covered,area.get_area()-20000.0) and shade.all(func(r: Rect2) -> bool: return not r.intersects(light.holes[0])),"one hole: the shade covers everything else and nothing of the hole")
	light.holes = [Rect2(100,100,200,100),Rect2(250,150,200,100),Rect2(900,-50,500,120)] as Array[Rect2]
	shade = light.shade_rects(area)
	var clean := true
	for rect: Rect2 in shade:
		for hole: Rect2 in light.holes: clean = clean and not rect.intersects(hole)
		for other: Rect2 in shade: clean = clean and (rect == other or not rect.intersects(other))
	covered = 0.0
	for rect: Rect2 in shade: covered += rect.get_area()
	var lit := 20000.0+20000.0-50.0*50.0+380.0*70.0
	check(clean and is_equal_approx(covered,area.get_area()-lit),"overlapping and partly off-screen holes: shade pieces overlap neither holes nor each other")
	light.holes = [] as Array[Rect2]
	check(light.shade_rects(area).size() == 1,"no hole: one full rectangle (and the control is hidden)")
	light.free()

	# --- On the run screen.
	app.tutorial_mode = true
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); current_scene = run
	run.set_physics_process(false); await frames()
	check(run.tutorial != null and run.spotlight != null and run.tutorial_box != null and not run.state.spawning,"a tutorial run has its goal line and spotlight")
	run._physics_process(1.0/60); await frames()
	check(run.tutorial_step.text == "튜토리얼 1 / %d" % Tutorial.STEP_COUNT and run.tutorial_goal.text.contains("WASD") and run.spotlight.visible and run.spotlight.holes.size() == 1 and run.spotlight.holes[0].has_point(run.state.player),"the first goal is shown and the ship is lit")
	check(run.spotlight.mouse_filter == Control.MOUSE_FILTER_IGNORE and run.spotlight.get_index() < run.overlay.get_index() and Rect2(0,0,1280,720).encloses(run.tutorial_box.get_global_rect()),"the shade ignores the mouse, sits below the modal layer, and the goal line is on screen")
	var skip: Button = run.find_child("SkipTutorial",true,false)
	check(skip != null and skip.focus_mode == Control.FOCUS_NONE and Rect2(0,0,1280,720).encloses(skip.get_global_rect()),"a skip button is on screen and takes no keyboard focus")
	press(KEY_ESCAPE); run._physics_process(1.0/60)
	check(run.modal_kind == "pause" and not run.tutorial_box.visible and not run.spotlight.visible,"the pause panel hides goal line and shade")
	check(not FileAccess.file_exists(app.settings_path),"a tutorial stores no discoveries")
	press(KEY_ESCAPE); run._physics_process(1.0/60)
	check(run.modal_kind == "" and run.tutorial_box.visible and run.spotlight.visible,"closing it brings them back")
	run.tutorial._enter(Tutorial.VITALS); run._physics_process(1.0/60); await frames()
	check(run.spotlight.holes.size() == 2 and run.spotlight.holes[1].encloses(run.health.get_global_rect()) and run.spotlight.holes[1].encloses(run.shield_bar.get_global_rect()),"the health and shield bars are inside the lit area")
	run.tutorial._enter(Tutorial.BOSS); run._physics_process(1.0/60); await frames()
	check(run.spotlight.holes.size() == 2 and run.spotlight.holes[0].has_point(run.tutorial.boss.pos) and run.spotlight.holes[1].encloses(run.boss_status.get_global_rect()),"the boss and its bar are lit")
	# Giving up leaves to the menu without a report.
	press(KEY_ESCAPE); press(KEY_Q); press(KEY_Q); await frames()
	check(current_scene != run and current_scene != null and current_scene.name == "MainMenu" and not app.tutorial_mode,"giving up a tutorial returns to the menu, not to a report")
	check(not FileAccess.file_exists(app.score_store_path),"and saves nothing")
	current_scene.queue_free(); current_scene = null; await frames()

	# Finishing: ENTER starts a real run.
	app.tutorial_mode = true
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); current_scene = run
	run.set_physics_process(false); await frames()
	press(KEY_ENTER); await frames()
	check(current_scene == run and run.tutorial != null,"ENTER does nothing before the tutorial is done")
	run.tutorial.done = true; run._physics_process(1.0/60)
	check(run.tutorial_goal.text == Tutorial.DONE_TEXT and not run.spotlight.visible,"the end prompt is shown without shade")
	press(KEY_ENTER); await frames()
	check(current_scene != run and current_scene.name == "Run" and current_scene.tutorial == null and not app.tutorial_mode and current_scene.state.spawning and current_scene.state.elapsed < 1.0 and current_scene.state.kills == 0,"ENTER starts a fresh real run")
	check(current_scene.get_node_or_null("HUD").find_child("TutorialGoal",true,false) == null,"a real run has no tutorial controls")
	current_scene.queue_free(); current_scene = null; await frames()

	# Skipping, and a run that ends anyway, never reach a report.
	app.tutorial_mode = true
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); current_scene = run
	run.set_physics_process(false); await frames()
	run.find_child("SkipTutorial",true,false).pressed.emit(); await frames()
	check(current_scene != run and current_scene.name == "Run" and current_scene.tutorial == null,"the skip button starts a real run")
	current_scene.queue_free(); current_scene = null; await frames()
	app.tutorial_mode = true
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); current_scene = run
	run.set_physics_process(false); await frames()
	run.state.finish(); await frames()
	check(current_scene != run and current_scene.name == "MainMenu" and not FileAccess.file_exists(app.score_store_path),"even a finished tutorial state shows no report")
	current_scene.queue_free(); current_scene = null; await frames()

	# --- The menu exposes the lightweight tutorial prototype; normal play still clears the flag.
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu); current_scene = menu; await frames()
	var labels: Array = menu.find_children("*","Button",true,false).map(func(b: Button) -> String: return b.text)
	check(labels.any(func(t: String) -> bool: return t.contains("튜토리얼")) and menu.open_button.has_focus(),"the menu offers the tutorial prototype")
	press(KEY_T); await frames()
	check(current_scene == menu and menu.ship_select != null and bool(menu.ship_select.tutorial_preview) and menu.ship_select.tutorial_hint.text.contains("속성"),"T opens the pre-flight tutorial with the attribute explanation")
	menu.close_ship_select(); await frames()
	menu.start_game(); await frames()
	app.tutorial_mode = true
	menu.ship_select.launch_button.pressed.emit(); await frames()
	check(current_scene.name == "Run" and current_scene.tutorial == null and not app.tutorial_mode,"the start entry clears the tutorial flag")
	current_scene.queue_free(); current_scene = null; await frames()

	app.tutorial_mode = false; app.settings_path = ""; app.discovered.clear()
	for file: String in DirAccess.get_files_at(work): DirAccess.remove_absolute(work.path_join(file))
	DirAccess.remove_absolute(work)
	check(not DirAccess.dir_exists_absolute(work),"temporary test directory removed")
	check(real_scores == (FileAccess.get_file_as_string("user://scores.json") if FileAccess.file_exists("user://scores.json") else "<none>"),"the real score file is untouched")
	print("TUTORIAL checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
