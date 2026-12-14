extends RefCounted
## Local 협동 match with ally bots on one shared multi-pilot RunState (MASTER_PLAN_V2 P12-01/02
## [MP-NO-DUPLICATE-SHIP, MP-SCORE-SEPARATE, MP-COOP-SCALING, MP-COOP-BOTS]).
##
## Pilot 0 is the human player (or a headless Autopilot in tests when `with_human` is false);
## Pilots 1..N-1 are wingman bots driven through `PilotState.input_*` before each `advance_frame`.
## Rules and defaults: scripts/mp/coop_rules.gd, scripts/mp/versus_rules.gd (BOT_LEVELS),
## and docs/ai/VERSUS_COOP_D7_20261213.md.

const CoopRules = preload("res://scripts/mp/coop_rules.gd")
const VersusRules = preload("res://scripts/mp/versus_rules.gd")
const Autopilot = preload("res://scripts/sim/autopilot.gd")
const Ships = preload("res://scripts/core/ships.gd")
const ShipKits = preload("res://scripts/core/ship_kits.gd")

const PILOT_COUNTS := [2, 3, 4]
const BOT_LEVEL_ORDER := VersusRules.BOT_LEVEL_ORDER
const SPECIAL_ORDER := Autopilot.SPECIAL_ORDER
const HAZARD_LISTS := Autopilot.HAZARD_LISTS

const KEEP_AWAY := 185.0
const BOSS_KEEP_AWAY := 350.0
const SHOT_SIDESTEP := 130.0
const SHOT_DASH := 55.0
const LOOKAHEAD := 0.75
const PASS_MARGIN := 34.0
const HAZARD_MARGIN := 45.0
const HAZARD_DEFAULT_RADIUS := 60.0
const GEM_REACH := 260.0
const CHEST_REACH := 460.0
const ULT_CROWD := 6
const STICKY := 1.6
const ALLY_SPREAD := 85.0
const REVIVE_PRIORITY_PULL := 3.4

var state: RefCounted = null
var pilot_count := 2
var bot_level := "normal"
var match_seed := 1
var human_index := 0
var rngs: Array[RandomNumberGenerator] = []
var last_targets: Array[int] = []
var bot_dashes := 0
var bot_ults := 0
var bot_picks := 0
var bot_votes := 0

static func create(run_state: RefCounted, count: int, human_ship: String, seed_value: int,
		level: String = "normal", with_human: bool = true) -> RefCounted:
	var m = load("res://scripts/mp/coop_match.gd").new()
	m.state = run_state
	m.pilot_count = clampi(count, 2, CoopRules.MAX_PILOTS)
	m.bot_level = level if VersusRules.BOT_LEVELS.has(level) else "normal"
	m.match_seed = seed_value
	m.human_index = 0 if with_human else -1
	var picker := RandomNumberGenerator.new()
	picker.seed = seed_value * 19 + 7
	var free_ships: Array = Ships.ids().filter(func(id: String) -> bool: return id != human_ship)
	var ship_list: Array = [human_ship]
	var names: Array = ["나" if with_human else "봇 0"]
	for i in range(1, m.pilot_count):
		if free_ships.is_empty(): break
		var picked := String(free_ships.pop_at(picker.randi_range(0, free_ships.size() - 1)))
		ship_list.append(picked)
		names.append("아군 봇 %d" % i if with_human else "봇 %d" % i)
	m.pilot_count = ship_list.size()
	run_state.setup_coop(ship_list, names, m.human_index)
	for i in m.pilot_count:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value * 29 + i * 103 + 11
		m.rngs.append(rng)
		m.last_targets.append(-1)
	return m

