extends RefCounted
## Meteor steering (user request 2026-10-29: "운석끼리 똑똑하게, 적당히, 랜덤성 있게").
## Every few tenths of a second each meteor scores nine headings -- the eight compass points and straight at its goal -- and draws one
## at random, weighted by score (a softmax): mostly sensible, now and then a poor choice, never all the same choice. That randomness and
## the spacing term keep the crowd from clumping.
##   goal      the ship; a ranged meteor (단발, 연사, 산탄, 레이저, 저격, 성운 포격) a point at its preferred range instead
##   강화      a meteor not yet empowered leans towards a 강화 meteor within reach
##   방패      a ranged meteor near a 방패 meteor tucks in on the far side of it from the ship
##   spacing   headings towards close neighbours lose score
##   edges     headings that leave the field lose score
## 혜성 aims a little ahead of the ship instead (half of where it will be in 0.4 s). Infected meteors only chase, harder. Dash kinds,
## bosses, 차원 추격자, 보물, 지뢰 and hatchlings keep their own movement. The cost is one short pass over the meteors per decision.

const RANGED := [6, 7, 8, 9, 18, 22]
const SKIP := [4, 5, 13, 14, 16, 24, 26]
const DECIDE := 0.28 # seconds between decisions (staggered per meteor)
const RANDOMNESS := 0.32 # softmax temperature: lower is cleverer, higher wanders more
const RANGE_NEAR := 260.0
const RANGE_FAR := 480.0
const AMP_REACH := 520.0
const SHIELD_REACH := 460.0
const SPACING := 130.0
const COMET_LEAD := 0.4
const COMET_SHARE := 0.5

## The state being stepped (set once a tick by RunState: the movement helpers are static).
static var current: RefCounted
## Off: meteors go straight at the ship as before (tests compare the two).
static var enabled := true

static func _headings() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in 8: out.append(Vector2.from_angle(float(i) * TAU / 8.0))
	return out
static var HEADINGS: Array[Vector2] = _headings()

## The velocity a meteor should take instead of `desired` (its plain "towards the ship" velocity).
static func steer(e: Dictionary, desired: Vector2, dt: float) -> Vector2:
	var s: RefCounted = current
	if s == null or desired.length_squared() < 0.01: return desired
	var kind := int(e.kind)
	if kind in SKIP or bool(e.get("hatchling", false)) or bool(e.get("boss_summoned", false)) or e.has("mini_cutter"): return desired
	var speed := desired.length()
	var player: Vector2 = s.player
	if kind == 20:
		# 혜성: half of where the ship will be in COMET_LEAD seconds.
		var lead: Vector2 = player + Vector2(s.velocity) * COMET_LEAD * COMET_SHARE
		return Vector2(e.pos).direction_to(lead) * speed
	var infected := bool(e.get("infected", false))
	e.ai_t = float(e.get("ai_t", float(int(e.id) % 7) * DECIDE / 7.0)) - dt
	if e.ai_t > 0.0 and e.has("ai_dir"): return Vector2(e.ai_dir) * speed * float(e.get("ai_pace", 1.0))
	e.ai_t = DECIDE * current_rng(s).randf_range(0.8, 1.2)
	var pos: Vector2 = e.pos
	var goal := player
	var pace := 1.0
	var ranged := kind in RANGED and not infected
	if ranged:
		# Hold a preferred range: back off when close, come in when far, ease off inside the band.
		var from_ship := pos - player
		var dist := from_ship.length()
		var want := clampf(dist, RANGE_NEAR, RANGE_FAR)
		goal = player + (from_ship.normalized() if dist > 1.0 else Vector2.UP) * want
		if absf(dist - want) < 30.0: pace = 0.35
	if not infected:
		var amp := _nearest(s, e, 10, AMP_REACH)
		if not amp.is_empty() and int(e.get("buff_stacks", 0)) == 0 and kind != 10:
			goal = goal.lerp(Vector2(amp.pos), 0.6)
			pace = 1.0
		if ranged:
			var shield := _nearest(s, e, 23, SHIELD_REACH)
			if not shield.is_empty():
				var away: Vector2 = (Vector2(shield.pos) - player).normalized()
				var hide: Vector2 = Vector2(shield.pos) + away * (float(shield.radius) + 70.0)
				goal = goal.lerp(hide, 0.5)
				pace = maxf(pace, 0.7)
	# Score the headings.
	var to_goal := pos.direction_to(goal) if pos.distance_squared_to(goal) > 1.0 else Vector2.ZERO
	var options: Array[Vector2] = HEADINGS.duplicate()
	if to_goal != Vector2.ZERO: options.append(to_goal)
	# Close neighbours once (direction weighted by closeness), then the headings.
	var crowd := Vector2.ZERO
	for other: Dictionary in s.enemies:
		if other == e or other.hp <= 0: continue
		var gap: Vector2 = Vector2(other.pos) - pos
		var d2 := gap.length_squared()
		if d2 < SPACING * SPACING and d2 > 0.0001:
			var d := sqrt(d2)
			crowd += gap / d * (1.0 - d / SPACING)
	var scores: Array[float] = []
	var area: Rect2 = s.field.grow(-60.0)
	var goal_weight := 1.6 if infected else 1.0
	for dir: Vector2 in options:
		var score := dir.dot(to_goal) * goal_weight - dir.dot(crowd) * 0.9
		if not area.has_point(pos + dir * 90.0): score -= 0.8
		scores.append(score)
	var pick := _softmax_pick(scores, RANDOMNESS * (0.6 if infected else 1.0), current_rng(s))
	e.ai_dir = options[pick]
	e.ai_pace = pace
	return Vector2(e.ai_dir) * speed * pace

## Its own generator, so the steering never shifts the run's other random draws (spawns, cards, crits).
static var _rng := RandomNumberGenerator.new()
static func current_rng(_s: RefCounted) -> RandomNumberGenerator:
	return _rng

static func _nearest(s: RefCounted, e: Dictionary, kind: int, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := reach
	for other: Dictionary in s.enemies:
		if other == e or int(other.kind) != kind or other.hp <= 0: continue
		var d := Vector2(other.pos).distance_to(e.pos)
		if d < best_d:
			best_d = d
			best = other
	return best

static func _softmax_pick(scores: Array[float], temperature: float, rng: RandomNumberGenerator) -> int:
	var top: float = scores.max()
	var weights: Array[float] = []
	var total := 0.0
	for v: float in scores:
		var w := exp((v - top) / maxf(0.01, temperature))
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0.0: return i
	return weights.size() - 1
