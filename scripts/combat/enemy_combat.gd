extends RefCounted
## Arcade engine.py: basic ranged enemies only; lasers/snipers remain phase three.
const KINDS := [6, 7, 8]
const DAMAGE := {6: 8.0, 7: 6.0, 8: 7.0}
const PERIOD := {6: 2.0, 7: 0.6, 8: 2.0}

static func roll_kind(s: RefCounted) -> int:
	var opening_count := 0
	for e: Dictionary in s.enemies:
		if int(e.kind) in [6, 7] and e.hp > 0: opening_count += 1
	var chance := 0.12 if s.elapsed < 60 else (0.22 if s.elapsed < 180 else 0.30)
	var shooters := [6, 7]
	if s.elapsed >= 60: shooters.append(8)
	if s.elapsed >= 120: shooters.append(22)
	if s.elapsed >= 180: shooters.append(9)
	if not (s.elapsed < 60 and opening_count >= 2) and s.rng.randf() < chance:
		return weighted(s, shooters, {6: 3.0, 7: 1.0, 8: 0.6, 9:1.5, 22:1.5})
	var others := [0, 1, 2, 4, 5] if s.elapsed < 60 else [0, 1, 2, 3, 4, 5]
	if s.elapsed >= 45: others.append(20)
	if s.elapsed >= 75: others.append(21)
	if s.elapsed >= 90: others.append(10)
	if s.elapsed >= 90: others.append(12)
	if s.elapsed >= 100: others.append(16)
	if s.elapsed >= 130: others.append(15)
	if s.elapsed >= 150: others.append(23)
	if s.elapsed >= 160:
		var prism_count := 0
		for enemy: Dictionary in s.enemies:
			if int(enemy.kind) == 17 and enemy.hp > 0: prism_count += 1
		if prism_count < 2: others.append(17)
	if s.elapsed >= 170: others.append(25)
	if s.elapsed >= 180: others.append(11)
	if s.elapsed >= 200: others.append(18)
	if s.elapsed >= 210: others.append(19)
	return weighted(s, others,
		{2:0.3, 4:0.17 if s.elapsed < 60 else 0.34, 5:0.06 if s.elapsed < 60 else 0.12, 10:0.08, 12:0.5, 17:0.5, 21:0.5, 25:0.5})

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
	if int(e.kind) == 8:
		for i in range(-2, 3): shot(s, e, angle + i * 0.16)
	else: shot(s, e, angle)
	e.attack = PERIOD[int(e.kind)]

static func shot(s: RefCounted, e: Dictionary, angle: float) -> void:
	if s.hostile.size() >= 240: return
	var speed: float = 330.0 * (1.0 + minf(1.0, s.elapsed / 600.0)) * 0.30
	s.hostile.append({"pos": e.pos, "velocity": Vector2.from_angle(angle) * speed,
		"damage": float(DAMAGE[int(e.kind)]) * s.difficulty(s.elapsed, 0.12),
		"radius": 5.0, "source": int(e.kind), "age": 0.0})
	s.event.emit("enemy_shoot")
