extends RefCounted
## Meteor steering (user requests 2026-10-29: "운석끼리 똑똑하게, 적당히, 랜덤성", then "너무 모이면 안 돼, 이점이 있을 때만, 운석마다 운영").
## Every few tenths of a second each meteor scores nine headings -- the eight compass points and straight at its goal -- and draws one
## at random, weighted by score (a softmax): mostly sensible, sometimes not, never all the same. Close neighbours push headings away.
## Each kind plays its own role (ROLE):
##   chase     중형·소형·대형·블랙홀·충격파·차원 이동: straight in, spaced out
##   ranged    단발·연사·산탄·레이저·저격·성운 포격·프리즘: hold the kind's own range (BAND), back off when crowded in
##   summoner  소환 (no attack of its own): stays where its small ones still reach the ship within their 3 s lives, never closer
##   support   강화: stays back behind its allies, never in front
##   guard     방패: stands a little ahead of the ranged meteors, between them and the ship
##   comet     혜성: aims half of 0.4 s ahead of the moving ship
## Teamwork is rationed so they do not pile up:
##   강화       only the AMP_TAKERS unbuffed meteors nearest each 강화 go to it, and a meteor that has just been empowered moves
##              away from it for LEAVE_TIME s
##   방패       only the SHIELD_TAKERS ranged meteors nearest a 방패 hide behind it, and only when the spot behind it is worth it
##              (inside their range and not much further than where they stand)
## Infected meteors only chase, harder. Dash kinds, bosses, 차원 추격자, 보물, 지뢰 and hatchlings keep their own movement.
## 불가능 tactics (MASTER_PLAN_V2 P4-02 [DIFF-IMP], Claude 값 2026-12-12), only while the difficulty's `ai` is above 1:
##   포위  a plain chaser further than ENCIRCLE_NEAR from the ship slides round it to the emptiest of the three nearest of SECTORS
##         sectors (the one the ship is heading into counts HEADING_BONUS emptier), so the meteors close the way out instead of
##         queueing up behind it
##   회피  a meteor with a ship shot on course to hit it within DODGE_TIME s steers off the shot's line (DODGE_WEIGHT)
##   협공  SpecialEnemies.pincer: a 돌진 that starts its warning brings one ready 돌진 on the far side of the ship into warning with it

const ROLE := {0: "chase", 1: "chase", 2: "chase", 15: "chase", 25: "chase", 19: "chase",
	6: "ranged", 7: "ranged", 8: "ranged", 9: "ranged", 22: "ranged", 18: "ranged", 17: "ranged",
	21: "summoner", 10: "support", 23: "guard", 20: "comet"}
## Preferred distance band to the ship for each ranged kind (px): 산탄 close, 저격 far.
const BAND := {6: [300.0, 450.0], 7: [280.0, 420.0], 8: [190.0, 310.0], 9: [380.0, 520.0], 22: [450.0, 600.0], 18: [300.0, 460.0],
	17: [280.0, 440.0]}
const SKIP := [4, 5, 13, 14, 16, 24, 26]
const DECIDE := 0.45 # seconds between decisions (staggered per meteor); 0.28 until 2026-10-30 (perf, user)
const RANDOMNESS := 0.28 # softmax temperature: lower is cleverer, higher wanders more
const AMP_REACH := 520.0
const AMP_TAKERS := 3
const LEAVE_TIME := 1.6
const SHIELD_REACH := 420.0
const SHIELD_TAKERS := 2
const SPACING := 140.0
const COMET_LEAD := 0.4
const COMET_SHARE := 0.5
const SECTORS := 8
const ENCIRCLE_NEAR := 230.0
const ENCIRCLE_REACH := 760.0
const HEADING_BONUS := 1.5
const DODGE_REACH := 260.0
const DODGE_TIME := 0.6
const DODGE_WEIGHT := 2.0

## The state being stepped (set once a tick by RunState: the movement helpers are static).
static var current: RefCounted
## Off: meteors go straight at the ship as before (tests compare the two).
static var enabled := true
## Off: no 불가능 tactics even on 불가능 (tests compare the two).
static var tactics_allowed := true
## Its own generator, so the steering never shifts the run's other random draws (spawns, cards, crits).
static var _rng := RandomNumberGenerator.new()

static func _headings() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in 8: out.append(Vector2.from_angle(float(i) * TAU / 8.0))
	return out
static var HEADINGS: Array[Vector2] = _headings()