## Drives bot card drafts, bot special votes, and wingman steering before `state.advance_frame`.
func step(_dt: float) -> void:
	if state == null or state.over or state.dying: return
	if not state.coop_draft.is_empty():
		_answer_bot_drafts()
	if state.special_draw and not state.cards.is_empty():
		cast_bot_votes()
	if state.paused or not state.cards.is_empty(): return
	var level_cfg: Dictionary = VersusRules.BOT_LEVELS.get(bot_level, VersusRules.BOT_LEVELS["normal"])
	var lazy: float = float(level_cfg.get("lazy", 0.0))
	for i in range(1, state.pilots.size()):
		if i == human_index: continue
		var p: RefCounted = state.pilots[i]
		if not bool(p.is_alive()):
			p.input_move = Vector2.ZERO
			p.input_firing = false
			continue
		_steer_pilot(p, lazy)

func _answer_bot_drafts() -> void:
	if state.coop_draft.is_empty(): return
	var picks: Array = state.coop_draft.get("picks", [])
	for i in picks.size():
		if i == human_index: continue
		if int(picks[i]) >= 0: continue
		var idx := _choose_bot_card(i)
		if idx >= 0 and state.pick_coop_card(i, idx):
			bot_picks += 1
		if state.coop_draft.is_empty(): break

func _choose_bot_card(pilot_index: int) -> int:
	if state.coop_draft.is_empty(): return -1
	var offers: Array = state.coop_draft.get("offers", [])
	if pilot_index < 0 or pilot_index >= offers.size(): return -1
	var offer: Array = offers[pilot_index]
	var p: RefCounted = state.pilots[pilot_index]
	var open: Array[int] = []
	for i in offer.size():
		var card: Dictionary = offer[i]
		if bool(card.get("destroyed", false)): continue
		if int(p.owned.get(card.id, 0)) < int(card.get("cap", 1)): open.append(i)
	if open.is_empty(): return 0 if not offer.is_empty() else -1
	var rng: RandomNumberGenerator = rngs[pilot_index]
	var level_cfg: Dictionary = VersusRules.BOT_LEVELS.get(bot_level, VersusRules.BOT_LEVELS["normal"])
	var policy := String(level_cfg.get("policy", "value"))
	if policy == "random":
		return open[rng.randi_range(0, open.size() - 1)]
	# Value policy: prefer higher tier, then attack/rate/crit/shield/hp cards.
	var best_idx := open[0]
	var best_score := -INF
	for idx: int in open:
		var card: Dictionary = offer[idx]
		var score := float(int(card.get("tier", 0))) * 10.0 + float(card.get("value", 0.0)) * 0.02
		var eff := String(card.get("effect", ""))
		if eff in ["damage", "rate", "shots", "crit", "crit_dmg", "combo_atk", "score_rate"]: score += 6.0
		elif eff in ["shield", "hp", "regen", "shield_regen", "revive"]: score += 3.5
		if score > best_score:
			best_score = score
			best_idx = idx
	return best_idx

## Casts ballots for every bot that has not voted yet on the active special draw.
func cast_bot_votes() -> void:
	if state == null or not state.special_draw or state.cards.is_empty(): return
	if state.coop_special_ballots.size() != state.pilots.size():
		state.coop_special_ballots = []
		for _i in state.pilots.size(): state.coop_special_ballots.append(-1)
	for i in state.pilots.size():
		if i == human_index: continue
		if int(state.coop_special_ballots[i]) >= 0: continue
		var idx := _choose_bot_special(i)
		if idx >= 0:
			state.cast_coop_special_vote(i, idx)
			bot_votes += 1
			if not state.special_draw: break

## Casts bot ballots (if pending) and then the human's ballot, resolving the special vote immediately.
func human_vote_special(option_index: int) -> int:
	if state == null or not state.special_draw or human_index < 0: return -1
	if option_index < 0 or option_index >= state.cards.size(): return -1
	if not _special_takeable(option_index): return -1
	cast_bot_votes()
	if not state.special_draw: return -1
	return state.cast_coop_special_vote(human_index, option_index)

func _special_takeable(index: int) -> bool:
	if index < 0 or index >= state.cards.size(): return false
	var card: Dictionary = state.cards[index]
	if bool(card.get("destroyed", false)): return false
	return int(state.owned.get(card.id, 0)) < int(card.get("cap", 1))

