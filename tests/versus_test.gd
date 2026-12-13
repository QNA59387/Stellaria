extends SceneTree
## 대결 against bots (MASTER_PLAN_V2 P11-01..03, D7 defaults in scripts/mp/versus_rules.gd): the modes and teams, no 점수 배율
## special in versus (single player keeps it), the sabotage card in place of a level-up card, each sabotage effect and its time,
## who a sabotage hits, separate scores, standings and team sums, ties, the end by the time limit and by everyone out, the
## bots following the human's game clock, and a whole short bot match. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Match = preload("res://scripts/mp/versus_match.gd")
const Rules = preload("res://scripts/mp/versus_rules.gd")
const Sabotage = preload("res://scripts/mp/sabotage.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")

func catalog() -> Dictionary: return root.get_node("App").source_catalog

func fresh(mode: String = "", seed: int = 5) -> RefCounted:
	var s := State.new()
	s.setup(catalog(), seed)
	s.difficulty_id = "normal"
	s.apply_ship("orion")
	s.match_mode = mode
	return s

func has_effect(cards: Array, effect: String) -> bool:
	return cards.any(func(c: Dictionary) -> bool: return String(c.effect) == effect)

func level_draw(s: RefCounted) -> void:
	s.cards = s.draw_cards(s.available_cards(), 3)

