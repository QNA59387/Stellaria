extends RefCounted
## Headless autopilot (MASTER_PLAN_V2 P7-01): flies one RunState through a whole run and picks every draw.
## It grew out of tests/sim.gd. The balance matrix (tests/balance_matrix.gd) and later bots use it.
##
## Policies (all deterministic for a given seed):
## - level-up / wish / chest cards: CardValue.recommend (the in-game advice); when it has no clear pick, the
##   first card that can be taken. Policy "random" picks any takeable card, "first" the first one.
## - perks: auto_perk_draw opens the pair as a draw; the bot takes one at random (seeded), so seeds mix both.
## - special cards: SPECIAL_ORDER first (damage, crit, health, shield), then the first that can be taken.
## - flying: keeps away from meteors (bosses further), side-steps hostile shots, drifts to the centre, walks to
##   ground chests and nearby gems when nothing is close, dashes away from a shot about to hit.
## - ultimate: when charged and the field is busy (> 8 meteors) or a boss fight is on.

const State = preload("res://scripts/core/run_state.gd")
const CardValue = preload("res://scripts/core/card_value.gd")
const Progression = preload("res://scripts/core/progression_flow.gd")
const MeteorAI = preload("res://scripts/combat/meteor_ai.gd")

const DT := 1.0 / 60.0
const SPECIAL_ORDER := ["damage", "crit", "hp", "shield"]
const KEEP_AWAY := 200.0
## Ships that must come close keep a shorter distance (flare's flame, titan's falling-off pellets, lumen's 420 px beam).
const SHIP_KEEP_AWAY := {"flare": 120.0, "titan": 150.0, "lumen": 220.0}
## Hazards on the ground the ship should not stand in (each has pos and radius); `shot` / `ally` entries are the ship's own.
## Short-range ships stand only this much further from a boss than from a meteor (others: BOSS_KEEP_AWAY - KEEP_AWAY).
const SHORT_BOSS_EXTRA := 60.0
const HAZARD_LISTS := ["trails", "boss_hazards", "boss_marks", "boss_fields", "boss_zones", "mine_zones", "rift_rocks"]
const HAZARD_MARGIN := 45.0
const HAZARD_DEFAULT_RADIUS := 60.0
const BOSS_KEEP_AWAY := 400.0
const SHOT_SIDESTEP := 130.0
const SHOT_DASH := 55.0
const LOOKAHEAD := 0.8
const PASS_MARGIN := 34.0
const GEM_REACH := 260.0
const CHEST_REACH := 520.0
const ULT_CROWD := 8
const STUCK_LIMIT := 30
const STICKY := 1.6

var card_policy := "value"
var rng := RandomNumberGenerator.new()
var ult_uses := 0
var dashes := 0
var picks := 0
var perk_picks := 0
var special_picks := 0
var stuck := 0
var stuck_out := false
var last_target := -1
## The share of frames the bot does not steer (versus bot levels: an easier bot dodges worse). 0 = always steers.
var lazy := 0.0

func _init(seed_value: int = 1, policy: String = "value") -> void:
	rng.seed = seed_value * 7 + 3
	card_policy = policy

## A fresh run for `ship` on `difficulty`.
static func new_run(catalog: Dictionary, ship: String, difficulty: String, seed_value: int) -> RefCounted:
	var s = State.new()
	s.setup(catalog, seed_value)
	MeteorAI._rng.seed = seed_value * 31 + 5 # its steering generator is unseeded in play; seeded here so a matrix run repeats
	s.difficulty_id = difficulty # same order as run.gd _ready
	s.apply_ship(ship)
	s.stamina = s.max_stamina()
	s.auto_perk_draw = true
	return s

## One frame of `dt` seconds (default 1/60): answers an open draw, or flies.
func step(s: RefCounted, dt: float = DT) -> void:
	if not s.cards.is_empty():
		choose(s)
		s.advance_frame(dt, Vector2.ZERO, Vector2(640, 100))
		return
	stuck = 0
	var mv := movement(s)
	if lazy > 0.0 and rng.randf() < lazy: mv = Vector2.ZERO
	var aim := target(s)
	if s.ult_ready() and (s.enemies.size() > ULT_CROWD or s.BossFlow.fighting(s)):
		if s.try_ultimate(): ult_uses += 1
	if _shot_close(s, SHOT_DASH) and s.try_dash(mv, aim): dashes += 1
	s.advance_frame(dt, mv, aim, true)