func _choose_bot_special(pilot_index: int) -> int:
	var open: Array[int] = []
	for i in state.cards.size():
		if _special_takeable(i): open.append(i)
	if open.is_empty(): return -1
	var rng: RandomNumberGenerator = rngs[pilot_index]
	if bot_level == "easy":
		return open[rng.randi_range(0, open.size() - 1)]
	for effect: String in SPECIAL_ORDER:
		for i: int in open:
			if String(state.cards[i].get("effect", "")) == effect: return i
	return open[0]

func _steer_pilot(p: RefCounted, lazy: float) -> void:
	var idx := int(p.index)
	var pos := Vector2(p.pos)
	var rng: RandomNumberGenerator = rngs[idx]
	var downed_target := _nearest_downed_ally(idx, pos)
	var reviving := downed_target != null
	var mv := _movement_for(p, downed_target)
	var skip_chance := lazy * 0.4 if reviving else lazy
	if skip_chance > 0.0 and rng.randf() < skip_chance: mv = Vector2.ZERO
	var aim := _target_for(idx, pos)
	p.input_move = mv
	p.input_mouse = aim
	p.input_firing = true
	if _shot_close(pos, SHOT_DASH) and float(p.stamina) >= float(state.CELL) and float(p.dash_time) <= 0.0:
		p.input_dash = true
		bot_dashes += 1
	if bool(p.ult_ready()) and (state.enemies.size() > ULT_CROWD or state.BossFlow.fighting(state)):
		p.input_ult = true
		bot_ults += 1

func _nearest_downed_ally(self_index: int, pos: Vector2) -> RefCounted:
	var best: RefCounted = null
	var best_score := INF
	for other: RefCounted in state.pilots:
		if int(other.index) == self_index or not bool(other.downed): continue
		var d := pos.distance_to(Vector2(other.pos))
		# Prioritize rescuing the human player first when multiple pilots are downed.
		var weight := 0.35 if bool(other.human) else 1.0
		var score := d * weight
		if score < best_score:
			best_score = score
			best = other
	return best

func _movement_for(p: RefCounted, downed_ally: RefCounted) -> Vector2:
	var pos := Vector2(p.pos)
	var push := Vector2.ZERO
	var threat := false
	var kit: Dictionary = ShipKits.weapon(String(p.ship_id))
	var keep := 135.0 if float(kit.get("life", 0.0)) > 0.0 else KEEP_AWAY
	var boss_extra := (BOSS_KEEP_AWAY - KEEP_AWAY) * (0.5 if keep < KEEP_AWAY else 1.0)
	for e: Dictionary in state.enemies:
		if float(e.hp) <= 0.0: continue
		var d := pos - Vector2(e.pos)
		var dist := d.length()
		var r := keep + float(e.radius) + (boss_extra if int(e.kind) in [13, 14] else 0.0)
		if dist < r and dist > 0.01:
			var w := 1.1 if downed_ally != null else 2.0
			push += d / dist * (r - dist) / r * w
			threat = true
	for b: Dictionary in state.hostile:
		var d := pos - Vector2(b.pos)
		var dist := d.length()
		var v := Vector2(b.get("velocity", Vector2.ZERO))
		if v.length_squared() > 1.0:
			var t := clampf(d.dot(v) / v.length_squared(), 0.0, LOOKAHEAD)
			var miss := d - v * t
			var reach := float(b.get("radius", 5.0)) + PASS_MARGIN
			if miss.length() < reach and d.dot(v) > 0.0:
				var away := miss.normalized() if miss.length() > 0.5 else v.orthogonal().normalized()
				push += away * (1.0 - t / LOOKAHEAD) * 3.5
				threat = true
				continue
		if dist < SHOT_SIDESTEP and dist > 0.01:
			var side := v.orthogonal().normalized() if v.length_squared() > 1.0 else d.orthogonal().normalized()
			if side.dot(d) < 0.0: side = -side
			push += (side * 1.5 + d / dist) * (SHOT_SIDESTEP - dist) / SHOT_SIDESTEP * 3.0
			threat = true
	for list_name: String in HAZARD_LISTS:
		for h: Variant in state.get(list_name):
			if not (h is Dictionary) or not h.has("pos") or h.has("shot") or h.has("ally"): continue
			var d := pos - Vector2(h.pos)
			var dist := d.length()
			var r := float(h.get("radius", HAZARD_DEFAULT_RADIUS)) + HAZARD_MARGIN
			if dist < r:
				push += (d / dist if dist > 0.01 else Vector2.UP) * (r - dist) / r * 2.5
				threat = true
	if downed_ally != null:
		var goal := Vector2(downed_ally.pos)
		var dist := pos.distance_to(goal)
		if dist > float(state.COOP_REVIVE_RADIUS) * 0.45:
			push += pos.direction_to(goal) * REVIVE_PRIORITY_PULL
		elif not threat:
			return Vector2.ZERO
	else:
		# Gentle spacing from alive teammates so ships do not overlap awkwardly.
		for other: RefCounted in state.pilots:
			if int(other.index) == int(p.index) or not bool(other.is_alive()): continue
			var d := pos - Vector2(other.pos)
			var dist := d.length()
			if dist < ALLY_SPREAD and dist > 0.01:
				push += d / dist * (ALLY_SPREAD - dist) / ALLY_SPREAD * 1.1
		var centre: Vector2 = state.field.get_center()
		push += (centre - pos) / 420.0
		if not threat:
			var pickup := _pickup_for(pos)
			if pickup != Vector2.INF: push += pos.direction_to(pickup) * 0.9
	return push.normalized() if push.length() > 0.05 else Vector2.ZERO

