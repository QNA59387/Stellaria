extends SceneTree
## Local 협동 with ally bots (MASTER_PLAN_V2 P12-01/02): CoopMatch setup (distinct ships, scaling),
## live wingman combat & damage/score contribution, automatic bot rescue of downed human Pilot 0,
## co-op level-up draft auto-completion, co-op special vote resolution, and main menu -> CoopSetup ->
## Run scene + CoopHud contribution report integration. Headless.

const State = preload("res://scripts/core/run_state.gd")
const CoopMatch = preload("res://scripts/mp/coop_match.gd")
const CoopRules = preload("res://scripts/mp/coop_rules.gd")

var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("verify")

func catalog() -> Dictionary:
	return root.get_node("App").source_catalog

func fresh_state(seed_value: int = 11, ship: String = "orion") -> RefCounted:
	var s := State.new()
	s.setup(catalog(), seed_value)
	s.difficulty_id = "normal"
	s.apply_ship(ship)
	return s

func verify() -> void:
	# --- 1. CoopMatch setup: distinct ships, 2/3/4 pilots, scaling ----------------------------------------------
	for count: int in CoopMatch.PILOT_COUNTS:
		var s := fresh_state(100 + count, "orion")
		var m = CoopMatch.create(s, count, "orion", 100 + count, "normal", true)
		check(s.pilots.size() == count, "%d-pilot setup creates %d pilots" % [count, count])
		check(s.coop_pilots == count and s.match_mode == "coop", "%d-pilot sets coop_pilots and match_mode" % count)
		var unique := {}
		for p: RefCounted in s.pilots: unique[String(p.ship_id)] = true
		check(unique.size() == count, "%d-pilot enforces no duplicate ships (%d unique)" % [count, unique.size()])
		check(bool(s.pilots[0].human) and not bool(s.pilots[1].human), "%d-pilot sets pilot 0 human and wingmen bots" % count)
		check(m.pilot_count == count, "%d-pilot records pilot_count" % count)

	# --- 2. Live bot steering, firing, damage and score contribution -------------------------------------------
	var s_live := fresh_state(21, "orion")
	var m_live = CoopMatch.create(s_live, 3, "orion", 21, "hard", false)
	s_live.spawn_enemy(Vector2(640, 220), 0)
	s_live.spawn_enemy(Vector2(520, 200), 0)
	s_live.spawn_enemy(Vector2(760, 200), 0)
	m_live.run_headless(240) # 4 seconds of live 3-pilot co-op combat
	var bot_shots := int(s_live.pilots[1].shots_fired) + int(s_live.pilots[2].shots_fired)
	var bot_dmg := float(s_live.coop_tally[1].damage) + float(s_live.coop_tally[2].damage)
	check(bot_shots > 0, "wingman bots fire shots during live combat (%d)" % bot_shots)
	check(bot_dmg > 0.0, "wingman bots deal damage recorded in coop_tally (%.1f)" % bot_dmg)
	var rep: Array = s_live.coop_report()
	check(rep.size() == 3, "coop_report returns all 3 pilots (%d)" % rep.size())
	var share_sum := 0.0
	for row: Dictionary in rep: share_sum += float(row.share)
	check(absf(share_sum - 1.0) < 0.01, "coop_report damage shares sum to 1.0 (%.3f)" % share_sum)

	# --- 3. Automatic bot rescue of downed human Pilot 0 -------------------------------------------------------
	var s_rev := fresh_state(33, "orion")
	var m_rev = CoopMatch.create(s_rev, 2, "orion", 33, "hard", true)
	s_rev.spawning = false
	s_rev.enemies.clear()
	s_rev.hostile.clear()
	s_rev.player = Vector2(500, 380)
	s_rev.pilots[0].pos = s_rev.player
	s_rev.pilots[1].pos = Vector2(720, 380) # 220 px away; bot must fly over and stay inside 75 px for 2.5 s
	s_rev.shield = 0.0
	s_rev.hurt(9999.0)
	check(s_rev.pilot0_downed and bool(s_rev.pilots[0].downed), "human pilot 0 enters downed state while bot lives")
	check(not s_rev.dying and not s_rev.over, "downed human does not trigger game over while wingman lives")
	for _t in 360: # up to 6 seconds
		if not s_rev.pilot0_downed: break
		m_rev.step(1.0 / 60.0)
		s_rev.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 100), false)
	check(not s_rev.pilot0_downed and not bool(s_rev.pilots[0].downed), "ally bot flies to downed human and revives them")
	check(int(s_rev.coop_tally[1].revives) == 1, "wingman bot credited 1 revive in coop_tally (%d)" % int(s_rev.coop_tally[1].revives))
	check(s_rev.hp >= s_rev.max_hp * State.COOP_REVIVE_HP_RATIO - 0.1, "revived human returns with >= 50%% HP")

	# --- 4. Co-op level-up draft auto-completes once human picks -----------------------------------------------
	var s_draft := fresh_state(44, "orion")
	var m_draft = CoopMatch.create(s_draft, 3, "orion", 44, "normal", true)
	s_draft.xp += s_draft.next_xp + 5.0
	s_draft._check_level()
	check(not s_draft.coop_draft.is_empty() and not s_draft.cards.is_empty(), "team level-up opens co-op draft")
	m_draft.step(1.0 / 60.0) # bots pick immediately
	var waiting: Array = CoopRules.waiting(s_draft.coop_draft)
	check(waiting == [0], "bots pick automatically and wait only for human pilot 0 (%s)" % str(waiting))
	check(s_draft.choose_card(0), "human pick via choose_card(0) succeeds")
	check(s_draft.coop_draft.is_empty() and s_draft.cards.is_empty(), "human pick closes draft once bots already picked")
	check(m_draft.bot_picks >= 2, "both wingman bots recorded card picks (%d)" % m_draft.bot_picks)

	# --- 5. Co-op special draw vote resolves via CoopMatch.human_vote_special ----------------------------------
	var s_spec := fresh_state(55, "orion")
	var m_spec = CoopMatch.create(s_spec, 3, "orion", 55, "normal", true)
	check(s_spec._open_special_chest(), "special draw opens in co-op")
	m_spec.step(1.0 / 60.0)
	check(int(s_spec.coop_special_ballots[1]) >= 0 and int(s_spec.coop_special_ballots[2]) >= 0, "bots cast special ballots automatically")
	check(int(s_spec.coop_special_ballots[0]) == -1, "human ballot stays open until player votes")
	var winner: int = m_spec.human_vote_special(0)
	check(winner >= 0, "human_vote_special resolves the team vote (%d)" % winner)
	check(s_spec.special_picks == 1, "one of three special picks consumed (%d picked)" % s_spec.special_picks)

	# --- 6. Menu -> CoopSetup -> Run scene + CoopHud integration -----------------------------------------------
	var app := root.get_node("App")
	app.versus = {}
	app.coop = {}
	var menu: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.open_coop()
	await process_frame
	check(menu.coop_setup != null, "main menu open_coop() opens CoopSetup")
	if menu.coop_setup != null:
		menu.coop_setup.pilot_count = 3
		menu.coop_setup.bot_level = "hard"
		menu.coop_setup.confirmed.emit(3, "hard")
	await process_frame
	await process_frame
	check(int(app.coop.get("pilots", 0)) == 3 and String(app.coop.get("bot_level", "")) == "hard", "CoopSetup writes App.coop config")
	check(menu.ship_select != null, "CoopSetup confirmation opens ship selection")
	menu.queue_free()
	await process_frame

	# Launch Run scene in co-op mode and verify CoopHud + World draw + contribution result screen.
	app.selected_ship = "orion"
	app.difficulty = "normal"
	app.tutorial_mode = false
	app.ask_start_upgrade = false
	var run: Node2D = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	check(run.coop_match != null and run.coop_hud != null, "Run scene creates CoopMatch and CoopHud when App.coop is set")
	check(run.state.pilots.size() == 3 and run.state.is_multi_pilot(), "Run scene initializes 3-pilot shared field")
	check(run.state.start_upgrade == "", "Co-op disables solo start upgrade for equal footing")
	for _f in 10:
		await physics_frame
	check(run.state.elapsed > 0.0, "Co-op Run scene advances physics ticks cleanly (%.3f s)" % run.state.elapsed)
	# Trigger finish and verify CoopHud takes over with contribution report (not solo ResultFlow).
	run.state.finish()
	await process_frame
	check(run.coop_hud.shown_result and run.coop_hud.result_panel != null, "CoopHud renders contribution report on finish")
	check(not run.result_prepared and run.modal_kind == "coop_result", "Co-op skips solo ResultFlow / ranking save")
	run.queue_free()
	app.coop = {}
	await process_frame

	print("COOP_MATCH_TEST checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
