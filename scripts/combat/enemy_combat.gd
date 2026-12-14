extends RefCounted
## Arcade engine.py: basic ranged enemies only; lasers/snipers remain phase three.
const Muzzle = preload("res://scripts/combat/muzzle.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const KINDS := [6, 7, 8]
const MAX_COMETS := 2
const DAMAGE := {6: 8.0, 7: 6.0, 8: 7.0}
# User request 2026-10-15: 연사 (7) fires at 0.8x the speed, so its period is 0.6 / 0.8 = 0.75 s.
const PERIOD := {6: 2.0, 7: 0.75, 8: 2.0}

static func roll_kind(s: RefCounted) -> int:
	# The difficulty (2026-12-11): strong meteors more or less often (special), earlier (early), and 불가능 has no plain ones.
	var special: float = float(s.Difficulty.value(s, "special"))
	var t: float = float(s.elapsed) + float(s.Difficulty.value(s, "early"))
	var no_plain: bool = bool(s.Difficulty.value(s, "no_plain"))
	var opening_count := 0
	for e: Dictionary in s.enemies:
		if int(e.kind) in [6, 7] and e.hp > 0: opening_count += 1
	# User request 2026-10-16: the shotgun and the other special meteors came too rarely; more often and earlier.
	var chance := (0.16 if t < 60 else (0.30 if t < 180 else 0.38)) * special
	if no_plain: chance = maxf(chance, 0.45)
	var shooters := [6, 7]
	if t >= 35: shooters.append(8)
	if t >= 80: shooters.append(22)
	if t >= 110: shooters.append(9)
	if not (t < 60 and opening_count >= 2) and s.rng.randf() < chance:
		# The zone (P6-05, Rifts.zoned) reweights kinds already unlocked.
		return weighted(s, shooters, s.Rifts.zoned(s, shooters, {6: 2.4, 7: 1.4, 8: 1.8, 9:1.6, 22:1.6}))
	# User decision 2026-10-15: the split meteor (kind 3) is gone from the game; the source added it at 60 s.
	var others := [4, 5] if no_plain else [0, 1, 2, 4, 5]
	if t >= 45:
		# User request 2026-10-15: at most two comets alive at once.
		var comets := 0
		for enemy: Dictionary in s.enemies:
			if int(enemy.kind) == 20 and enemy.hp > 0: comets += 1
		if comets < MAX_COMETS: others.append(20)
	if t >= 55: others.append(21)
	if t >= 65: others.append(10)
	# User request 2026-10-24: kind 12 is removed from natural play. Keep its
	# legacy implementation loadable for old saves, but never roll it live.
	if t >= 75: others.append(16)
	if t >= 90: others.append(15)
	if t >= 105: others.append(23)
	if t >= 115:
		var prism_count := 0
		for enemy: Dictionary in s.enemies:
			if int(enemy.kind) == 17 and enemy.hp > 0: prism_count += 1
		if prism_count < 2: others.append(17)
	if t >= 125: others.append(25)
	# The accelerating meteor (kind 11) left the game on 2026-10-15 and its code on 2026-10-21.
	if t >= 140: others.append(18)
	if t >= 150: others.append(19)
	var weights := {2:0.3, 4:0.17 if t < 60 else 0.34, 5:0.06 if t < 60 else 0.12, 10:0.12, 15:0.7, 16:0.7, 17:0.7, 18:0.7, 19:0.7, 21:0.7, 23:0.7, 25:0.7}
	var plain_w: float = float(s.Difficulty.value(s, "plain_weight"))
	if not no_plain and plain_w != 1.0:
		weights[0] = plain_w
		weights[1] = plain_w
		weights[2] = float(weights[2]) * plain_w
	if special != 1.0:
		for k: int in weights.keys():
			if k >= 4: weights[k] = float(weights[k]) * special
	return weighted(s, others, s.Rifts.zoned(s, others, weights))

static func weighted(s: RefCounted, kinds: Array, weights: Dictionary) -> int:
	var total := 0.0
	for kind: int in kinds: total += float(weights.get(kind, 1.0))
	var roll: float = s.rng.randf() * total
	for kind: int in kinds:
		roll -= float(weights.get(kind, 1.0))
		if roll <= 0: return kind
	return int(kinds.back())

## Attacks start only once the whole body is on screen (2026-12-11 user: meteors hit from outside the map -- the check used the
## centre alone, so a large meteor fired while mostly off screen). The top 78 px are the HUD.
static func fully_inside(e: Dictionary) -> bool:
	var r: float = float(e.get("radius", 0.0))
	return e.pos.x - r > 0.0 and e.pos.x + r < 1280.0 and e.pos.y - r > 78.0 and e.pos.y + r < 720.0

static func advance(e: Dictionary, dt: float) -> bool:
	if int(e.kind) not in KINDS or e.hp <= 0: return false
	e.attack -= dt
	# Source checks bounds before movement; leaving resets the three-second grace.
	var inside: bool = fully_inside(e)
	e.screen_time = float(e.screen_time) + dt if inside else 0.0
	return inside and e.screen_time >= 3.0 and e.attack <= 0

static func fire(s: RefCounted, e: Dictionary) -> void:
	var hacked: bool = s.Hack.is_hacked(e)
	var target_pos: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var target_vel: Vector2 = s.nearest_pilot_vel(Vector2(e.pos))
	var angle: float = e.pos.angle_to_point(target_pos)
	if hacked:
		# 해킹: it shoots the nearest unhacked enemy instead; with none on the field it holds fire and looks again soon.
		angle = s.Hack.ally_angle(s, e)
		if is_nan(angle):
			e.attack = 0.3
			return
	var before: int = s.hostile.size()
	# User request 2026-10-15: shots leave the drawn muzzle, not the middle of the meteor.
	var origin: Vector2 = Muzzle.origin(int(e.kind), e.pos, float(e.radius), e.pos + Vector2.from_angle(angle) * 100.0)
	if int(e.kind) == 8:
		if bool(e.get("infected", false)):
			# Eighteen lanes, 20 degrees apart, bending three ways -- left, straight, right in turn (2026-10-29 user: was 12 bending two
			# ways), so the gaps keep moving without collapsing onto one point.
			for i in 18:
				var bullet := shot(s, e, angle + deg_to_rad((float(i) - 8.5) * 20.0), origin)
				if not bullet.is_empty():
					bullet.curve_rate = deg_to_rad(34.0) * float(i % 3 - 1)
					bullet.regroup = 0.6 # 산탄: after 0.6 s the lanes stop for a moment and come back at the ship
		else:
			# 어려움·불가능 (P4-01): the fan gains pellets at the same 0.16 rad spacing (5 / 7 / 9).
			var half: int = 2 + int(Difficulty.kind_value(s, "spread_extra")) / 2
			for i in range(-half, half + 1): shot(s, e, angle + i * 0.16, origin)
	else:
		var infected := bool(e.get("infected", false)) and not hacked
		# 불가능 (ai > 1): the shot leads where the ship is heading (2026-12-11).
		var lead: float = clampf(float(s.Difficulty.value(s, "ai")) - 1.0, 0.0, 1.0)
		if lead > 0.0 and not hacked:
			var flight_time: float = origin.distance_to(target_pos) / maxf(1.0, shot_speed(s, e))
			angle = origin.angle_to_point(target_pos + target_vel * flight_time * lead)
		# 연사: infected, every third shot aims where the ship is heading; 어려움 / 불가능 (P4-01) every third / second one too.
		var lead_every: int = 3 if infected else (0 if hacked else int(Difficulty.kind_value(s, "rapid_lead")))
		if int(e.kind) == 7 and lead_every > 0:
			e.rapid_count = int(e.get("rapid_count", 0)) + 1
			if int(e.rapid_count) % lead_every == 0:
				var flight: float = origin.distance_to(target_pos) / maxf(1.0, shot_speed(s, e))
				angle = origin.angle_to_point(target_pos + target_vel * flight)
		var bullet := shot(s, e, angle, origin)
		# 단발: the big shot bursts into eight when it comes near the ship.
		if infected and int(e.kind) == 6 and not bullet.is_empty(): bullet.burst_near = true
	if hacked:
		# Each shot carries its share of the time to the next volley (Hack.ally_hit), so a slow heavy shot hits hard.
		var volley: Array = s.hostile.slice(before)
		var interval: float = float(PERIOD[int(e.kind)]) / maxf(1.0, float(volley.size()))
		for bullet: Dictionary in volley: s.Hack.make_ally(s, e, bullet, s.Effects.HOSTILE_SCALE, interval)
	s.event.emit({6:"enemy_single_shot", 7:"enemy_rapid_shot", 8:"enemy_scatter_shot"}[int(e.kind)])
	var period: float = PERIOD[int(e.kind)]
	if bool(e.get("infected", false)) and int(e.kind) == 7: period /= 2.0 # infected 연사 twice as fast (2026-10-29 user; was 1.25x)
	e.attack = period

## How fast a meteor's shot flies (the same numbers `shot` uses).
static func shot_speed(s: RefCounted, e: Dictionary) -> float:
	var speed: float = 330.0 * (1.0 + minf(1.0, s.elapsed / 600.0)) * 0.30
	if bool(e.get("infected", false)):
		if int(e.kind) == 6: speed *= 1.5
		elif int(e.kind) == 7: speed *= 2.0
	if int(e.kind) == 6: speed *= float(Difficulty.kind_value(s, "single_speed"))
	return speed

static func shot(s: RefCounted, e: Dictionary, angle: float, origin: Vector2 = Vector2.INF) -> Dictionary:
	if s.hostile.size() >= 240: return {}
	if origin == Vector2.INF: origin = e.pos
	var speed: float = shot_speed(s, e)
	var radius := 5.0
	if bool(e.get("infected", false)) and int(e.kind) == 6: radius *= 6.0
	var bullet := {"pos": origin, "velocity": Vector2.from_angle(angle) * speed,
		"damage": float(DAMAGE[int(e.kind)]) * s.threat(0.12) * s.Synergy.enemy_damage_factor(s, e),
		"radius": radius, "source": int(e.kind), "age": 0.0, "owner": int(e.id)}
	s.hostile.append(bullet)
	return bullet
