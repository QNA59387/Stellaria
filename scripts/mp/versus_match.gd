extends RefCounted
## A local 대결 match against bots (MASTER_PLAN_V2 P11-02 [MP-VS-MODES, MP-VS-SCORE-DECIDES, MP-SCORE-SEPARATE,
## MP-VS-NO-SCORE-MULT, MP-BOT-VERSUS], with P11-03's sabotage and progress board).
##
## Parallel fields (plan A4): every player has their own RunState, all started with the same seed and difficulty. Nothing of a
## field crosses to another except the progress summary and the sabotage cards, the same two things the planned room server
## will relay, so the online version can replace the bots with remote players without changing this flow.
##
## Local timing (Claude default): the bots follow the human player's game clock, so a pause, a card choice or the pause panel
## holds the whole match. Once the human is out the match clock runs by itself, faster when `speed` is raised (watching).
## Rules: scripts/mp/versus_rules.gd.

const Rules = preload("res://scripts/mp/versus_rules.gd")
const Sabotage = preload("res://scripts/mp/sabotage.gd")
const Autopilot = preload("res://scripts/sim/autopilot.gd")
const Ships = preload("res://scripts/core/ships.gd")

var mode := "1v1"
var difficulty := "normal"
var match_seed := 1
var bot_level := "normal"
var rules := Rules.DEFAULTS.duplicate()
## Each: {index, name, ship, team, human, state, pilot (Autopilot or null), rng}
var players: Array = []
var clock := 0.0
var speed := 1.0
var over := false
var continued_solo := false
## "elimination" (last surviving team), "all_out" (every player out), or "time" (optional timed preset).
var end_reason := ""
## The board as last relayed (rules.progress_every): one entry per player, see summary().
var progress: Array = []
var _progress_clock := 0.0
## Every sabotage card played: {at, from, to: [player indices], id}
var sabotage_log: Array = []

## A match of `mode` for the human's ship. `human_state` is the human's own RunState (the run screen steps it); null makes
## player 0 a bot as well (tests, a whole match headless). Bot ships differ from each other and from the human's.
static func create(catalog: Dictionary, match_mode: String, human_ship: String, match_difficulty: String, seed_value: int,
		level: String = "normal", human_state: RefCounted = null) -> RefCounted:
	var m = load("res://scripts/mp/versus_match.gd").new()
	m.mode = match_mode if Rules.MODES.has(match_mode) else "1v1"
	m.difficulty = match_difficulty
	m.match_seed = seed_value
	m.bot_level = level if Rules.BOT_LEVELS.has(level) else "normal"
	var picker := RandomNumberGenerator.new()
	picker.seed = seed_value * 13 + 1
	var free_ships: Array = Ships.ids().filter(func(id: String) -> bool: return id != human_ship)
	var teams: Array = Rules.teams(m.mode)
	for i in teams.size():
		var ship := human_ship
		if i > 0:
			ship = String(free_ships.pop_at(picker.randi_range(0, free_ships.size() - 1)))
		var p := {"index": i, "team": int(teams[i]), "ship": ship, "human": i == 0 and human_state != null, "pilot": null}
		p.name = "나" if bool(p.human) else "봇 %d" % i
		if bool(p.human):
			p.state = human_state
		else:
			p.state = Autopilot.new_run(catalog, ship, m.difficulty, seed_value)
			var level_rules: Dictionary = Rules.BOT_LEVELS[m.bot_level]
			var pilot = Autopilot.new(seed_value + i * 101, String(level_rules.policy))
			pilot.lazy = float(level_rules.lazy)
			p.pilot = pilot
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value * 17 + i
			p.rng = rng
		p.state.match_mode = "versus"
		p.state.sabotage_salt = i
		m.players.append(p)
	m._refresh_progress()
	return m

func human() -> Dictionary:
	for p: Dictionary in players:
		if bool(p.human): return p
	return {}

func human_out() -> bool:
	var h := human()
	return h.is_empty() or bool(h.state.over)

## One frame of the screen (or of a test). Steps the bots up to the match clock within the frame's time budget.
func advance(dt: float) -> void:
	if over: return
	var h := human()
	if not h.is_empty() and not bool(h.state.over):
		clock = float(h.state.elapsed) # the human's game time leads (it stands still while their game is held)
	else:
		clock += dt * speed
	var tlim := float(rules.time_limit)
	if tlim > 0.0: clock = minf(clock, tlim)
	var deadline := Time.get_ticks_usec() + int(float(rules.bot_budget_ms) * 1000.0 * maxf(1.0, speed if human_out() else 1.0))
	var moved := true
	while moved and Time.get_ticks_usec() < deadline:
		moved = false
		for p: Dictionary in players:
			if p.pilot == null or bool(p.state.over): continue
			if float(p.state.elapsed) >= clock: continue
			_bot_step(p)
			moved = true
	_deliver()
	_progress_clock -= dt
	if _progress_clock <= 0.0:
		_progress_clock = float(rules.progress_every)
		_refresh_progress()
	_check_end()

## Plays a whole match with no human (tests): every player is a bot.
func run_to_end(max_frames: int = 400000) -> void:
	var frames := 0
	speed = 1.0
	while not over and frames < max_frames:
		var tlim := float(rules.time_limit)
		clock = minf(clock + float(rules.bot_dt), tlim) if tlim > 0.0 else (clock + float(rules.bot_dt))
		for p: Dictionary in players:
			var guard := 0
			while p.pilot != null and not bool(p.state.over) and float(p.state.elapsed) < clock and guard < 8:
				_bot_step(p)
				guard += 1
		_deliver()
		frames += 1
		if frames % 15 == 0: _refresh_progress()
		_check_end()
	_refresh_progress()

