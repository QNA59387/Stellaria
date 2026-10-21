extends RefCounted
## Arcade engine.py: basic ranged enemies only; lasers/snipers remain phase three.
const Muzzle = preload("res://scripts/combat/muzzle.gd")
const KINDS := [6, 7, 8]
const MAX_COMETS := 2
const DAMAGE := {6: 8.0, 7: 6.0, 8: 7.0}
# User request 2026-10-15: 연사 (7) fires at 0.8x the speed, so its period is 0.6 / 0.8 = 0.75 s.
const PERIOD := {6: 2.0, 7: 0.75, 8: 2.0}

static func roll_kind(s: RefCounted) -> int:
	var opening_count := 0
	for e: Dictionary in s.enemies:
		if int(e.kind) in [6, 7] and e.hp > 0: opening_count += 1
	# User request 2026-10-16: the shotgun and the other special meteors came too rarely; more often and earlier.
	var chance := 0.16 if s.elapsed < 60 else (0.30 if s.elapsed < 180 else 0.38)
	var shooters := [6, 7]
	if s.elapsed >= 35: shooters.append(8)
	if s.elapsed >= 80: shooters.append(22)
	if s.elapsed >= 110: shooters.append(9)
	if not (s.elapsed < 60 and opening_count >= 2) and s.rng.randf() < chance:
		return weighted(s, shooters, {6: 2.4, 7: 1.4, 8: 1.8, 9:1.6, 22:1.6})
	# User decision 2026-10-15: the split meteor (kind 3) is gone from the game; the source added it at 60 s.
	var others := [0, 1, 2, 4, 5]
	if s.elapsed >= 45:
		# User request 2026-10-15: at most two comets alive at once.
		var comets := 0
		for enemy: Dictionary in s.enemies:
			if int(enemy.kind) == 20 and enemy.hp > 0: comets += 1
		if comets < MAX_COMETS: others.append(20)
	if s.elapsed >= 55: others.append(21)
	if s.elapsed >= 65: others.append(10)
	if s.elapsed >= 65: others.append(12)
	if s.elapsed >= 75: others.append(16)
	if s.elapsed >= 90: others.append(15)
	if s.elapsed >= 105: others.append(23)
	if s.elapsed >= 115:
		var prism_count := 0
		for enemy: Dictionary in s.enemies:
			if int(enemy.kind) == 17 and enemy.hp > 0: prism_count += 1
		if prism_count < 2: others.append(17)
	if s.elapsed >= 125: others.append(25)
	# The accelerating meteor (kind 11) left the game on 2026-10-15 and its code on 2026-10-21.
	if s.elapsed >= 140: others.append(18)
	if s.elapsed >= 150: others.append(19)
	return weighted(s, others,
		{2:0.3, 4:0.17 if s.elapsed < 60 else 0.34, 5:0.06 if s.elapsed < 60 else 0.12, 10:0.12, 12:0.7, 15:0.7, 16:0.7, 17:0.7, 18:0.7, 19:0.7, 21:0.7, 23:0.7, 25:0.7})

static func weighted(s: RefCounted, kinds: Array, weights: Dictionary) -> int:
	var total := 0.0
	for kind: int in kinds: total += float(weights.get(kind, 1.0))
	var roll: float = s.rng.randf() * total
	for kind: int in kinds:
		roll -= float(weights.get(kind, 1.0))
		if roll <= 0: return kind
	return int(kinds.back())

static func advance(e: Dictionary, dt: float) -> bool:
	if int(e.kind) not in KINDS or e.hp <= 0: return false
	e.attack -= dt
	# Source checks bounds before movement; leaving resets the three-second grace.
	var inside: bool = e.pos.x > 0 and e.pos.x < 1280 and e.pos.y > 78 and e.pos.y < 720
	e.screen_time = float(e.screen_time) + dt if inside else 0.0
	return inside and e.screen_time >= 3.0 and e.attack <= 0

static func fire(s: RefCounted, e: Dictionary) -> void:
	var angle: float = e.pos.angle_to_point(s.player)
	# User request 2026-10-15: shots leave the drawn muzzle, not the middle of the meteor.
	var origin: Vector2 = Muzzle.origin(int(e.kind), e.pos, float(e.radius), s.player)
	if int(e.kind) == 8:
		for i in range(-2, 3): shot(s, e, angle + i * 0.16, origin)
	else: shot(s, e, angle, origin)
	e.attack = PERIOD[int(e.kind)]

static func shot(s: RefCounted, e: Dictionary, angle: float, origin: Vector2 = Vector2.INF) -> void:
	if s.hostile.size() >= 240: return
	if origin == Vector2.INF: origin = e.pos
	var speed: float = 330.0 * (1.0 + minf(1.0, s.elapsed / 600.0)) * 0.30
	s.hostile.append({"pos": origin, "velocity": Vector2.from_angle(angle) * speed,
		"damage": float(DAMAGE[int(e.kind)]) * s.threat(0.12) * s.Synergy.enemy_damage_factor(s, e),
		"radius": 5.0, "source": int(e.kind), "age": 0.0})
	s.event.emit("enemy_shoot")