## The velocity a meteor should take instead of `desired` (its plain "towards the ship" velocity).
static func steer(e: Dictionary, desired: Vector2, dt: float) -> Vector2:
	var s: RefCounted = current
	if s == null or desired.length_squared() < 0.01: return desired
	# 스웜 비드론 독(2026-12-14): 일반 운석은 1.5초 동안 무작위 방향으로 헤맴(보스 제외).
	if float(e.get("bee_poison_until", -1.0)) > float(s.elapsed) and int(e.kind) not in [13, 14, 24, 26]:
		var turn_wait := float(e.get("bee_turn_wait", 0.0)) - dt
		if turn_wait <= 0.0 or not e.has("bee_dir"):
			e.bee_dir = Vector2.from_angle(_rng.randf() * TAU)
			turn_wait = 0.28
		e.bee_turn_wait = turn_wait
		return Vector2(e.bee_dir) * desired.length()
	# Between decisions the last heading holds: answered first, before any other check (2026-10-30 perf: the checks below ran for
	# every meteor every frame). A newly empowered meteor notices at its next decision, a few tenths of a second later.
	if e.has("ai_dir"):
		var wait := float(e.ai_t) - dt
		if wait > 0.0:
			e.ai_t = wait
			return Vector2(e.ai_dir) * desired.length() * float(e.ai_pace)
	if bool(e.get("ai_skip", false)): return desired
	var kind := int(e.kind)
	if kind in SKIP or not ROLE.has(kind) or bool(e.get("hatchling", false)) or bool(e.get("boss_summoned", false)) or e.has("mini_cutter"):
		e.ai_skip = true
		return desired
	var speed := desired.length()
	var player: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	_refresh(s)
	var role: String = ROLE[kind]
	if role == "comet":
		var lead: Vector2 = player + s.nearest_pilot_vel(Vector2(e.pos)) * COMET_LEAD * COMET_SHARE
		return Vector2(e.pos).direction_to(lead) * speed
	# Just empowered: note it, and move off the 강화 for a moment.
	if int(e.get("buff_stacks", 0)) > 0 and not bool(e.get("ai_buff_seen", false)):
		e.ai_buff_seen = true
		e.ai_leave_until = float(s.elapsed) + LEAVE_TIME
		e.ai_t = 0.0
	e.ai_t = float(e.get("ai_t", float(int(e.id) % 7) * DECIDE / 7.0)) - dt
	if e.ai_t > 0.0 and e.has("ai_dir"): return Vector2(e.ai_dir) * speed * float(e.get("ai_pace", 1.0))
	e.ai_t = DECIDE * _rng.randf_range(0.8, 1.2) / float(s.Difficulty.value(s, "ai")) # 불가능 decides more often (2026-12-11)
	var infected := bool(e.get("infected", false))
	var pos: Vector2 = e.pos
	var from_ship: Vector2 = pos - player
	var dist := from_ship.length()
	var out_dir := from_ship / dist if dist > 1.0 else Vector2.UP
	var goal := player
	var pace := 1.0
	e.ai_goal = role # what it is doing now (tests and debugging): its role, or "amp" / "leave" / "hide"
	var tactics: bool = tactics_on(s) and not s.Hack.is_hacked(e)
	if not infected:
		match role:
			"chase":
				# 불가능 포위: further out, slide round to the emptiest nearby side of the ship while closing in.
				if tactics and dist > ENCIRCLE_NEAR:
					var bearing := encircle_bearing(s, e)
					if absf(angle_difference(bearing, out_dir.angle())) > 0.01:
						goal = player + Vector2.from_angle(bearing) * maxf(ENCIRCLE_NEAR * 0.8, dist * 0.75)
						e.ai_goal = "encircle"
			"ranged":
				var band: Array = BAND.get(kind, [280.0, 450.0])
				var want := clampf(dist, float(band[0]), float(band[1]))
				goal = player + out_dir * want
				if absf(dist - want) < 30.0: pace = 0.35
			"summoner":
				# Its small ones chase at 70% of a 소형's speed for MINION_LIFETIME s: stay where they arrive with a quarter to spare.
				var reach: float = float(s.meteors[1].speed) * 1.65 * 0.56 * 0.7 * float(s.MINION_LIFETIME) * 0.75
				var want := clampf(dist, reach * 0.55, reach)
				goal = player + out_dir * want
				if absf(dist - want) < 30.0: pace = 0.35
			"support":
				# Behind the others: further from the ship than their average, never in front.
				var centre := _allies_centre(s, e)
				var back := maxf(380.0, (centre - player).length() + 140.0) if centre != Vector2.INF else 420.0
				var want := clampf(dist, 360.0, back)
				goal = player + ((centre - player).normalized() if centre != Vector2.INF else out_dir) * want
				pace = 0.7
			"guard":
				# A little ahead of the ranged ones, on their line to the ship.
				var gunners := _allies_centre(s, e, true)
				if gunners != Vector2.INF:
					goal = gunners.lerp(player, 0.3)
				else:
					goal = player + out_dir * clampf(dist, 220.0, 340.0)
		# 강화: only the few nearest unbuffed go; a newly empowered one moves away.
		if kind != 10:
			# An infected 강화 empowers the whole screen: nobody needs to go to it.
			var amp := _nearest(s, e, 10, AMP_REACH, true)
			if not amp.is_empty():
				if float(e.get("ai_leave_until", -1.0)) > float(s.elapsed):
					goal = pos + (pos - Vector2(amp.pos)).normalized() * 200.0
					pace = 1.0
					e.ai_goal = "leave"
				elif int(e.get("buff_stacks", 0)) == 0 and _rank_near(s, e, amp, func(o: Dictionary) -> bool: return int(o.get("buff_stacks", 0)) == 0 and int(o.kind) != 10 and ROLE.has(int(o.kind))) < AMP_TAKERS:
					goal = goal.lerp(Vector2(amp.pos), 0.65)
					pace = 1.0
					e.ai_goal = "amp"
		# 방패: only the few nearest ranged go, and only when the spot is worth it.
		if role == "ranged":
			var shield := _nearest(s, e, 23, SHIELD_REACH)
			if not shield.is_empty():
				var away: Vector2 = (Vector2(shield.pos) - player).normalized()
				var hide: Vector2 = Vector2(shield.pos) + away * (float(shield.radius) + 70.0)
				var band: Array = BAND.get(kind, [280.0, 450.0])
				var worth := hide.distance_to(player) <= float(band[1]) + 60.0 and hide.distance_to(pos) < 320.0
				if worth and _rank_near(s, e, shield, func(o: Dictionary) -> bool: return ROLE.get(int(o.kind), "") == "ranged") < SHIELD_TAKERS:
					goal = goal.lerp(hide, 0.6)
					pace = maxf(pace, 0.7)
					e.ai_goal = "hide"
	# Score the headings: towards the goal, away from close neighbours, inside the field.
	var to_goal := pos.direction_to(goal) if pos.distance_squared_to(goal) > 1.0 else Vector2.ZERO
	var options: Array[Vector2] = HEADINGS.duplicate()
	if to_goal != Vector2.ZERO: options.append(to_goal)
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
	# 불가능 회피: off the line of a ship shot that is about to hit it.
	var away := dodge(s, e) if tactics else Vector2.ZERO
	if away != Vector2.ZERO:
		options.append(away.normalized())
		e.ai_goal = "dodge"
	for dir: Vector2 in options:
		var score := dir.dot(to_goal) * goal_weight - dir.dot(crowd) * 1.1
		if away != Vector2.ZERO: score += dir.dot(away.normalized()) * DODGE_WEIGHT * minf(1.0, away.length())
		if not area.has_point(pos + dir * 90.0): score -= 0.8
		scores.append(score)
	var pick := _softmax_pick(scores, RANDOMNESS * (0.6 if infected else 1.0))
	e.ai_dir = options[pick]
	e.ai_pace = pace
	return Vector2(e.ai_dir) * speed * pace