## Answers the open draw (one pick per call; a special chest takes three calls).
func choose(s: RefCounted) -> void:
	var ok := false
	if s.perk_draw:
		ok = s.apply_perk(rng.randi_range(0, s.cards.size() - 1))
		if ok: perk_picks += 1
	elif s.special_draw:
		ok = s.apply_special(_special_index(s))
		if ok: special_picks += 1
	elif s.chest_choices:
		if s.chest_selected < 0: ok = s.select_chest_card(_card_index(s))
		elif Progression.chest_ready(s): ok = s.confirm_chest_card()
		else: ok = true # the reveal timer runs while the frame advances
		if ok and not s.chest_choices: picks += 1
	else:
		ok = s._apply_card(_card_index(s))
		if not ok:
			for i in s.cards.size():
				if s._apply_card(i):
					ok = true
					break
		if ok: picks += 1
	if ok: stuck = 0
	else:
		stuck += 1
		if stuck > STUCK_LIMIT:
			stuck_out = true
			s._close_draw() # never seen in play; keeps a broken draw from freezing the matrix

func _takeable(s: RefCounted, index: int) -> bool:
	var card: Dictionary = s.cards[index]
	if bool(card.get("destroyed", false)): return false
	return int(s.owned.get(card.id, 0)) < int(card.get("cap", 1))

func _card_index(s: RefCounted) -> int:
	var open: Array[int] = []
	for i in s.cards.size():
		if _takeable(s, i): open.append(i)
	if open.is_empty(): return 0
	match card_policy:
		"random": return open[rng.randi_range(0, open.size() - 1)]
		"first": return open[0]
	var advice: Dictionary = CardValue.recommend(s, s.cards)
	var best := int(advice.get("best", -1))
	return best if best in open else open[0]

func _special_index(s: RefCounted) -> int:
	for effect: String in SPECIAL_ORDER:
		for i in s.cards.size():
			if String(s.cards[i].get("effect", "")) == effect and _takeable(s, i): return i
	for i in s.cards.size():
		if _takeable(s, i): return i
	return 0

func _shot_close(s: RefCounted, reach: float) -> bool:
	for b: Dictionary in s.hostile:
		if Vector2(s.player).distance_to(Vector2(b.pos)) < reach: return true
	return false

func movement(s: RefCounted) -> Vector2:
	var player: Vector2 = s.player
	var push := Vector2.ZERO
	var threat := false
	var keep := float(SHIP_KEEP_AWAY.get(String(s.ship_id), KEEP_AWAY))
	var boss_extra := SHORT_BOSS_EXTRA if SHIP_KEEP_AWAY.has(String(s.ship_id)) else BOSS_KEEP_AWAY - KEEP_AWAY
	for e: Dictionary in s.enemies:
		var d: Vector2 = player - Vector2(e.pos)
		var dist := d.length()
		var r := keep + float(e.radius) + (boss_extra if int(e.kind) in [13, 14] else 0.0)
		if dist < r and dist > 0.01:
			push += d / dist * (r - dist) / r * 2.0
			threat = true
	for b: Dictionary in s.hostile:
		var d: Vector2 = player - Vector2(b.pos)
		var dist := d.length()
		var v: Vector2 = Vector2(b.get("velocity", Vector2.ZERO))
		# A moving shot: where it passes closest within LOOKAHEAD s. One that will pass near is stepped away from early.
		if v.length_squared() > 1.0:
			var t := clampf(d.dot(v) / v.length_squared(), 0.0, LOOKAHEAD)
			var miss: Vector2 = d - v * t
			var reach := float(b.get("radius", 5.0)) + PASS_MARGIN
			if miss.length() < reach and d.dot(v) > 0.0:
				var away := miss.normalized() if miss.length() > 0.5 else v.orthogonal().normalized()
				push += away * (1.0 - t / LOOKAHEAD) * 3.5
				threat = true
				continue
		if dist < SHOT_SIDESTEP and dist > 0.01:
			var side := v.orthogonal().normalized()
			if side.dot(d) < 0: side = -side
			push += (side * 1.5 + d / dist) * (SHOT_SIDESTEP - dist) / SHOT_SIDESTEP * 3.0
			threat = true
	for list_name: String in HAZARD_LISTS:
		for h: Variant in s.get(list_name):
			if not (h is Dictionary) or not h.has("pos") or h.has("shot") or h.has("ally"): continue
			var d: Vector2 = player - Vector2(h.pos)
			var dist := d.length()
			var r := float(h.get("radius", HAZARD_DEFAULT_RADIUS)) + HAZARD_MARGIN
			if dist < r:
				push += (d / dist if dist > 0.01 else Vector2.UP) * (r - dist) / r * 2.5
				threat = true
	push += (Vector2(640, 380) - player) / 400.0
	if not threat:
		var goal := _pickup(s)
		if goal != Vector2.INF: push += player.direction_to(goal) * 0.9
	return push.normalized() if push.length() > 0.05 else Vector2.ZERO