func verify() -> void:
	# --- modes and teams -------------------------------------------------------------------------------------------------
	check(Rules.player_count("1v1") == 2 and Rules.player_count("1v1v1") == 3 and Rules.player_count("1v1v1v1") == 4 and Rules.player_count("2v2") == 4, "player counts per mode")
	check(Rules.teams("2v2") == [0, 0, 1, 1], "2v2 pairs players 0+1 against 2+3")
	for mode: String in Rules.MODE_ORDER:
		var m = Match.create(catalog(), mode, "orion", "normal", 3, "normal", fresh("versus"))
		var ships: Array = m.players.map(func(p: Dictionary) -> String: return String(p.ship))
		var unique := {}
		for id: String in ships: unique[id] = true
		check(unique.size() == ships.size(), "%s: no two players fly the same ship (%s)" % [mode, ", ".join(ships)])
		check(bool(m.players[0].human) and m.players[0].pilot == null, "%s: player 0 is the human, not a bot" % mode)
		check(m.players.slice(1).all(func(p: Dictionary) -> bool: return p.pilot != null and not bool(p.human)), "%s: the rest are bots" % mode)
		check(m.players.all(func(p: Dictionary) -> bool: return String(p.state.match_mode) == "versus"), "%s: every field is a versus field" % mode)
	var same_seed = Match.create(catalog(), "1v1", "orion", "hard", 42, "hard", null)
	check(String(same_seed.players[0].state.difficulty_id) == "hard" and String(same_seed.players[1].state.difficulty_id) == "hard", "every field plays the match's difficulty")
	check(int(same_seed.players[0].state.rng.seed) == int(same_seed.players[1].state.rng.seed), "every field starts from the same seed")

	# --- no 점수 배율 special in versus ----------------------------------------------------------------------------------------
	check(has_effect(fresh("").available_special_cards(), "special_score"), "single player still offers the 점수 배율 special")
	check(not has_effect(fresh("versus").available_special_cards(), "special_score"), "versus never offers the 점수 배율 special")
	var chest := fresh("versus")
	var never := true
	for i in 40:
		chest.cards.clear(); chest.special_draw = false; chest.chest_choices = false
		chest.owned.erase("special_score")
		if chest._open_special_chest() and has_effect(chest.cards, "special_score"): never = false
	check(never, "40 versus special chests: none deals the 점수 배율 special")

	# --- the sabotage card replaces a level-up card -------------------------------------------------------------------------
	var single := fresh("")
	level_draw(single)
	check(not single.can_sabotage() and not single.take_sabotage("swarm"), "no sabotage card outside versus")
	var vs := fresh("versus")
	level_draw(vs)
	var owned_before: int = vs.owned.values().reduce(func(a, b): return a + int(b), 0)
	check(vs.can_sabotage(), "a versus level-up draw can take the sabotage card")
	check(not vs.take_sabotage("nonsense"), "an unknown sabotage id is refused")
	check(vs.take_sabotage("jam") and vs.cards.is_empty(), "taking it closes the draw")
	check(vs.sabotage_sent == ["jam"], "and queues the card for the match")
	check(vs.owned.values().reduce(func(a, b): return a + int(b), 0) == owned_before, "no level-up card was taken with it")
	vs.special_draw = true
	vs.cards.clear()
	vs.cards.append({"id": "x"})
	check(not vs.can_sabotage(), "special draws have no sabotage card")
	vs.special_draw = false; vs.perk_draw = true
	check(not vs.can_sabotage(), "perk draws have no sabotage card")
	vs.perk_draw = false; vs.cards.clear()
	var offers := {}
	var offerer := fresh("versus")
	for lv in range(1, 12):
		offerer.level = lv
		offers[Sabotage.offer(offerer)] = true
	check(offers.size() == Sabotage.ORDER.size(), "the offered sabotage card varies over levels (%d kinds)" % offers.size())

	# --- each effect ----------------------------------------------------------------------------------------------------
	var hit := fresh("versus")
	var rate0: float = hit.rate_scale()
	var speed0: float = hit.speed_scale()
	Sabotage.apply(hit, "jam", 1)
	check(is_equal_approx(hit.rate_scale(), rate0 * Sabotage.JAM_RATE), "사격 방해: attack speed x0.75")
	Sabotage.apply(hit, "thruster", 1)
	check(is_equal_approx(hit.speed_scale(), speed0 * Sabotage.THRUSTER_SPEED), "추진기 고장: move speed x0.7")
	Sabotage.apply(hit, "swarm", 1)
	check(is_equal_approx(Sabotage.spawn_gap_scale(hit), Sabotage.SWARM_GAP), "운석 폭주: spawn gap x0.6")
	Sabotage.apply(hit, "haste", 1)
	var rock: Dictionary = hit.spawn_enemy(Vector2(300, 300), 0)
	check(is_equal_approx(Sabotage.time_scale(hit, rock), Sabotage.HASTE_TIME), "가속 교란: meteors' own time x1.3")
	check(hit.sabotage.size() == Sabotage.MAX_ACTIVE, "at most three effects at once (%d)" % hit.sabotage.size())
	check(not Sabotage.active(hit, "thruster") and Sabotage.active(hit, "jam"), "the fourth pushed out the one closest to running out (추진기 고장, 8 s)")
	var refresh := fresh("versus")
	Sabotage.apply(refresh, "jam", 1)
	refresh.elapsed += 6.0
	Sabotage.apply(refresh, "jam", 2)
	check(refresh.sabotage.size() == 1 and is_equal_approx(Sabotage.time_left(refresh, "jam"), 10.0), "the same card again refreshes its time, no stacking")
	refresh.elapsed += 10.5
	Sabotage.step(refresh)
	check(refresh.sabotage.is_empty() and is_equal_approx(refresh.rate_scale(), fresh("versus").rate_scale()), "it runs out and the speed comes back")
	var elites := fresh("versus")
	var before: int = elites.enemies.size()
	Sabotage.apply(elites, "elite", 1)
	var new_elites: Array = elites.enemies.filter(func(e: Dictionary) -> bool: return String(e.get("elite", "")) != "")
	check(elites.enemies.size() == before + Sabotage.ELITE_COUNT and new_elites.size() == Sabotage.ELITE_COUNT, "정예 투하: two elite meteors arrive")

	# --- targets, scores and standings ------------------------------------------------------------------------------------
	var ffa = Match.create(catalog(), "1v1v1v1", "orion", "normal", 9, "normal", null)
	ffa.players[1].state.score = 500
	ffa.players[2].state.score = 900
	ffa.players[3].state.score = 100
	check(ffa.sabotage_targets(0) == [2], "free-for-all: sabotage hits the leader among the others")
	check(ffa.sabotage_targets(2) == [1], "the leader's own card hits the next best")
	ffa.players[2].state.over = true
	check(ffa.sabotage_targets(0) == [1], "a player who is out is not a target")
	var duo = Match.create(catalog(), "2v2", "orion", "normal", 9, "normal", null)
	duo.players[0].state.score = 1000; duo.players[1].state.score = 200
	duo.players[2].state.score = 700; duo.players[3].state.score = 700
	var rows: Array = duo.standings()
	check(int(rows[0].team) == 1 and int(rows[0].score) == 1400 and int(rows[1].score) == 1200, "2v2: a team's score is its players' sum")
	check(duo.sabotage_targets(0) == [2, 3], "2v2: sabotage hits both opponents")
	duo.players[0].state.sabotage_sent.append("jam")
	duo._deliver()
	check(Sabotage.active(duo.players[2].state, "jam") and Sabotage.active(duo.players[3].state, "jam") and not Sabotage.active(duo.players[1].state, "jam"), "delivered to the opponents only, never a teammate")
	check(duo.sabotage_log.size() == 1 and int(duo.sabotage_log[0].from) == 0, "and logged")
	duo.players[0].state.score = 1200
	duo.players[1].state.score = 200
	var tie: Dictionary = duo.result()
	check(int(tie.winner) == -1 and int(tie.standings[0].rank) == 1 and int(tie.standings[1].rank) == 1, "equal team scores: a draw, both first")
	var solo := fresh("versus")
	solo.add_score(100)
	check(solo.score == 100, "each field scores on its own")

	# --- end of the match ---------------------------------------------------------------------------------------------------
	var timed = Match.create(catalog(), "1v1", "orion", "normal", 4, "normal", null)
	timed.rules.time_limit = 3.0
	timed.run_to_end()
	check(timed.over and String(timed.end_reason) == "time", "the time limit ends the match (%s)" % timed.end_reason)
	check(timed.players.all(func(p: Dictionary) -> bool: return absf(float(p.state.elapsed) - 3.0) < 0.1 or bool(p.state.over)), "every bot reached the limit")
	var bonus = Match.create(catalog(), "1v1", "orion", "normal", 4, "normal", null)
	bonus.rules.time_limit = 3.0
	bonus.players[1].state.over = true
	bonus.clock = 3.0
	var before_bonus: Array = [int(bonus.players[0].state.score), int(bonus.players[1].state.score)]
	bonus._check_end()
	check(int(bonus.players[0].state.score) == before_bonus[0] + 30 and int(bonus.players[1].state.score) == before_bonus[1], "at the bell those still flying get the 10-a-second survival bonus, the fallen do not again")
	var outs = Match.create(catalog(), "1v1", "orion", "normal", 4, "normal", null)
	for p: Dictionary in outs.players: p.state.over = true
	outs.advance(0.016)
	check(outs.over and String(outs.end_reason) == "all_out", "everyone out ends it early")

	# --- the bots follow the human's clock ----------------------------------------------------------------------------------
	var me := fresh("versus", 11)
	var follow = Match.create(catalog(), "1v1v1", "orion", "normal", 11, "normal", me)
	follow.rules.bot_budget_ms = 200.0
	me.elapsed = 2.0
	follow.advance(1.0 / 60.0)
	check(is_equal_approx(follow.clock, 2.0), "the match clock is the human's game time")
	check(follow.players.slice(1).all(func(p: Dictionary) -> bool: return float(p.state.elapsed) >= 2.0 - 0.0001), "the bots caught up with it")
	var held: float = follow.players[1].state.elapsed
	follow.advance(1.0 / 60.0)
	check(is_equal_approx(float(follow.players[1].state.elapsed), held), "while the human's game holds, the bots hold")
	me.over = true
	follow.speed = 8.0
	follow.advance(0.5)
	check(follow.clock > 2.0 + 3.9, "once the human is out the clock runs by itself, faster when watching (%.2f)" % follow.clock)
	check(follow.progress.size() == 3, "the board has a row per player")
	var row: Dictionary = follow.summary(follow.players[1])
	check(row.has_all(["score", "level", "hp", "time", "boss_stage", "out"]), "a board row carries score, level, health, time, boss stage")

	# --- a whole short bot match --------------------------------------------------------------------------------------------
	var full = Match.create(catalog(), "2v2", "titan", "normal", 21, "hard", null)
	full.rules.time_limit = 90.0
	var t0 := Time.get_ticks_msec()
	full.run_to_end()
	var res: Dictionary = full.result()
	check(full.over, "a 90 s four-bot match ends")
	check(full.players.all(func(p: Dictionary) -> bool: return int(p.state.score) > 0), "every bot scored (%s)" % ", ".join(full.players.map(func(p: Dictionary) -> String: return str(p.state.score))))
	check(res.standings.size() == 2, "two teams in the standings")
	print("VERSUS match 2v2 90 s: %s in %d ms, sabotage played %d" % [", ".join(res.standings.map(func(r: Dictionary) -> String: return "team %d %d" % [r.team, r.score])), Time.get_ticks_msec() - t0, full.sabotage_log.size()])

	print("VERSUS_TEST checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