func _bot_step(p: Dictionary) -> void:
	var s: RefCounted = p.state
	if s.can_sabotage() and p.rng.randf() < float(Rules.BOT_LEVELS[bot_level].sabotage):
		s.take_sabotage(Sabotage.offer(s))
		return
	p.pilot.step(s, float(rules.bot_dt))

## Lands every sabotage card taken since the last frame.
func _deliver() -> void:
	for p: Dictionary in players:
		var sent: Array = p.state.sabotage_sent
		if sent.is_empty(): continue
		var cards := sent.duplicate()
		sent.clear()
		for id: String in cards:
			var targets := sabotage_targets(int(p.index))
			for t: int in targets: Sabotage.apply(players[t].state, id, int(p.index))
			sabotage_log.append({"at": clock, "from": int(p.index), "to": targets, "id": id})

## Who a sabotage card from `from` hits (Claude default): every player still in of the opposing team that has the highest score
## (in 1v1v1 / 1v1v1v1 each player is a team, so the leader among the others; in 2v2 both opponents).
func sabotage_targets(from: int) -> Array:
	var own := int(players[from].team)
	var best_team := -1
	var best_score := -1
	for row: Dictionary in standings():
		if int(row.team) == own: continue
		var alive := false
		for i: int in row.players:
			if not bool(players[i].state.over): alive = true
		if not alive: continue
		if int(row.score) > best_score:
			best_score = int(row.score)
			best_team = int(row.team)
	var targets := []
	if best_team < 0: return targets
	for p: Dictionary in players:
		if int(p.team) == best_team and not bool(p.state.over): targets.append(int(p.index))
	return targets

func _check_end() -> void:
	if over: return
	var alive_teams := {}
	for p: Dictionary in players:
		if not bool(p.state.over): alive_teams[int(p.team)] = true
	var tlim := float(rules.time_limit)
	if alive_teams.is_empty():
		over = true
		end_reason = "all_out"
	elif tlim <= 0.0 and alive_teams.size() == 1 and players.size() >= 2:
		over = true
		end_reason = "elimination"
		for p: Dictionary in players:
			if not bool(p.state.over): p.state.add_score(int(clock) * 10)
	elif tlim > 0.0 and clock >= tlim - 0.0001:
		over = true
		end_reason = "time"
		for p: Dictionary in players:
			if not bool(p.state.over): p.state.add_score(int(clock) * 10)
	if over: _refresh_progress()

## Lets the surviving winner keep playing solo after decisive victory!
func continue_after_win() -> bool:
	var h := human()
	if not over or h.is_empty() or bool(h.state.over): return false
	continued_solo = true
	h.state.match_mode = ""
	h.state.paused = false
	return true

## What the board shows of one player (the relayed summary of plan A4: score, level, health %, time, boss stage).
func summary(p: Dictionary) -> Dictionary:
	var s: RefCounted = p.state
	var stage := 0
	if float(s.mid_boss_defeated_at) >= 0.0: stage = 1
	if bool(s.final_boss_spawned): stage = 2
	if float(s.final_boss_defeated_at) >= 0.0: stage = 3
	return {"index": int(p.index), "name": String(p.name), "ship": String(p.ship), "team": int(p.team), "human": bool(p.human),
		"score": int(s.score), "level": int(s.level), "hp": clampf(float(s.hp) / maxf(1.0, float(s.max_hp)), 0.0, 1.0),
		"time": float(s.elapsed), "boss_stage": stage, "out": bool(s.over),
		"sabotage": s.sabotage.map(func(e: Dictionary) -> String: return String(e.id))}

func _refresh_progress() -> void:
	progress = players.map(func(p: Dictionary) -> Dictionary: return summary(p))

## Teams best first: {team, score, players: [indices], rank}. Equal scores share a rank.
func standings() -> Array:
	var by_team := {}
	for p: Dictionary in players:
		var t := int(p.team)
		if not by_team.has(t): by_team[t] = {"team": t, "score": 0, "players": [], "alive": false}
		var row: Dictionary = by_team[t]
		row.players.append(int(p.index))
		if not bool(p.state.over): row.alive = true
		var value := int(p.state.score)
		row.score = int(row.score) + value if String(rules.team_score) == "sum" else maxi(int(row.score), value)
	var rows: Array = by_team.values()
	var elim := end_reason == "elimination"
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if elim and bool(a.alive) != bool(b.alive): return bool(a.alive)
		return int(a.score) > int(b.score) or (int(a.score) == int(b.score) and int(a.team) < int(b.team)))
	var rank := 0
	var last := -1
	var last_alive := false
	for i in rows.size():
		if i == 0 or int(rows[i].score) != last or (elim and bool(rows[i].alive) != last_alive): rank = i + 1
		rows[i].rank = rank
		last = int(rows[i].score)
		last_alive = bool(rows[i].alive)
	return rows

## The result once over: winning team (-1 for a draw at the top), the standings and why it ended.
func result() -> Dictionary:
	var rows := standings()
	var winner := int(rows[0].team)
	var elim := end_reason == "elimination"
	if rows.size() > 1 and int(rows[1].score) == int(rows[0].score) and (not elim or bool(rows[1].alive) == bool(rows[0].alive)): winner = -1
	return {"winner": winner, "standings": rows, "reason": end_reason, "clock": clock}

## The human's place: "win", "lose" or "draw".
func human_outcome() -> String:
	var h := human()
	if h.is_empty(): return ""
	var r := result()
	if int(r.winner) == -1:
		return "draw" if int(r.standings[0].team) == int(h.team) or int(r.standings[1].team) == int(h.team) else "lose"
	return "win" if int(r.winner) == int(h.team) else "lose"