## The nearest ground chest in reach, else the nearest gem in reach.
func _pickup(s: RefCounted) -> Vector2:
	var player: Vector2 = s.player
	var best := Vector2.INF
	var bd := CHEST_REACH * CHEST_REACH
	for c: Dictionary in s.chests:
		if not c.has("pos"): continue
		var dd := player.distance_squared_to(Vector2(c.pos))
		if dd < bd: bd = dd; best = c.pos
	if best != Vector2.INF: return best
	bd = GEM_REACH * GEM_REACH
	for g: Dictionary in s.gems:
		var dd := player.distance_squared_to(Vector2(g.pos))
		if dd < bd: bd = dd; best = g.pos
	return best

## The nearest enemy, but the last target is kept while it lives and is not much further than the nearest
## (lumen's beam and other ramping weapons start over on a new target).
func target(s: RefCounted) -> Vector2:
	var best := Vector2(640, 100)
	var best_id := -1
	var bd := INF
	var kept: Dictionary = {}
	for e: Dictionary in s.enemies:
		if bool(e.get("untargetable", false)): continue
		var dd: float = Vector2(s.player).distance_squared_to(Vector2(e.pos))
		if dd < bd: bd = dd; best = e.pos; best_id = int(e.id)
		if int(e.id) == last_target and e.hp > 0: kept = e
	if not kept.is_empty() and Vector2(s.player).distance_squared_to(Vector2(kept.pos)) <= bd * STICKY * STICKY:
		return kept.pos
	last_target = best_id
	return best

## Flies a whole run (up to `seconds` of game time) and returns its measurements.
static func play(catalog: Dictionary, ship: String, difficulty: String, seed_value: int, seconds: float, policy: String = "value") -> Dictionary:
	var s := new_run(catalog, ship, difficulty, seed_value)
	var pilot = load("res://scripts/sim/autopilot.gd").new(seed_value, policy)
	var t0 := Time.get_ticks_usec()
	var frames := 0
	var limit := int(seconds / DT) * 4 # draws spend frames without game time
	while s.elapsed < seconds and not s.over and frames < limit:
		pilot.step(s)
		frames += 1
	return pilot.measure(s, (Time.get_ticks_usec() - t0) / 1e6)

func measure(s: RefCounted, wall: float) -> Dictionary:
	var elapsed := float(s.elapsed)
	return {
		"ship": String(s.ship_id), "difficulty": String(s.difficulty_id), "alive": not s.over,
		"time": elapsed, "level": int(s.level), "score": int(s.score), "kills": int(s.kills),
		"mid_killed": s.mid_boss_time != null, "mid_time": float(s.mid_boss_time) if s.mid_boss_time != null else -1.0,
		"final_killed": s.final_boss_time != null, "final_time": float(s.final_boss_time) if s.final_boss_time != null else -1.0,
		"final_reached": bool(s.final_boss_spawned),
		"damage_dealt": float(s.total_damage), "dps": float(s.total_damage) / maxf(1.0, elapsed),
		"damage_taken": float(s.damage_taken), "healed": float(s.healed), "xp": float(s.xp_gained),
		"ult": ult_uses, "dashes": dashes, "cards": picks, "perks": perk_picks, "specials": special_picks,
		"rifts": s.rift_log.size(), "stuck": stuck_out, "wall": wall,
	}