## The 불가능 tactics are on (the difficulty's `ai` above 1, and steering on at all).
static func tactics_on(s: RefCounted) -> bool:
	return enabled and tactics_allowed and s != null and float(s.Difficulty.value(s, "ai")) > 1.0

## 포위: the bearing (from the ship) a chaser should take -- its own, or the centre of the emptier of the sectors either side of it.
## Occupancy counts every living meteor within ENCIRCLE_REACH of the ship but `e`; the sector the ship is heading into counts
## HEADING_BONUS emptier, and moving one sector over costs a little so a crowd does not all swap sides.
static func encircle_bearing(s: RefCounted, e: Dictionary) -> float:
	var player: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var target_vel: Vector2 = s.nearest_pilot_vel(Vector2(e.pos))
	var mine := (Vector2(e.pos) - player).angle()
	var width := TAU / float(SECTORS)
	var counts: Array[float] = []
	counts.resize(SECTORS)
	counts.fill(0.0)
	for other: Dictionary in s.enemies:
		if other == e or other.hp <= 0: continue
		var gap: Vector2 = Vector2(other.pos) - player
		if gap.length_squared() > ENCIRCLE_REACH * ENCIRCLE_REACH or gap.length_squared() < 1.0: continue
		counts[posmod(roundi(gap.angle() / width), SECTORS)] += 1.0
	var heading := -1
	if target_vel.length() > 30.0: heading = posmod(roundi(target_vel.angle() / width), SECTORS)
	var own := posmod(roundi(mine / width), SECTORS)
	var best := own
	var best_score := INF
	for step in [0, -1, 1]:
		var sector := posmod(own + step, SECTORS)
		var score: float = counts[sector] + 0.35 * absf(float(step)) - (HEADING_BONUS if sector == heading else 0.0)
		if score < best_score - 0.0001:
			best_score = score
			best = sector
	return mine if best == own else float(best) * width