func _pickup_for(pos: Vector2) -> Vector2:
	var best := Vector2.INF
	var bd := CHEST_REACH * CHEST_REACH
	for c: Dictionary in state.chests:
		if not c.has("pos"): continue
		var dd := pos.distance_squared_to(Vector2(c.pos))
		if dd < bd: bd = dd; best = Vector2(c.pos)
	if best != Vector2.INF: return best
	bd = GEM_REACH * GEM_REACH
	for g: Dictionary in state.gems:
		var dd := pos.distance_squared_to(Vector2(g.pos))
		if dd < bd: bd = dd; best = Vector2(g.pos)
	return best

func _target_for(pilot_index: int, pos: Vector2) -> Vector2:
	var best: Vector2 = state.field.get_center() + Vector2(0, -180.0)
	var best_id := -1
	var bd := INF
	var kept: Dictionary = {}
	var prev_id: int = last_targets[pilot_index]
	for e: Dictionary in state.enemies:
		if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)): continue
		var dd := pos.distance_squared_to(Vector2(e.pos))
		if dd < bd: bd = dd; best = Vector2(e.pos); best_id = int(e.id)
		if int(e.id) == prev_id: kept = e
	if not kept.is_empty() and pos.distance_squared_to(Vector2(kept.pos)) <= bd * STICKY * STICKY:
		return Vector2(kept.pos)
	last_targets[pilot_index] = best_id
	return best

func _shot_close(pos: Vector2, reach: float) -> bool:
	for b: Dictionary in state.hostile:
		if pos.distance_to(Vector2(b.pos)) < reach: return true
	return false

## Runs a full all-bot co-op match headlessly for tests (drives Pilot 0 with Autopilot too).
func run_headless(max_steps: int = 3600, dt: float = 1.0 / 60.0) -> void:
	var lead := Autopilot.new(match_seed + 5, "value")
	for _i in max_steps:
		if state.over: break
		step(dt)
		if not state.cards.is_empty():
			if state.special_draw:
				cast_bot_votes()
				if state.special_draw:
					state.cast_coop_special_vote(0, _choose_bot_special(0))
			elif not state.coop_draft.is_empty():
				if int(state.coop_draft.picks[0]) < 0:
					state.pick_coop_card(0, _choose_bot_card(0))
			else:
				lead.choose(state)
			state.advance_frame(dt, Vector2.ZERO, Vector2(640, 100), false)
			continue
		if state.pilot0_downed:
			state.advance_frame(dt, Vector2.ZERO, Vector2(640, 100), false)
		else:
			lead.step(state, dt)
