extends SceneTree
## 대결 screens (P11-02/03): the menu's 대결 entry and its setup panel, the run screen started in 대결 mode (shared seed, no start
## upgrade, a board row per player), the sabotage card above an ordinary level-up draw, a death handing over to watching (no
## record), and the result at the time limit.
const Sabotage = preload("res://scripts/mp/sabotage.gd")
var checks := 0
var failures := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(what)

func _initialize() -> void: call_deferred("go")

func go() -> void:
	var App: Node = root.get_node("App")
	App.score_store_path = "user://versus_ui_test_scores.json"
	App.tutorial_mode = false
	# --- the menu ---------------------------------------------------------------------------------------------------------
	var menu: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	for i in 2: await process_frame
	menu.open_versus()
	await process_frame
	check(menu.versus_setup != null and menu.versus_setup.is_inside_tree(), "the menu's 대결 entry opens the setup panel")
	check(menu.versus_setup.mode == "1v1" and menu.versus_setup.bot_level == "normal", "it starts at 1 대 1 against 보통 bots")
	menu.versus_setup.confirmed.emit("2v2", "hard")
	await process_frame
	check(menu.versus_setup == null and menu.ship_select != null, "confirming goes on to the ship screen")
	check(App.versus == {"mode": "2v2", "bot_level": "hard"}, "and remembers the mode and the bots' level (%s)" % [App.versus])
	menu.close_ship_select()
	check(App.versus.is_empty(), "backing out of the ship screen leaves 대결")
	menu.open_versus()
	await process_frame
	menu.versus_setup.closed.emit()
	await process_frame
	check(menu.versus_setup == null and App.versus.is_empty(), "the setup panel's back button closes it")
	menu.queue_free()
	await process_frame

	# --- the run screen in 대결 mode ---------------------------------------------------------------------------------------
	App.versus = {"mode": "1v1v1", "bot_level": "normal"}
	App.selected_ship = "orion"
	App.ask_start_upgrade = true
	App.start_upgrade = ""
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	for i in 3: await process_frame
	var s: RefCounted = run.state
	check(run.versus_match != null and run.versus_hud != null, "a 대결 run builds its match and board")
	check(String(s.match_mode) == "versus", "the player's field is a 대결 field")
	check(run.start_picker == null and not App.ask_start_upgrade and String(s.start_upgrade) == "", "no start upgrade in a 대결: every pilot starts alike")
	check(run.versus_match.players.size() == 3 and run.versus_match.players[0].state == s, "three fields, the first one the player's")
	var bot_state: RefCounted = run.versus_match.players[1].state
	check(int(bot_state.rng.seed) == int(s.rng.seed), "the bots' fields share the run's seed")
	run.versus_match.rules.bot_budget_ms = 100.0
	s.spawning = false
	s.treasure_next = INF
	for i in 30:
		run._physics_process(1.0 / 60.0)
	await process_frame
	check(float(bot_state.elapsed) > 0.3, "the bots fly alongside the player (%.2f s)" % bot_state.elapsed)
	check(run.versus_hud.board_rows.get_child_count() == 3, "the board shows a row per player")
	check(String(run.versus_hud.clock_label.text).contains("적 증폭") or String(run.versus_hud.clock_label.text).contains("남은 시간"), "and the match clock / escalation")

	# --- the sabotage card over a level-up --------------------------------------------------------------------------------
	s.xp = s.next_xp
	for i in 240:
		run._physics_process(1.0 / 60.0)
		await process_frame
		if run.modal_kind == "cards": break
	check(run.modal_kind == "cards" and not s.cards.is_empty(), "a level-up opens the cards")
	run.card_age = 1.0
	run._physics_process(1.0 / 60.0)
	check(run.versus_hud.sabotage_panel.visible and run.versus_hud.sabotage_id != "", "the sabotage card shows above an ordinary level-up draw")
	check(String(run.versus_hud.sabotage_button.text).contains(Sabotage.card_name(run.versus_hud.sabotage_id)), "named on its button")
	var owned_before: int = s.owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	var picked: String = run.versus_hud.sabotage_id
	run.versus_hud._take_sabotage()
	var owned_after: int = s.owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	check(s.cards.is_empty() and run.modal_kind == "" and owned_after == owned_before, "taking it closes the draw with no card gained")
	run._physics_process(1.0 / 60.0)
	check(run.versus_match.sabotage_log.any(func(e: Dictionary) -> bool: return String(e.id) == picked and int(e.from) == 0), "and it lands on an opponent")
	check(not run.versus_hud.sabotage_panel.visible, "the card is gone with the draw")

	# --- out: watching, no record -----------------------------------------------------------------------------------------
	var store_before := FileAccess.file_exists(App.score_store_path)
	s.start_death()
	for i in 400:
		run._physics_process(1.0 / 60.0)
		if s.over: break
	await process_frame
	check(s.over and run.modal_kind == "versus_out", "a death hands the screen to the 대결 board, not the solo result (%s)" % run.modal_kind)
	check(run.versus_hud.watch_panel != null and not run.versus_match.over, "the player watches while the others fly on")
	check(run.versus_match.speed > 1.0, "watching starts fast-forwarded")
	check(FileAccess.file_exists(App.score_store_path) == store_before and not run.result_prepared, "a 대결 is not recorded")
	run.versus_hud.fast_button.pressed.emit()
	check(is_equal_approx(run.versus_match.speed, 1.0), "the fast-forward switch slows it back down")

	# --- the result -------------------------------------------------------------------------------------------------------
	run.versus_match.rules.time_limit = run.versus_match.clock + 0.05
	for i in 30:
		run._physics_process(1.0 / 60.0)
		if run.versus_match.over: break
	await process_frame
	check(run.versus_match.over and run.versus_hud.shown_result and run.versus_hud.result_panel != null, "the bell ends the match and shows the result")
	check(run.versus_hud.watch_panel == null and run.modal_kind == "versus_result", "watching closes under it")
	var outcome: String = run.versus_match.human_outcome()
	check(outcome in ["win", "lose", "draw"], "the result names the player's outcome (%s)" % outcome)
	run.queue_free()
	await process_frame

	# --- the bell while the player is still flying ------------------------------------------------------------------------
	App.versus = {"mode": "1v1", "bot_level": "easy"}
	var live: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(live)
	live.set_physics_process(false)
	for i in 3: await process_frame
	live.state.spawning = false
	live.versus_match.rules.time_limit = 0.3
	for i in 40:
		live._physics_process(1.0 / 60.0)
		if live.versus_match.over: break
	await process_frame
	check(live.versus_match.over and String(live.versus_match.end_reason) == "time", "the time limit ends a 대결 the player is still in")
	check(live.state.paused and live.versus_hud.shown_result, "the player's field stops under the result")
	check(not live.result_prepared, "still no solo result or record")
	live.queue_free()
	App.versus = {}
	await process_frame
	print("VERSUS_UI_TEST checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