## 회피: the way off the line of the ship shots about to hit `e` (zero when none is), longer the sooner the hit.
static func dodge(s: RefCounted, e: Dictionary) -> Vector2:
	var away := Vector2.ZERO
	var pos: Vector2 = e.pos
	for bullet: Dictionary in s.bullets:
		var gap: Vector2 = pos - Vector2(bullet.get("pos", Vector2.INF))
		if gap.length_squared() > DODGE_REACH * DODGE_REACH: continue
		var velocity: Vector2 = bullet.get("velocity", Vector2.ZERO)
		var speed2 := velocity.length_squared()
		if speed2 < 1.0: continue
		var t := gap.dot(velocity) / speed2
		if t <= 0.0 or t > DODGE_TIME: continue
		var miss: Vector2 = gap - velocity * t
		var reach := float(e.radius) + float(bullet.get("radius", 4.0)) + 12.0
		if miss.length() > reach: continue
		var side := miss.normalized() if miss.length_squared() > 0.01 else velocity.orthogonal().normalized()
		away += side * (1.0 - t / DODGE_TIME)
	return away

## How many meteors passing `wanted` are nearer to `anchor` than `e` is.
static func _rank_near(s: RefCounted, e: Dictionary, anchor: Dictionary, wanted: Callable) -> int:
	var mine := Vector2(e.pos).distance_squared_to(anchor.pos)
	var ahead := 0
	for other: Dictionary in s.enemies:
		if other == e or other == anchor or other.hp <= 0 or not wanted.call(other): continue
		if Vector2(other.pos).distance_squared_to(anchor.pos) < mine: ahead += 1
	return ahead

## The middle of the other meteors (the ranged ones only with `ranged_only`), or Vector2.INF when there are none.
static func _allies_centre(s: RefCounted, e: Dictionary, ranged_only: bool = false) -> Vector2:
	# From the tick's sums, without `e` itself (2026-10-30 perf: was a pass over every meteor per decision).
	var key := "ranged" if ranged_only else "all"
	var sum: Vector2 = _tick[key + "_sum"]
	var n: int = _tick[key + "_n"]
	var role: String = ROLE.get(int(e.kind), "")
	if e.hp > 0 and role != "" and (not ranged_only or role == "ranged"):
		sum -= Vector2(e.pos)
		n -= 1
	return sum / float(n) if n > 0 else Vector2.INF

static func _nearest(s: RefCounted, e: Dictionary, kind: int, reach: float, plain_only: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var best_d := reach
	for other: Dictionary in _tick.get("kind_%d" % kind, []):
		if other == e or int(other.kind) != kind or other.hp <= 0: continue
		if plain_only and bool(other.get("infected", false)): continue
		var d := Vector2(other.pos).distance_to(e.pos)
		if d < best_d:
			best_d = d
			best = other
	return best

static func _softmax_pick(scores: Array[float], temperature: float) -> int:
	var top: float = scores.max()
	var weights: Array[float] = []
	var total := 0.0
	for v: float in scores:
		var w := exp((v - top) / maxf(0.01, temperature))
		weights.append(w)
		total += w
	var roll := _rng.randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0.0: return i
	return weights.size() - 1

## What every decision of one tick shares (2026-10-30 perf): the allies' position sums and the 강화 / 방패 meteors.
static var _tick: Dictionary = {}
static func _refresh(s: RefCounted) -> void:
	if int(_tick.get("frame", -1)) == int(s.get_instance_id()) + int(s.elapsed * 1000.0): return
	var all_sum := Vector2.ZERO
	var all_n := 0
	var ranged_sum := Vector2.ZERO
	var ranged_n := 0
	var amps: Array = []
	var shields: Array = []
	for other: Dictionary in s.enemies:
		if other.hp <= 0: continue
		var kind := int(other.kind)
		if kind == 10: amps.append(other)
		elif kind == 23: shields.append(other)
		var role: String = ROLE.get(kind, "")
		if role == "": continue
		all_sum += Vector2(other.pos); all_n += 1
		if role == "ranged": ranged_sum += Vector2(other.pos); ranged_n += 1
	_tick = {"frame": int(s.get_instance_id()) + int(s.elapsed * 1000.0), "all_sum": all_sum, "all_n": all_n, "ranged_sum": ranged_sum, "ranged_n": ranged_n,
		"kind_10": amps, "kind_23": shields}
