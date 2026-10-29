extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
var failures := 0
var checks := 0
var catalog: Dictionary

func _initialize() -> void:
	call_deferred("run_checks")

func result_button(run: Node, label: String) -> Button:
	# The report layout changed with P5-01; find its buttons by their text.
	for button: Button in run.modal_column.find_children("*","Button",true,false):
		if button.text == label: return button
	return null

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func fresh() -> RefCounted:
	var state := State.new()
	state.setup(catalog, 42)
	state.spawning = false
	return state

func advance(state: RefCounted, seconds: float, move: Vector2 = Vector2.ZERO) -> void:
	for i in int(seconds * 60): state.tick(1.0 / 60, move, Vector2(640,200), false)

func run_checks() -> void:
	catalog = root.get_node("App").source_catalog
	var a = fresh()
	var b = fresh()
	advance(a, 1, Vector2.RIGHT)
	advance(b, 1, Vector2.ONE)
	check(absf(a.player.distance_to(Vector2(640,380)) - b.player.distance_to(Vector2(640,380))) < 0.01, "diagonal speed normalized")
	var c = fresh()
	for i in 30: c.tick(1.0/30, Vector2.RIGHT, Vector2.ZERO, false)
	check(c.player.distance_to(a.player) < 0.01, "30/60 Hz exact movement integration")
	advance(a, 10, Vector2.RIGHT)
	check(a.player.x == 1262, "playfield boundary")
	a = fresh()
	a.destination = Vector2(740,380)
	advance(a, 2)
	check(a.player.x > 700, "click destination drives movement")
	a.tick(1.0/60, Vector2.LEFT, Vector2.ZERO, false)
	check(a.destination == Vector2.INF, "keyboard cancels click target")
	a = fresh()
	a.shield = 10
	a.combo = 12
	a.hurt(10000)
	check(a.hp == 100 and a.shield == 0 and a.shield_lock == 10 and a.combo == 12, "shield blocks entire oversized hit and preserves combo")
	advance(a, 9.9)
	check(a.shield == 0, "shield cannot regenerate while locked")
	advance(a, 0.2)
	check(a.shield > 0, "shield starts regenerating after ten seconds")
	a.shield = 0
	a.invincible = 0
	a.combo = 8
	a.hurt(14)
	check(a.hp == 86 and a.combo == 0, "health damage breaks combo")
	a = fresh()
	var enemy: Dictionary = a.spawn_enemy(Vector2(640,300))
	a.bullets.append({"pos": Vector2(500,300), "velocity": Vector2(20000,0), "damage": 100.0, "age": 0.0})
	a.tick(1.0/60, Vector2.ZERO, Vector2.ZERO, false)
	check(a.kills == 1 and a.enemies.is_empty() and a.gems.size() == 1 and a.discovered.has(0), "swept projectile kill awards score, orb and discovery")
	a = fresh()
	a.spawn_enemy(Vector2(600,200))
	a.tick(1.0/60, Vector2.ZERO, Vector2(600,200))
	check(a.shots_fired == 1 and a.bullets.size() == 1, "automatic shooting without mouse click")
	a = fresh()
	a.gems.append({"pos": a.player, "value": 155, "velocity": Vector2.ZERO, "attract": 0.0})
	a.tick(1.0/60, Vector2.ZERO, Vector2.ZERO, false)
	check(a.level == 2 and a.cards.size() == 3 and a.next_xp == 129, "orb collection opens level-up choices")
	var before: float = a.elapsed
	advance(a, 2, Vector2.RIGHT)
	check(a.elapsed == before and a.player == Vector2(640,380), "cards freeze combat and elapsed time")
	var ids: Dictionary = {}
	for card: Dictionary in a.cards: ids[card.id] = true
	check(ids.size() == 3, "three distinct choices")
	var selected: Dictionary = a.cards[0]
	var old: float = a.stat(selected.effect)
	a.choose_card(0)
	check(a.cards.is_empty() and is_equal_approx(a.stat(selected.effect), old + float(selected.value)), "selection applies source effect and resumes")
	for card: Dictionary in a.pool:
		b = fresh()
		b.cards.append(card)
		b.choose_card(0)
		check(b.owned.get(card.id) == 1 and b.stat(card.effect) > 0, "basic card effect " + card.id)
	a = fresh()
	for card: Dictionary in a.pool: a.owned[card.id] = int(card.cap)
	for line: Dictionary in a.CardLines.LINES:
		for i in a.CardLines.PER_TIER.size(): a.line_picks[a.CardLines.tier_key(String(line.id), i)] = a.CardLines.PER_TIER[i]
	a.xp = 108
	a.owned["line:double_tap"] = 3 # the staged line counts its stages in owned (2026-10-28)
	a.tick(1.0/60, Vector2.ZERO, Vector2.ZERO, false)
	check(a.level == 2 and a.cards.is_empty(), "exhausted pool cannot soft-lock run")
	a = fresh()
	a.elapsed = 12
	a.score = 100
	a.shield = 0
	a.hurt(1000)
	a.finish()
	check(a.over and a.score == 220, "death ends run; time bonus applied exactly once")
	before = a.elapsed
	advance(a, 2)
	check(a.elapsed == before, "game-over freezes simulation")
	b = fresh()
	check(b.hp == 100 and b.score == 0 and b.level == 1 and b.owned.is_empty(), "fresh run has no previous state")
	# Three simulated minutes with real spawn/fire/collision; deterministic collection bot.
	a = fresh()
	a.spawning = true
	a.max_hp = 1000000000.0
	a.hp = a.max_hp
	var selections := 0
	var soak_frames := 0
	while a.elapsed < 180 and soak_frames < 12000:
		soak_frames += 1
		if not a.cards.is_empty():
			if a.choose_card(0): selections += 1
		# Bot protection isolates soak/resource stability from player survival skill.
		a.invincible = 1
		var goal := Vector2(640,380)
		if not a.gems.is_empty(): goal = a.gems[0].pos
		a.tick(1.0/60, a.player.direction_to(goal) if a.player.distance_to(goal) > 8 else Vector2.ZERO, goal)
	check(a.elapsed > 179 and a.kills > 0 and a.orbs_collected > 0 and selections > 0, "180-second deterministic combat/XP/card soak")
	# Minions (hatchlings, weakened summons) live outside the ordinary ceiling of 20 (user rules 2026-10-12/14).
	var ordinary_enemies: int = a.enemies.size() - a.minion_count()
	check(ordinary_enemies <= 20 and a.bullets.size() <= 180, "enemy and projectile caps (ordinary %d, minions %d, bullets %d)" % [ordinary_enemies, a.minion_count(), a.bullets.size()])
	print("SOAK: time=", a.elapsed, " kills=", a.kills, " orbs=", a.orbs_collected, " cards=", selections, " enemies=", a.enemies.size(), " bullets=", a.bullets.size())
	# Real scene/UI checks, not only simulation.
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	run.set_physics_process(false)
	run.state.xp = 108
	run.state._check_level()
	check(run.overlay.visible and run.modal_kind == "cards", "level-up signal opens card UI")
	run.card_age = 10.0; run.reveal_all_cards() # past the level-up reveal (cards turned over)
	run._select_card(0)
	check(not run.overlay.visible, "card UI closes after selection")
	run._show_pause()
	check(run.state.paused and run.modal_kind == "pause", "pause UI")
	run._resume()
	check(not run.state.paused and not run.overlay.visible, "resume UI")
	run.state.shield = 0
	run.state.hurt(1000)
	run._update_hud()
	check(run.state.dying and run.modal_kind == "" and not run.overlay.visible and run.death_fade.visible, "lethal hit starts the death sequence before results")
	for frame in 20: run.state.advance_frame(0.25,Vector2.ZERO,run.state.player,false)
	run._update_hud()
	check(run.modal_kind == "result" and run.overlay.visible and not run.death_fade.visible, "death signal opens results")
	run.queue_free()
	await process_frame
	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	current_scene.open_button.pressed.emit()
	await process_frame
	if current_scene.guide != null: current_scene.guide.close() # the game guide comes first (2026-10-29)
	await process_frame; await process_frame
	current_scene.ship_select.launch_button.pressed.emit()
	await process_frame
	await process_frame
	check(current_scene.name == "Run", "menu button and Launch enter Run")
	check(current_scene.start_picker != null and current_scene.state.paused, "the run opens with the starting-upgrade choice, paused (2026-10-23)")
	current_scene.start_picker._pick(0)
	check(not current_scene.state.paused and current_scene.state.start_upgrade != "", "a pick starts the run with it")
	current_scene.state.score = 9999
	root.get_node("App").allow_skip_record = true # test/trial option, off in the event build
	current_scene.state.finish()
	result_button(current_scene,"기록 없이 다시 출격").pressed.emit()
	await process_frame
	await process_frame
	check(current_scene.name == "Run" and current_scene.state.score == 0 and current_scene.state.level == 1, "retry button reloads a clean Run")
	current_scene.state.finish()
	result_button(current_scene,"기록 없이 메인 메뉴").pressed.emit()
	await process_frame
	await process_frame
	check(current_scene.name == "MainMenu", "result button returns to menu")
	print("PHASE1_CHECKS: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
