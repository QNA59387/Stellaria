extends RefCounted
## The twenty boss patterns of docs/ai/BOSS_DESIGN.md v2 (W3, W5, W6), shared by both bosses.
## A pattern runs in three steps driven by BossFlow: `begin` (telegraph: aim, warnings on the
## ground, its own body animation, the charge darkening for heavy patterns), `fire` (when the
## telegraph ends) and `during` / `finish` (while it plays out). Every size, count, delay and
## colour comes from BossPatterns' base row times the phase rules, so later phases make every
## earlier pattern stronger without branches here; a pattern's own extra growth (design section 3,
## last column) is written next to it.
##
## Hazards it adds to the run state, all cleared with the boss: `boss_shots` (scheduled shots),
## `boss_zones` (shaped one-hit areas: ring, cross, fan, sector), `boss_fields` (lingering
## damaging circles: embers, the following pool), `boss_safe` (safe circles), `boss_clones`.

const Patterns = preload("res://scripts/combat/boss_patterns.gd")

## Pause between patterns (design section 4: 1.5 s for the mid boss); the final boss rests less.
const REST := {13: 1.5, 14: 1.0}
const MID_BOSS := 13
const FINAL_BOSS := 14
## Width of a laser hit check and how long a zone stays dangerous after it goes off.
const ZONE_FLASH := 0.35

## The phase the pattern rules use: 1..2 for the mid boss, 1..4 for the final boss.
static func phase_of(e: Dictionary) -> int:
	return int(e.phase)

static func damage(s: RefCounted, e: Dictionary, factor: float = 1.0) -> float:
	return s.BossFlow.RANGED_DAMAGE[int(e.kind)] * s.threat(0.12) * factor

static func colour(e: Dictionary) -> Color:
	return Patterns.colour(phase_of(e) + (0 if int(e.kind) == FINAL_BOSS else 1))

## Starts pattern `id`: telegraph and windup.
static func begin(s: RefCounted, e: Dictionary, id: int) -> void:
	var n := phase_of(e)
	var kind := int(e.kind)
	var telegraph := Patterns.telegraph(id, kind, n)
	var t_scale := float(s.Difficulty.value(s, "boss_telegraph"))
	if id != 28 and not is_equal_approx(t_scale, 1.0):
		telegraph = maxf(0.65, telegraph * t_scale)
	e.move = id
	e.move_n = n
	e.warning = telegraph
	e.warning_total = telegraph
	e.aim = s.nearest_pilot_pos(Vector2(e.pos))
	e.move_t = 0.0
	e.velocity = Vector2.ZERO
	e.special_lock = telegraph + 0.1
	s.BossFx.play(e, "p%d" % id, telegraph + action_time(e, id))
	if Patterns.weight_of(id) == Patterns.Weight.HEAVY: s.BossFx.charge(s, telegraph)
	match id:
		5: _plan_marks(s, e, telegraph)
		6: _plan_aoe(s, e, telegraph)
		7: _plan_safe(s, e, telegraph)
		13: pass
		17: _plan_sectors(s, e, telegraph)
		18: s.BossFlow.start_corner_sweeps(s, mini(4, n))
		20: _plan_clones(s, e, telegraph)
		21: _plan_meteors(s, e, telegraph)
		23: _plan_slashes(s, e, telegraph)
		28: _plan_imp_instakill(s, e, telegraph)
	_emit_pattern_sound(s, id)

## Pattern identity is carried by a short action cue instead of one repeated
## warning siren.  These are presentation events only and never affect timing.
static func _emit_pattern_sound(s: RefCounted, id: int) -> void:
	if id in [1, 10, 13, 15]: s.event.emit("boss_laser")
	elif id in [2, 22, 23, 24, 25]: s.event.emit("enemy_dash")
	elif id in [3, 7, 8, 11, 18]: s.event.emit("wave")
	elif id in [4, 12, 16, 17, 19, 21]: s.event.emit("blast")
	elif id in [5, 14, 20]: s.event.emit("gravity_pull")
	else: s.event.emit("teleport")

## Seconds a pattern keeps going after its telegraph.
static func action_time(e: Dictionary, id: int) -> float:
	var n := phase_of(e)
	match id:
		1: return 0.5 + 0.45 * float(Patterns.count(1, n))
		2: return 0.65
		3: return 1.6
		4: return 2.4
		5: return 0.8
		6: return 0.4 + _aoe_step(n) * float(_aoe_shapes(e).size())
		7: return _safe_time(n) * float(_safe_count(e)) + 0.3
		8: return 1.0
		9: return weak_time(n)
		10: return 0.4
		11: return 0.9 * float(Patterns.count(11, n))
		12: return 0.6
		13: return TAU / _clock_speed(n) * 0.75
		14: return 1.6
		15: return 4.0
		16: return 3.0
		17: return 3.0
		18: return 2.2
		19: return 1.4
		20: return 3.2
		21: return _meteor_gap(n) * float(METEOR_WAVES - 1) + 0.6
		22: return _curtain_gap(n) * float(_curtain_walls(n)) + 1.2
		23: return SLASH_GAP * float(Patterns.count(23, n)) + 0.9
		24: return 2.2 + (1.2 if n >= 3 else 0.0)
		25: return CLOSE_TIME + 0.6
		26: return 1.6
		27: return 5.5
		28: return 0.6
	return 0.5

## Runs while the telegraph counts down.
static func windup(s: RefCounted, e: Dictionary, dt: float) -> void:
	var id := int(e.get("move", 0))
	if id in [1, 2, 10, 12]: e.aim = s.nearest_pilot_pos(Vector2(e.pos))
	if id == 1 and int(e.kind) == FINAL_BOSS: pass # the final boss's lasers keep tracking after the telegraph (see _aimed_lasers)

## The telegraph is over: the pattern goes off.
static func fire(s: RefCounted, e: Dictionary) -> void:
	var id := int(e.move)
	var n := int(e.move_n)
	e.move_left = action_time(e, id)
	e.special_lock = e.move_left
	match id:
		1: _aimed_lasers(s, e, n)
		2: _dash(s, e, n)
		3: _stop_ring(s, e, n)
		4: e.emit_t = 0.0
		5: pass
		6: pass
		7: pass
		8: _summons(s, e, n)
		9: _open_weak_point(s, e, n)
		10: _predicted_fan(s, e, n)
		11: e.emit_t = 0.0; e.emitted = 0
		12: _splitting_orb(s, e, n)
		13: _clock_laser(s, e, n)
		14: _laser_grid(s, e, n)
		15: _following_pool(s, e, n)
		16: e.emit_t = 0.0
		17: pass
		18: pass
		19: _shield_shots(s, e, n)
		20: e.emit_t = 0.0
		21: pass
		22: e.emit_t = 0.0; e.emitted = 0
		23: pass
		24: _breach_waves(s, e, n)
		25: _closing_ring(s, e, n)
		26: _imp_summon_cutters(s, e, n)
		27: _imp_start_invuln(s, e, n)
		28: pass
	if Patterns.shake(id, n) > 0.0: s.shake.emit(Patterns.shake(id, n), 0.35 * Patterns.shake_time(n))

## Runs while the pattern plays out.
static func during(s: RefCounted, e: Dictionary, dt: float) -> void:
	var id := int(e.move)
	var n := int(e.move_n)
	e.move_t = float(e.move_t) + dt
	match id:
		2: _dash_embers(s, e, n)
		4: _spiral_step(s, e, n, dt)
		11: _shape_step(s, e, n, dt)
		16: _well_step(s, e, n, dt)
		20: _clone_step(s, e, n, dt)
		22: _curtain_step(s, e, n, dt)
		27: _imp_invuln_step(s, e, n, dt)

static func finish(s: RefCounted, e: Dictionary) -> void:
	var rest := float(REST[int(e.kind)]) * pow(Patterns.TELEGRAPH_STEP, float(phase_of(e) - 1))
	rest *= float(s.Difficulty.value(s, "boss_rest"))
	e.attack = rest
	e.move = 0
	e.special_lock = 0.0
	s.BossFx.end_charge(s)

## --- Shots ---

## A shot from `origin` at `angle`; `speed` scales the boss shot speed. Extra keys are copied in
## (a program for the shot, its radius).
static func shot(s: RefCounted, e: Dictionary, origin: Vector2, angle: float, speed: float = 1.0, extra: Dictionary = {}) -> Dictionary:
	var made: Dictionary = s.BossFlow._shot(s, e, angle, origin)
	if made.is_empty(): return made
	made.velocity *= speed
	made.colour = colour(e)
	made.owner = int(e.id)
	made.merge(extra, true)
	return made

## Shots wait in `boss_shots` until their delay: [delay, owner, origin offset, angle, speed, extra].
static func later(s: RefCounted, e: Dictionary, delay: float, angle: float, speed: float = 1.0, extra: Dictionary = {}) -> void:
	s.boss_shots.append({"delay": delay, "owner": int(e.id), "angle": angle, "speed": speed, "extra": extra})

## Steers a programmed hostile shot (called from the hostile-shot step before it moves).
static func steer(s: RefCounted, bullet: Dictionary, dt: float) -> void:
	var program := str(bullet.get("program", ""))
	var age := float(bullet.get("age", 0.0))
	match program:
		"curve":
			bullet.velocity = bullet.velocity.rotated(float(bullet.curve) * dt)
		"stop_turn":
			# Stops at each stop time for `pause` seconds, then goes on turned by `turn`.
			var stops: Array = bullet.stops
			if not stops.is_empty():
				var at := float(stops[0])
				if age >= at and age < at + float(bullet.pause):
					if not bullet.has("held"): bullet.held = bullet.velocity
					bullet.velocity = Vector2.ZERO
				elif age >= at + float(bullet.pause):
					bullet.velocity = Vector2(bullet.get("held", bullet.velocity)).rotated(float(bullet.turn))
					bullet.erase("held")
					stops.pop_front()
		"formation":
			# Keeps its place in a turning shape whose centre drifts toward where the player was.
			bullet.anchor = Vector2(bullet.anchor) + Vector2(bullet.anchor_velocity) * dt
			bullet.offset = Vector2(bullet.offset).rotated(float(bullet.spin) * dt)
			var target := Vector2(bullet.anchor) + Vector2(bullet.offset)
			bullet.velocity = (target - Vector2(bullet.pos)) / maxf(dt, 0.0001)
		"split":
			if age < float(bullet.track_time):
				var desired: float = Vector2(bullet.pos).angle_to_point(s.nearest_pilot_pos(Vector2(bullet.pos)))
				var current: float = bullet.velocity.angle()
				bullet.velocity = Vector2.from_angle(current + clampf(wrapf(desired - current, -PI, PI), -float(bullet.turn_rate) * dt, float(bullet.turn_rate) * dt)) * bullet.velocity.length()
			elif not bullet.get("done", false):
				bullet.done = true
				var owner: Dictionary = s.BossSpecial.owner(s, int(bullet.owner))
				if not owner.is_empty():
					var count := int(bullet.pieces)
					for k in count:
						shot(s, owner, bullet.pos, float(k) * TAU / float(count) + age, 1.2, {"radius": 5.0})
				s.effect.emit("blast", bullet.pos, Vector2.ZERO, 60.0)
				bullet.velocity = Vector2.ZERO
				bullet.age = 99.0 # removed by the shot step's age limit

## --- Advance (every tick, from BossFlow.advance_attacks) ---

static func advance(s: RefCounted, dt: float) -> void:
	for queued: Dictionary in s.boss_shots.duplicate():
		queued.delay = float(queued.delay) - dt
		if queued.delay > 0.0: continue
		s.boss_shots.erase(queued)
		var owner: Dictionary = s.BossSpecial.owner(s, int(queued.owner))
		if owner.is_empty(): continue
		var extra: Dictionary = queued.extra
		var origin: Vector2 = owner.pos + Vector2(extra.get("from", Vector2.ZERO))
		shot(s, owner, origin, float(queued.angle), float(queued.speed), extra)
	_advance_zones(s, dt)
	_advance_slashes(s, dt)
	for cover: Dictionary in s.boss_cover.duplicate():
		cover.life = float(cover.life) - dt
		if cover.life <= 0.0: s.boss_cover.erase(cover)
	_advance_fields(s, dt)
	_advance_safe(s, dt)
	_advance_dash_gimmicks(s, dt)
	_advance_summon_bursts(s, dt)
	for clone: Dictionary in s.boss_clones.duplicate():
		clone.life = float(clone.life) - dt
		if clone.life <= 0.0: s.boss_clones.erase(clone)

## --- #1 조준 레이저: lasers one after another along the aim. The final boss's lasers follow the
## player until the last moment (0.3 s, 0.2 s from phase 3), then lock. ---
static func _aimed_lasers(s: RefCounted, e: Dictionary, n: int) -> void:
	var count := Patterns.count(1, n) + (1 if n >= 2 and int(e.kind) == MID_BOSS else 0)
	var width := Patterns.radius(1, n) * 2.0
	var base: float = Vector2(e.pos).angle_to_point(e.aim)
	for index in count:
		var spread := (float(index) - float(count - 1) * 0.5) * 0.16
		var h: Dictionary = s.BossSpecial.beam(s, e, e.pos, Vector2(e.pos) + Vector2.from_angle(base + spread) * 1600.0, 0.10 + 0.45 * float(index), damage(s, e, 0.9), width)
		h.colour = colour(e)
		# 2026-10-24: they fire exactly where they were shown (they used to follow the ship after the warning).
	s.event.emit("boss_laser")

## Called for every boss laser before it is checked: following lasers re-aim until locked.
static func follow_laser(s: RefCounted, h: Dictionary, owner: Dictionary) -> void:
	if not h.get("follow", false): return
	if float(h.age) < float(h.delay) - float(h.lock):
		var angle: float = Vector2(owner.pos).angle_to_point(s.nearest_pilot_pos(Vector2(owner.pos))) + float(h.spread)
		h.from = owner.pos
		h.to = Vector2(owner.pos) + Vector2.from_angle(angle) * 1600.0

## --- #2 돌진: a charge that leaves burning embers; the final boss's last phase bounces off a wall
## once. Embers last 3 s (+1 s a phase) and widen 15% a phase. ---
static func _dash(s: RefCounted, e: Dictionary, n: int) -> void:
	var speed := 880.0 if int(e.kind) == MID_BOSS else 1050.0
	e.velocity = Vector2(e.pos).direction_to(e.aim) * speed * (1.0 + 0.08 * float(n - 1))
	e.dash = 0.62
	e.bounced = not (int(e.kind) == FINAL_BOSS and n >= 4)
	e.ember_t = 0.0
	s.event.emit("dash")

static func _dash_embers(s: RefCounted, e: Dictionary, n: int) -> void:
	if float(e.dash) <= 0.0: return
	if not bool(e.get("bounced", true)):
		var p: Vector2 = e.pos
		if p.x < 60.0 or p.x > 1220.0: e.velocity.x = -e.velocity.x; e.bounced = true; e.dash = 0.55; s.shake.emit(12.0, 0.3)
		elif p.y < 120.0 or p.y > 680.0: e.velocity.y = -e.velocity.y; e.bounced = true; e.dash = 0.55; s.shake.emit(12.0, 0.3)
	if float(e.move_t) - float(e.get("ember_t", 0.0)) < 0.05: return
	e.ember_t = e.move_t
	s.boss_fields.append({"owner": int(e.id), "kind": "ember", "pos": e.pos, "radius": Patterns.radius(2, n) * 0.45, "life": 3.0 + float(n - 1), "total": 3.0 + float(n - 1), "tick": 0.0, "damage": damage(s, e, 0.35)})

## --- #3 정지·전환 링: a ring that stops, turns 30 degrees and goes on (twice from phase 3). ---
static func _stop_ring(s: RefCounted, e: Dictionary, n: int) -> void:
	var count := Patterns.count(3, n)
	var stops := [0.7] if n < 3 else [0.6, 1.5]
	var base := float(e.age)
	for k in count:
		shot(s, e, e.pos, base + float(k) * TAU / float(count), 1.15, {"program": "stop_turn", "stops": stops.duplicate(), "pause": 0.6 * pow(0.85, float(n - 1)), "turn": deg_to_rad(30.0) * (1.0 if k % 2 == 0 else -1.0), "radius": 6.0})
	s.effect.emit("boss_barrage", e.pos, Vector2.ZERO, 60)

## --- #4 나선: the mid boss sends curved petals (one line, two in phase 2); the final boss turns
## a double spiral both ways with big slow and small fast shots (more arms and small shots later). ---
static func _spiral_step(s: RefCounted, e: Dictionary, n: int, dt: float) -> void:
	e.emit_t = float(e.emit_t) - dt
	if float(e.emit_t) > 0.0: return
	e.emit_t = 0.11
	var t := float(e.move_t)
	if int(e.kind) == MID_BOSS:
		for arm in n:
			shot(s, e, e.pos, t * 2.4 + float(arm) * PI, 1.0, {"program": "curve", "curve": 0.7, "radius": 6.0})
		return
	var arms := 2 + (n - 1)
	var turn := 2.2 * (1.0 + 0.2 * float(n - 1))
	for arm in arms:
		var direction := 1.0 if arm % 2 == 0 else -1.0
		var small: bool = s.rng.randf() < 0.35 + 0.12 * float(n - 1)
		shot(s, e, e.pos, direction * t * turn + float(arm) * TAU / float(arms), 1.5 if small else 0.75, {"radius": 4.0 if small else 9.0})

## --- #5 표시 폭발: circles appear one by one and all go off together. The final boss's variant marks
## where the player was. Circles 5 -> 8, bigger, sooner in later phases. ---
static func _plan_marks(s: RefCounted, e: Dictionary, telegraph: float) -> void:
	var n := phase_of(e)
	var count := mini(8, Patterns.count(5, n))
	var radius := Patterns.radius(5, n)
	var go_off := telegraph + 0.5 * pow(0.88, float(n - 1))
	for k in count:
		var appear := telegraph * float(k) / float(count)
		var at: Vector2 = s.nearest_pilot_pos(Vector2(e.pos)) + Vector2.from_angle(s.rng.randf() * TAU) * s.rng.randf_range(0.0, 170.0)
		var mark := {"owner": int(e.id), "pos": at.clamp(Vector2(70, 100), Vector2(1210, 650)), "radius": radius, "delay": go_off, "age": -0.0, "hit": false, "damage": damage(s, e, 0.9), "appear": appear, "pillar": true, "colour": colour(e)}
		if int(e.kind) == FINAL_BOSS: mark.trace = true # placed where the player stands when it appears
		s.boss_marks.append(mark)

## Final boss variant: a mark sits on the player until it appears.
static func trace_marks(s: RefCounted) -> void:
	for mark: Dictionary in s.boss_marks:
		if mark.get("trace", false) and float(mark.age) < float(mark.get("appear", 0.0)): mark.pos = s.nearest_pilot_pos(Vector2(mark.pos))

## --- #6 AoE 연속: a ring around the boss (mid boss: only this), then a cross, then a fan toward the
## player. More shapes, quicker, narrower safe gaps in later phases. ---
static func _aoe_shapes(e: Dictionary) -> Array:
	return ["ring"] if int(e.kind) == MID_BOSS else ["ring", "cross", "fan"]

static func _aoe_step(n: int) -> float:
	return 1.0 * pow(0.88, float(n - 1))

static func _plan_aoe(s: RefCounted, e: Dictionary, telegraph: float) -> void:
	var n := phase_of(e)
	var reach := Patterns.radius(6, n)
	var shapes := _aoe_shapes(e)
	for k in shapes.size():
		var zone := {"owner": int(e.id), "shape": shapes[k], "pos": e.pos, "delay": telegraph + _aoe_step(n) * float(k), "age": 0.0, "hit": false, "damage": damage(s, e, 1.0)}
		match str(shapes[k]):
			"ring": zone.inner = 70.0 * pow(0.9, float(n - 1)); zone.outer = reach * 1.6
			"cross": zone.width = 80.0 * (1.0 + 0.1 * float(n - 1)); zone.angle = s.rng.randf() * PI
			"fan": zone.angle = Vector2(e.pos).angle_to_point(s.nearest_pilot_pos(Vector2(e.pos))); zone.spread = deg_to_rad(70.0) * (1.0 + 0.1 * float(n - 1)); zone.reach = 900.0
		s.boss_zones.append(zone)

## Whether `point` is inside a zone's shape.
static func in_zone(zone: Dictionary, point: Vector2, margin: float = 8.5) -> bool:
	var offset: Vector2 = point - Vector2(zone.pos)
	match str(zone.shape):
		"ring": return offset.length() >= float(zone.inner) and offset.length() <= float(zone.outer)
		"cross":
			var a := Vector2.from_angle(float(zone.angle))
			return absf(offset.dot(a.orthogonal())) <= float(zone.width) * 0.5 or absf(offset.dot(a)) <= float(zone.width) * 0.5
		"fan":
			return offset.length() <= float(zone.reach) and absf(wrapf(offset.angle() - float(zone.angle), -PI, PI)) <= float(zone.spread) * 0.5
		"sector":
			var inside: float = wrapf(offset.angle() - float(zone.angle), -PI, PI)
			return absf(inside) <= float(zone.spread) * 0.5
		"meteor":
			return offset.length() <= float(zone.radius) + margin
		"collapse":
			# Hit unless a shelter stands between the boss and the point.
			for cover: Dictionary in zone.get("covers", []):
				var from: Vector2 = zone.pos
				var cover_at: Vector2 = cover.pos
				if from.distance_to(cover_at) >= from.distance_to(point): continue
				if Geometry2D.get_closest_point_to_segment(cover_at, from, point).distance_to(cover_at) < float(cover.radius): return false
			return true
	return false

static func _advance_zones(s: RefCounted, dt: float) -> void:
	for zone: Dictionary in s.boss_zones.duplicate():
		if s.BossSpecial.owner(s, int(zone.owner)).is_empty(): s.boss_zones.erase(zone); continue
		zone.age = float(zone.age) + dt
		if float(zone.age) >= float(zone.delay) and not zone.hit:
			zone.hit = true
			if s.is_multi_pilot():
				for p: RefCounted in s.pilots:
					if bool(p.is_alive()) and in_zone(zone, Vector2(p.hit_center()), float(p.hit_radius())): s.hurt_pilot(p, float(zone.damage))
			elif in_zone(zone, s.hit_center(), s.hit_radius()): s.hurt(float(zone.damage))
			if str(zone.shape) == "meteor": s.effect.emit("blast", zone.pos, Vector2.ZERO, float(zone.radius) * 1.3)
			s.shake.emit(6.0, 0.2)
			s.event.emit("blast")
		if float(zone.age) >= float(zone.delay) + ZONE_FLASH: s.boss_zones.erase(zone)

## --- #7 안전한 원: the screen darkens except one safe circle (the final boss: one or two that
## move); when the countdown ends everything outside takes damage. Smaller, faster, shorter later. ---
static func _safe_count(e: Dictionary) -> int:
	return 1 if int(e.kind) == MID_BOSS else (2 if phase_of(e) >= 4 else 1)

static func _safe_time(n: int) -> float:
	return 3.0 * pow(0.88, float(n - 1))

static func _plan_safe(s: RefCounted, e: Dictionary, telegraph: float) -> void:
	var n := phase_of(e)
	var radius := 150.0 * pow(0.88, float(n - 1))
	for k in _safe_count(e):
		# Away from the boss (and from another safe circle), so the safe place reads at once.
		var at := Vector2(s.rng.randf_range(260.0, 1020.0), s.rng.randf_range(220.0, 600.0))
		for attempt in 12:
			if at.distance_to(e.pos) > 250.0 and s.boss_safe.all(func(o: Dictionary) -> bool: return at.distance_to(o.pos) > 300.0): break
			at = Vector2(s.rng.randf_range(260.0, 1020.0), s.rng.randf_range(220.0, 600.0))
		var drift := Vector2.ZERO
		if int(e.kind) == FINAL_BOSS: drift = Vector2.from_angle(s.rng.randf() * TAU) * 70.0 * (1.0 + 0.2 * float(n - 1))
		s.boss_safe.append({"owner": int(e.id), "pos": at, "radius": radius, "velocity": drift, "delay": telegraph + _safe_time(n) * float(k + 1), "start": telegraph * 0.3 + _safe_time(n) * float(k), "age": 0.0, "hit": false, "damage": damage(s, e, 1.4)})

static func _advance_safe(s: RefCounted, dt: float) -> void:
	for safe: Dictionary in s.boss_safe.duplicate():
		if s.BossSpecial.owner(s, int(safe.owner)).is_empty(): s.boss_safe.erase(safe); continue
		safe.age = float(safe.age) + dt
		safe.pos = (Vector2(safe.pos) + Vector2(safe.velocity) * dt).clamp(Vector2(160, 170), Vector2(1120, 640))
		if Vector2(safe.pos).x <= 160.0 or Vector2(safe.pos).x >= 1120.0: safe.velocity.x = -safe.velocity.x
		if Vector2(safe.pos).y <= 170.0 or Vector2(safe.pos).y >= 640.0: safe.velocity.y = -safe.velocity.y
		if float(safe.age) >= float(safe.delay) and not safe.hit:
			safe.hit = true
			s.hurt_pilots_outside_circle(Vector2(safe.pos), float(safe.radius), float(safe.damage), bool(safe.get("lethal", false)))
			s.shake.emit(14.0 if bool(safe.get("lethal", false)) else 9.0, 0.35)
			s.event.emit("blast")
		if float(safe.age) >= float(safe.delay) + ZONE_FLASH: s.boss_safe.erase(safe)

## The safe circle currently counting down (empty when none).
static func active_safe(s: RefCounted) -> Array:
	return s.boss_safe.filter(func(safe: Dictionary) -> bool: return float(safe.age) >= float(safe.start) and not safe.hit)

## --- #8 소환체 연결: summoned rocks tied to the boss by lasers. Since 2026-10-22 (user request) a rock has 100 health and stays:
## every cast adds more, up to LINK_ROCK_CAP alive at once, and each one bursts into shots every 6 s until it is destroyed. ---
const LINK_ROCK_HEALTH := 100.0
const LINK_ROCK_CAP := 20

static func _summons(s: RefCounted, e: Dictionary, n: int) -> void:
	var count := Patterns.count(8, n)
	var alive: int = s.enemies.filter(func(x: Dictionary) -> bool: return x.has("burst_timer") and x.hp > 0).size()
	count = mini(count, LINK_ROCK_CAP - alive)
	for k in count:
		var angle: float = float(k) * TAU / float(count) + s.rng.randf() * 0.4
		var at := (Vector2(640, 380) + Vector2.from_angle(angle) * 300.0).clamp(Vector2(80, 130), Vector2(1200, 640))
		if s.enemies.size() >= 24: break
		var child: Dictionary = s.spawn_enemy(at, 0)
		child.speed = 0.0; child.velocity = Vector2.ZERO
		child.max_hp = LINK_ROCK_HEALTH; child.hp = child.max_hp; child.boss_summoned = true
		child.burst_timer = 6.0; child.burst_total = 6.0; child.burst_count = 8 + 2 * (n - 1); child.burst_owner = int(e.id)
		var h: Dictionary = s.BossSpecial.beam(s, e, e.pos, child.pos, 0.4, damage(s, e, 0.6), 14)
		h.tether = true; h.child_uid = int(child.id); h.hit_cooldown = 0.0
	s.event.emit("boss_skill")

static func _advance_summon_bursts(s: RefCounted, dt: float) -> void:
	for child: Dictionary in s.enemies.duplicate():
		if not child.has("burst_timer") or child.hp <= 0: continue
		child.burst_timer = float(child.burst_timer) - dt
		if float(child.burst_timer) > 0.0: continue
		var owner: Dictionary = s.BossSpecial.owner(s, int(child.burst_owner))
		if not owner.is_empty():
			var count := int(child.burst_count)
			for k in count: shot(s, owner, child.pos, float(k) * TAU / float(count), 1.1, {"radius": 6.0})
			s.effect.emit("blast", child.pos, Vector2.ZERO, 80.0)
			child.burst_timer = float(child.burst_total) # it stays and bursts again
		else:
			s.enemies.erase(child) # its boss is gone: the rock goes too (not a kill)

## --- #9 약점 노출: the shell opens (mid boss: the core; final boss: the eye) for 2.5 s; damage
## taken is 1.5x. Shorter but with a bigger multiplier in later phases. ---
static func weak_time(n: int) -> float:
	return 2.5 * pow(0.9, float(n - 1))

static func _open_weak_point(s: RefCounted, e: Dictionary, n: int) -> void:
	e.weak = weak_time(n)
	e.weak_mult = 1.5 + 0.15 * float(n - 1)
	e.velocity = Vector2.ZERO

## Damage multiplier for hits on boss `e` (1 unless its weak point is open).
static func weak_multiplier(e: Dictionary) -> float:
	return float(e.get("weak_mult", 1.5)) if float(e.get("weak", 0.0)) > 0.0 else 1.0

## --- #10 예측 조준 부채꼴: a fan of shots aimed where the player is heading (9 -> 13 shots). ---
static func _predicted_fan(s: RefCounted, e: Dictionary, n: int) -> void:
	var ahead: Vector2 = s.nearest_pilot_pos(Vector2(e.pos)) + s.nearest_pilot_vel(Vector2(e.pos)) * 0.45
	var base: float = Vector2(e.pos).angle_to_point(ahead)
	var count := Patterns.count(10, n)
	var spread := 0.9 * (1.0 + 0.15 * float(n - 1))
	for k in count:
		shot(s, e, e.pos, base + spread * (float(k) / float(maxi(1, count - 1)) - 0.5), 1.35, {"radius": 6.0})
	s.event.emit("enemy_shoot")

## --- #11 도형 탄막: squares, stars and crosses of shots form round the boss, then drift toward the
## player turning. More shapes, faster turn later. ---
static func _shape_points(kind: int) -> Array:
	var points: Array = []
	match kind % 3:
		0: # square
			for side in 4:
				for k in 4: points.append(Vector2(-1.0 + 0.5 * float(k), -1.0).rotated(float(side) * PI * 0.5))
		1: # star
			for k in 10: points.append(Vector2.from_angle(float(k) * TAU / 10.0) * (1.0 if k % 2 == 0 else 0.45))
		2: # cross
			for k in range(-3, 4):
				points.append(Vector2(float(k) / 3.0, float(k) / 3.0))
				if k != 0: points.append(Vector2(float(k) / 3.0, -float(k) / 3.0))
	return points

static func _shape_step(s: RefCounted, e: Dictionary, n: int, dt: float) -> void:
	e.emit_t = float(e.emit_t) - dt
	if float(e.emit_t) > 0.0 or int(e.emitted) >= Patterns.count(11, n): return
	e.emit_t = 0.9
	var index := int(e.emitted)
	e.emitted = index + 1
	var size := Patterns.radius(11, n)
	var start: Vector2 = Vector2(e.pos) + Vector2.from_angle(float(index) * 2.1) * 40.0
	var drift: Vector2 = start.direction_to(s.nearest_pilot_pos(start)) * 95.0 * (1.0 + 0.1 * float(n - 1))
	for p: Vector2 in _shape_points(index):
		var made := shot(s, e, start + p * size, 0.0, 1.0, {"program": "formation", "anchor": start, "anchor_velocity": drift, "offset": p * size, "spin": 1.1 * (1.0 + 0.2 * float(n - 1)), "radius": 6.0})
		if not made.is_empty(): made.velocity = Vector2.ZERO

## --- #12 추적 분열구: a big slow orb that follows the player for a while, then bursts into shots
## (8 -> 12 pieces, faster tracking later). ---
static func _splitting_orb(s: RefCounted, e: Dictionary, n: int) -> void:
	var base: float = Vector2(e.pos).angle_to_point(s.nearest_pilot_pos(Vector2(e.pos)))
	shot(s, e, e.pos, base, 0.85 * (1.0 + 0.1 * float(n - 1)), {"program": "split", "track_time": 3.2, "turn_rate": 1.3 * (1.0 + 0.2 * float(n - 1)), "pieces": Patterns.count(12, n), "radius": Patterns.radius(12, n) * 0.5, "orb": true})

## --- #13 시계 레이저: a laser from the boss sweeps round like a clock hand; part of it is missing
## (a gap to slip through). Faster, narrower gap later. ---
static func _clock_speed(n: int) -> float:
	return 1.3 * (1.0 + 0.15 * float(n - 1))

## 2026-10-23 (user request): no gap and no cover any more. The beam sweeps one arc of CLOCK_ARC, which is shown first as a fan of danger
## lines (CLOCK_WARN s); the ship gets out of the fan.
const CLOCK_ARC := 3.7 # about 210 degrees
const CLOCK_WARN := 1.1
static func _clock_laser(s: RefCounted, e: Dictionary, n: int) -> void:
	var h: Dictionary = s.BossSpecial.beam(s, e, e.pos, e.pos, CLOCK_WARN, damage(s, e, 0.8), Patterns.radius(13, n) * 2.0)
	var turn := 1.0 if s.rng.randf() < 0.5 else -1.0
	h.rotating = true
	# The ship stands a third of the way into the sweep, so it has to move.
	h.start = Vector2(e.pos).angle_to_point(s.nearest_pilot_pos(Vector2(e.pos))) - turn * CLOCK_ARC * 0.33
	h.speed = _clock_speed(n) * turn; h.hit_cooldown = 0.0
	h.clock = true; h.arc = CLOCK_ARC; h.until = CLOCK_WARN + CLOCK_ARC / absf(float(h.speed))
	h.gap_from = 0.0; h.gap_to = 0.0
	h.colour = colour(e)

## True when a cover stands between `from` and `point` (the beam is stopped before it gets there).
static func covered(s: RefCounted, from: Vector2, point: Vector2) -> bool:
	for cover: Dictionary in s.boss_cover:
		var at: Vector2 = cover.pos
		if from.distance_to(at) >= from.distance_to(point): continue
		var nearest := Geometry2D.get_closest_point_to_segment(at, from, point)
		if nearest.distance_to(at) < float(cover.radius): return true
	return false

## --- #14 레이저 격자: lasers in columns, then rows (more lines, less delay later). ---
static func _laser_grid(s: RefCounted, e: Dictionary, n: int) -> void:
	var lines := Patterns.count(14, n)
	var hurt := damage(s, e, 1.1)
	var shift: float = s.rng.randf_range(-60.0, 60.0)
	var gap := 0.5 * pow(0.88, float(n - 1))
	var area: Rect2 = s.attack_rect()
	for k in lines:
		var x := area.position.x + area.size.x * (float(k) + 0.5) / float(lines) + shift
		var h: Dictionary = s.BossSpecial.beam(s, e, Vector2(x, area.end.y), Vector2(x, area.position.y), 0.6, hurt, Patterns.radius(14, n) * 2.0)
		h.colour = colour(e)
	for k in maxi(2, lines - 2):
		var y := area.position.y + area.size.y * (float(k) + 0.5) / float(maxi(2, lines - 2))
		var h: Dictionary = s.BossSpecial.beam(s, e, Vector2(area.position.x, y), Vector2(area.end.x, y), 0.6 + gap + 0.5, hurt, Patterns.radius(14, n) * 2.0)
		h.colour = colour(e)

## --- #15 따라오는 장판: an orb of light follows the player; since 2026-10-23 (user request) it does not burn every tick but charges for
## POOL_CHARGE s, bursts (hurting whoever is inside), and charges again; 15% faster than before. ---
const POOL_CHARGE := 0.5
static func _following_pool(s: RefCounted, e: Dictionary, n: int) -> void:
	s.boss_fields.append({"owner": int(e.id), "kind": "follow", "pos": Vector2(e.pos), "radius": Patterns.radius(15, n), "speed": 150.0 * 1.15 * (1.0 + 0.15 * float(n - 1)), "life": action_time(e, 15), "total": action_time(e, 15), "tick": 0.6, "charge": 0.0, "damage": damage(s, e, 0.9)})

static func _advance_fields(s: RefCounted, dt: float) -> void:
	for field: Dictionary in s.boss_fields.duplicate():
		if s.BossSpecial.owner(s, int(field.owner)).is_empty(): s.boss_fields.erase(field); continue
		field.life = float(field.life) - dt
		if field.life <= 0.0: s.boss_fields.erase(field); continue
		if str(field.kind) == "follow":
			field.pos = Vector2(field.pos).move_toward(s.nearest_pilot_pos(Vector2(field.pos)), float(field.speed) * dt)
			field.charge = float(field.get("charge", 0.0)) + dt
			if float(field.charge) >= POOL_CHARGE:
				field.charge = 0.0
				s.effect.emit("boss_phase", field.pos, Vector2.ZERO, float(field.radius))
				if s.is_multi_pilot():
					for p: RefCounted in s.pilots:
						if bool(p.is_alive()) and Vector2(field.pos).distance_to(Vector2(p.hit_center())) < float(field.radius) + float(p.hit_radius()) and not s.Synergy.status_warded(p):
							s.hurt_pilot(p, float(field.damage))
				elif Vector2(field.pos).distance_to(s.hit_center()) < float(field.radius) + s.hit_radius() and not s.Synergy.status_warded(s):
					s.hurt(float(field.damage))
			continue
		field.tick = maxf(0.0, float(field.tick) - dt)
		if float(field.tick) <= 0.0:
			# Burning ground is a status effect: 상태 이상 차단 (방벽) ignores it while the shield holds.
			if s.is_multi_pilot():
				var hit_f := false
				for p: RefCounted in s.pilots:
					if bool(p.is_alive()) and Vector2(field.pos).distance_to(Vector2(p.hit_center())) < float(field.radius) + float(p.hit_radius()):
						if not s.Synergy.status_warded(p): s.hurt_pilot(p, float(field.damage))
						hit_f = true
				if hit_f: field.tick = 0.5
			elif Vector2(field.pos).distance_to(s.hit_center()) < float(field.radius) + s.hit_radius():
				if not s.Synergy.status_warded(s): s.hurt(float(field.damage))
				field.tick = 0.5

## --- #16 중력 우물: the eye pulls the player in while its plates turn and throw shots (stronger
## pull, more shots later). ---
static func _well_step(s: RefCounted, e: Dictionary, n: int, dt: float) -> void:
	var pull := 120.0 * (1.0 + 0.2 * float(n - 1))
	s.pull_all_pilots(Vector2(e.pos), pull * dt)
	e.emit_t = float(e.emit_t) - dt
	if float(e.emit_t) > 0.0: return
	e.emit_t = 3.0 / float(Patterns.count(16, n))
	var base := float(e.move_t) * 1.6
	for k in 4: shot(s, e, Vector2(e.pos) + Vector2.from_angle(base + float(k) * PI * 0.5) * float(e.radius) * 1.4, base + float(k) * PI * 0.5, 1.0, {"radius": 6.0})

## --- #17 지형 붕괴 (2026-10-23, replaces 구역 소멸 at the user's request): the boss raises COLLAPSE_COVERS shelters and slowly charges a
## collapse of the whole field; when it goes off, everything not in a shelter's shadow (seen from the boss) is hit. ---
const COLLAPSE_COVERS := 2
const COLLAPSE_CHARGE := 2.6
static func _plan_sectors(s: RefCounted, e: Dictionary, telegraph: float) -> void:
	var covers: Array = []
	var area: Rect2 = s.attack_rect().grow(-90.0)
	for k in COLLAPSE_COVERS:
		var at := Vector2.ZERO
		for attempt in 12:
			at = Vector2(s.rng.randf_range(area.position.x, area.end.x), s.rng.randf_range(area.position.y, area.end.y))
			var apart := true
			for other: Dictionary in covers:
				if at.distance_to(other.pos) < 260.0: apart = false
			if at.distance_to(e.pos) > 200.0 and apart: break
		var life: float = telegraph + COLLAPSE_CHARGE + 0.6
		var shelter := {"pos": at, "radius": 46.0, "life": life, "total": life}
		s.boss_cover.append(shelter)
		covers.append(shelter)
	s.boss_zones.append({"owner": int(e.id), "shape": "collapse", "pos": Vector2(e.pos), "covers": covers, "field": s.field, "delay": telegraph + COLLAPSE_CHARGE, "age": 0.0, "hit": false, "damage": damage(s, e, 1.6)})

## --- #19 방패 사격: shield plates leave the eye and fire lasers outward along their arcs. ---
static func _shield_shots(s: RefCounted, e: Dictionary, n: int) -> void:
	var plates: Array = e.get("plates", [])
	var living: Array = []
	for i in plates.size():
		if float(plates[i]) > 0.0: living.append(i)
	if living.is_empty():
		for i in 8: living.append(i)
	var count := mini(living.size(), Patterns.count(19, n) + (n - 1))
	for k in count:
		var index: int = living[(k * living.size()) / maxi(1, count)]
		var arc: Array = s.SpecialEnemies.eye_plate_arc(float(e.age), index)
		var angle: float = arc[0]
		var h: Dictionary = s.BossSpecial.beam(s, e, Vector2(e.pos) + Vector2.from_angle(angle) * float(e.radius) * 1.5, Vector2(e.pos) + Vector2.from_angle(angle) * 1600.0, 0.5 + 0.1 * float(k), damage(s, e, 0.9), Patterns.radius(19, n) * 2.0)
		h.colour = colour(e)

## --- #20 분신: the boss splits into clones (3 -> 5); only the real one fires. Hitting a clone opens
## the weak point. ---
static func _plan_clones(s: RefCounted, e: Dictionary, telegraph: float) -> void:
	var n := phase_of(e)
	var count := 3 + (n - 3) * 2 if n >= 3 else 3
	count = clampi(count, 3, 5)
	var real: int = s.rng.randi_range(0, count - 1)
	var spots: Array = []
	# Round the middle of the field, clear of the boss bar at the top.
	for k in count:
		var d := Vector2.from_angle(float(k) * TAU / float(count) - PI * 0.5)
		spots.append(s.field.get_center() + Vector2(0, 15) * s.field_k() + Vector2(d.x * 300.0, d.y * 140.0) * s.field_k()) # wide and flat: clear of the bar and the HUD
	for k in count:
		if k == real:
			e.pos = spots[k]
			continue
		s.boss_clones.append({"owner": int(e.id), "pos": spots[k], "life": telegraph + action_time(e, 20), "reveal": telegraph * pow(0.85, float(n - 3))})

static func _clone_step(s: RefCounted, e: Dictionary, n: int, dt: float) -> void:
	# Hitting a clone: it bursts and the boss's weak point opens.
	for clone: Dictionary in s.boss_clones.duplicate():
		for bullet: Dictionary in s.bullets.duplicate():
			if Vector2(bullet.pos).distance_to(clone.pos) < float(e.radius) * 0.8:
				s.bullets.erase(bullet)
				s.boss_clones.clear()
				_open_weak_point(s, e, n)
				s.effect.emit("blast", clone.pos, Vector2.ZERO, 80.0)
				return
	e.emit_t = float(e.emit_t) - dt
	if float(e.emit_t) > 0.0: return
	e.emit_t = 0.7
	var count := 14 + 2 * (n - 3)
	for k in count: shot(s, e, e.pos, float(e.move_t) + float(k) * TAU / float(count), 1.0, {"radius": 6.0})

## --- #21 유성 낙하 (final boss only): stars fall in three waves; each lands on a marked circle, one
## of every wave on the player. More and bigger stars, quicker waves later. Kept inside the arena. ---
const METEOR_WAVES := 3

static func _meteor_gap(n: int) -> float:
	return 0.75 * pow(0.88, float(n - 1))

static func _plan_meteors(s: RefCounted, e: Dictionary, telegraph: float) -> void:
	var n := phase_of(e)
	var count := Patterns.count(21, n)
	var radius := Patterns.radius(21, n)
	var room: float = maxf(120.0, float(s.boss_arena_radius) * s.field_k() - radius - 30.0)
	for wave in METEOR_WAVES:
		for k in count:
			var area: Rect2 = s.attack_rect().grow(-60.0)
			var at: Vector2 = s.nearest_pilot_pos(Vector2(e.pos)) if k == 0 else Vector2(s.rng.randf_range(area.position.x, area.end.x), s.rng.randf_range(area.position.y, area.end.y))
			at = s.BossSpecial.CENTER + (at - s.BossSpecial.CENTER).limit_length(room)
			at = at.clamp(area.position, area.end)
			var land := telegraph + _meteor_gap(n) * float(wave) + 0.06 * float(k)
			s.boss_zones.append({"owner": int(e.id), "shape": "meteor", "pos": at, "radius": radius, "delay": land, "shown": maxf(0.0, land - 1.1), "age": 0.0, "hit": false, "damage": damage(s, e, 1.0), "tilt": s.rng.randf_range(-0.5, 0.5)})

## --- #22 탄막 커튼 (final boss only): walls of shots sweep across the field from the edges, one
## after another from different sides, each with one gap to slip through (narrower, more walls later). ---
const CURTAIN_WIDTH := 14.0
const CURTAIN_ARM := 0.35 # a short glow at the edge before it moves

static func _curtain_gap(n: int) -> float:
	return 0.9 * pow(0.88, float(n - 1))

static func _curtain_walls(n: int) -> int:
	return 3 if n < 4 else 4

static func _curtain_step(s: RefCounted, e: Dictionary, n: int, dt: float) -> void:
	e.emit_t = float(e.emit_t) - dt
	if float(e.emit_t) > 0.0 or int(e.emitted) >= _curtain_walls(n): return
	e.emit_t = _curtain_gap(n)
	var index := int(e.emitted)
	e.emitted = index + 1
	var side: int = [0, 1, 2, 0][index % 4] # 0 from the top, 1 from the left, 2 from the right
	var hole := 150.0 * pow(0.9, float(n - 1))
	var area: Rect2 = s.attack_rect()
	var across := area.size.x if side == 0 else area.size.y
	var c_target: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var player_at: float = c_target.x - area.position.x if side == 0 else c_target.y - area.position.y
	var hole_at := clampf(player_at + s.rng.randf_range(-160.0, 160.0), hole, across - hole)
	# 2026-10-29 (user, performance): one sweeping laser wall with its gap instead of ~50 shots a wall (up to 200 live shots on
	# a slow laptop). Same speed, damage and gap as the shots had; a dash does not carry the ship through it.
	var dir := Vector2.DOWN if side == 0 else (Vector2.RIGHT if side == 1 else Vector2.LEFT)
	var speed: float = s.BossFlow.BULLET_BASE_SPEED * (1.0 + minf(1.0, s.elapsed / 600.0)) * 0.30 * (0.9 + 0.08 * float(n - 1))
	s.boss_waves.append({"owner": int(e.id), "area": area, "dir": dir, "along": 0.0, "arm": CURTAIN_ARM, "hit": false,
		"damage": damage(s, e), "width": CURTAIN_WIDTH, "speed": speed, "curtain": true, "colour": colour(e),
		"gap_from": hole_at - hole * 0.5, "gap_to": hole_at + hole * 0.5})
	s.event.emit("enemy_shoot")

## --- #24 돌파 파도 and #25 수렴 고리 (user request 2026-10-22): hazards you get past by dashing through them; while the ship dashes
## (`dash_time` > 0) they cannot touch it. The wave is a wide wall of light that arms for a moment at one edge, then sweeps across
## the whole field faster than the ship can fly (later phases send a second one from the other side); the ring closes on the place
## the ship was, too fast to fly out of. Both say "대쉬" on them so a first-time player knows what to do. ---
const WAVE_WIDTH := 150.0
const WAVE_SPEED := 560.0
const WAVE_ARM := 0.9
const CLOSE_TIME := 1.25
const RING_START := 250.0
const RING_WIDTH := 26.0

static func _breach_waves(s: RefCounted, e: Dictionary, n: int) -> void:
	var area: Rect2 = s.attack_rect()
	var horizontal: bool = s.rng.randf() < 0.5
	var forward: bool = s.rng.randf() < 0.5
	for k in (2 if n >= 3 else 1):
		var flip: bool = forward if k == 0 else not forward
		var dir := (Vector2.RIGHT if flip else Vector2.LEFT) if horizontal else (Vector2.DOWN if flip else Vector2.UP)
		var start: float = -WAVE_WIDTH * 0.5
		s.boss_waves.append({"owner": int(e.id), "area": area, "dir": dir, "along": start, "arm": WAVE_ARM + 1.2 * float(k), "hit": false, "damage": damage(s, e, 1.6), "width": WAVE_WIDTH})

static func _closing_ring(s: RefCounted, e: Dictionary, n: int) -> void:
	s.boss_rings.append({"owner": int(e.id), "pos": s.nearest_pilot_pos(Vector2(e.pos)), "radius": RING_START * (1.0 + 0.1 * float(n - 1)), "start": RING_START * (1.0 + 0.1 * float(n - 1)), "age": 0.0, "hit": false, "damage": damage(s, e, 1.4)})

## How far along its direction a wave has to travel to leave the field.
static func wave_length(wave: Dictionary) -> float:
	var area: Rect2 = wave.area
	return (area.size.x if absf(Vector2(wave.dir).x) > 0.5 else area.size.y) + float(wave.width)

## The middle line of a wave as two points across the field.
static func wave_line(wave: Dictionary) -> Array:
	var area: Rect2 = wave.area
	var dir: Vector2 = wave.dir
	var along := float(wave.along)
	if absf(dir.x) > 0.5:
		var x := area.position.x + along if dir.x > 0.0 else area.end.x - along
		return [Vector2(x, area.position.y), Vector2(x, area.end.y)]
	var y := area.position.y + along if dir.y > 0.0 else area.end.y - along
	return [Vector2(area.position.x, y), Vector2(area.end.x, y)]

static func _advance_dash_gimmicks(s: RefCounted, dt: float) -> void:
	var dashing: bool = float(s.dash_time) > 0.0
	for wave: Dictionary in s.boss_waves.duplicate():
		if s.BossSpecial.owner(s, int(wave.owner)).is_empty(): s.boss_waves.erase(wave); continue
		if float(wave.arm) > 0.0:
			wave.arm = float(wave.arm) - dt
			continue
		wave.along = float(wave.along) + float(wave.get("speed", WAVE_SPEED)) * dt
		if float(wave.along) > wave_length(wave):
			s.boss_waves.erase(wave)
			continue
		var curtain: bool = wave.get("curtain", false)
		if s.is_multi_pilot():
			var line := wave_line(wave)
			var w_set: Dictionary = wave.get("hit_pilots", {})
			for p: RefCounted in s.pilots:
				var pi := int(p.index)
				if not bool(p.is_alive()) or w_set.has(pi) or (not curtain and float(p.dash_time) > 0.0): continue
				var pos_p := Vector2(p.pos)
				var nearest := Geometry2D.get_closest_point_to_segment(pos_p, line[0], line[1])
				if curtain:
					var area: Rect2 = wave.area
					var at: float = (pos_p.x - area.position.x) if absf(Vector2(wave.dir).y) > 0.5 else (pos_p.y - area.position.y)
					if at - float(p.hit_radius()) > float(wave.gap_from) and at + float(p.hit_radius()) < float(wave.gap_to): nearest = Vector2.INF
				if nearest != Vector2.INF and nearest.distance_to(Vector2(p.hit_center())) < float(wave.width) * 0.5 + float(p.hit_radius()):
					s.hurt_pilot(p, float(wave.damage))
					w_set[pi] = true
			wave.hit_pilots = w_set
		elif not bool(wave.hit) and (curtain or not dashing):
			var line := wave_line(wave)
			var nearest := Geometry2D.get_closest_point_to_segment(s.player, line[0], line[1])
			if curtain:
				# Inside the gap the wall misses (the gap is measured along the wall from the area's corner).
				var area: Rect2 = wave.area
				var at: float = (s.player.x - area.position.x) if absf(Vector2(wave.dir).y) > 0.5 else (s.player.y - area.position.y)
				if at - s.hit_radius() > float(wave.gap_from) and at + s.hit_radius() < float(wave.gap_to): nearest = Vector2.INF
			if nearest != Vector2.INF and nearest.distance_to(s.hit_center()) < float(wave.width) * 0.5 + s.hit_radius():
				wave.hit = true
				s.hurt(float(wave.damage))
	for ring: Dictionary in s.boss_rings.duplicate():
		if s.BossSpecial.owner(s, int(ring.owner)).is_empty(): s.boss_rings.erase(ring); continue
		ring.age = float(ring.age) + dt
		var u := clampf(float(ring.age) / CLOSE_TIME, 0.0, 1.0)
		ring.radius = float(ring.start) * (1.0 - u * u)
		if s.is_multi_pilot():
			var r_set: Dictionary = ring.get("hit_pilots", {})
			for p: RefCounted in s.pilots:
				var pi := int(p.index)
				if not bool(p.is_alive()) or r_set.has(pi) or float(p.dash_time) > 0.0: continue
				var pos_p := Vector2(p.pos)
				var off := absf(pos_p.distance_to(ring.pos) - float(ring.radius))
				var inside_at_end := u >= 1.0 and pos_p.distance_to(ring.pos) < 40.0
				if off < RING_WIDTH * 0.5 + float(p.hit_radius()) or inside_at_end:
					s.hurt_pilot(p, float(ring.damage))
					r_set[pi] = true
			ring.hit_pilots = r_set
		elif not bool(ring.hit) and not dashing:
			var off := absf(Vector2(s.player).distance_to(ring.pos) - float(ring.radius))
			var inside_at_end := u >= 1.0 and Vector2(s.player).distance_to(ring.pos) < 40.0
			if off < RING_WIDTH * 0.5 + s.hit_radius() or inside_at_end:
				ring.hit = true
				s.hurt(float(ring.damage))
		if u >= 1.0 and float(ring.age) > CLOSE_TIME + 0.3: s.boss_rings.erase(ring)

## --- The cover of #13 ---
const COVER_DISTANCE := 70.0
const COVER_RADIUS := 34.0

## --- #23 구역 절단 (final boss): the cutter comes in from beyond the edge and slashes straight across
## the field, lane after lane (vertical, horizontal, the two diagonals in turn; the last one through
## the ship), and leaves on the far side. Each lane shows first; the cut hurts where it passes.
## Since P2-02 (2026-12-12, plan BOSS-FINAL-MINI-REAL) every cut is ridden by a real scaled 차원 추격자 (kind 26), made by the
## rule of the half-health mini cutters (BossSpecial.make_cutter: one health, cannot be targeted, still catches shots, goes with
## its boss): it appears where its lane comes in over the edge as the lane's warning shows, waits there facing along the lane,
## dashes along that lane alone at the cut's speed and is gone once it has left the far side. Its body is what hurts -- once a
## cut, an ordinary hit (shield first, never lethal by itself) -- not the scar it leaves. The pattern's ending, the boss being
## interrupted or going takes its cutters with it (keeps_cut). ---
const SLASH_GAP := 0.55
const SLASH_TIME := 0.32
const SLASH_LINGER := 0.45

static func _plan_slashes(s: RefCounted, e: Dictionary, telegraph: float) -> void:
	var n := phase_of(e)
	var count := Patterns.count(23, n)
	var width := Patterns.radius(23, n)
	var area: Rect2 = s.attack_rect()
	var margin := 160.0
	for k in count:
		var kind_of := k % 4
		var through: Vector2 = s.nearest_pilot_pos(Vector2(e.pos)) if k == count - 1 else Vector2(s.rng.randf_range(area.position.x + 120.0, area.end.x - 120.0), s.rng.randf_range(area.position.y + 100.0, area.end.y - 100.0))
		var direction := [Vector2.DOWN, Vector2.RIGHT, Vector2(1, 1).normalized(), Vector2(1, -1).normalized()][kind_of] as Vector2
		if k % 2 == 1: direction = -direction
		var reach := area.size.length() * 0.75 + margin
		var slash := {"owner": int(e.id), "id": int(e.id) * 100 + k, "from": through - direction * reach, "to": through + direction * reach, "width": width, "start": telegraph * 0.5 + SLASH_GAP * float(k) * 0.5, "at": telegraph + SLASH_GAP * float(k), "age": 0.0, "hit": false, "damage": damage(s, e, 1.2)}
		# Where along the lane (0..1) the cutter waits, just inside the edge it comes over, and where it has left the far side.
		var body := slash_cutter_radius(slash)
		var inside := _clip(slash.from, slash.to, Rect2(s.field).grow(-body * 0.5))
		if inside.x < 0.0: inside = _clip(slash.from, slash.to, Rect2(s.field))
		var gone := _clip(slash.from, slash.to, Rect2(s.field).grow(body * 1.3))
		slash.enter_t = inside.x if inside.x >= 0.0 else 0.5
		slash.leave_t = gone.y if gone.x >= 0.0 else 1.0
		s.boss_slashes.append(slash)

## The part of segment a-b inside `box`, as (t_in, t_out) along it, or (-1, -1) when it misses the box.
static func _clip(a: Vector2, b: Vector2, box: Rect2) -> Vector2:
	var t_in := 0.0
	var t_out := 1.0
	var d := b - a
	for axis in 2:
		var low: float = box.position[axis]
		var high: float = box.end[axis]
		if absf(d[axis]) < 0.0001:
			if a[axis] < low or a[axis] > high: return Vector2(-1.0, -1.0)
			continue
		var t1: float = (low - a[axis]) / d[axis]
		var t2: float = (high - a[axis]) / d[axis]
		t_in = maxf(t_in, minf(t1, t2))
		t_out = minf(t_out, maxf(t1, t2))
	if t_in > t_out: return Vector2(-1.0, -1.0)
	return Vector2(t_in, t_out)

## The visible size of the scaled-down 차원 추격자 that rides each cut (drawn half-width: the warning band shows this). Until
## 2026-12-11 the body was drawn this big but only a thinner lane hurt, so it could pass over the ship without a scratch (user report).
static func slash_blade_radius(slash: Dictionary) -> float:
	return maxf(56.0, float(slash.width) * 0.75)

## The cutter's hit circle: World draws a meteor DRAW_SCALE (1.18) times its radius, so this is the body it shows.
static func slash_cutter_radius(slash: Dictionary) -> float:
	return slash_blade_radius(slash) * 0.85

## Where the cutter's head is along slash `slash` now (0..1), or -1 before it starts.
static func slash_progress(slash: Dictionary) -> float:
	var since := float(slash.age) - float(slash.at)
	if since < 0.0: return -1.0
	return clampf(since / SLASH_TIME, 0.0, 1.0)

## The cutter riding `slash`, or {} (not made yet, or gone).
static func slash_cutter(s: RefCounted, slash: Dictionary) -> Dictionary:
	var id := int(slash.get("cutter", -1))
	if id < 0: return {}
	for enemy: Dictionary in s.enemies:
		if int(enemy.id) == id: return enemy
	return {}

## False once the cut `cutter` rides is gone (pattern over, boss interrupted, slashes cleared): the cutter goes too
## (SpecialEnemies.step asks every tick it is not held).
static func keeps_cut(s: RefCounted, cutter: Dictionary) -> bool:
	for slash: Dictionary in s.boss_slashes:
		if int(slash.get("cutter", -1)) == int(cutter.id): return true
	return false

static func _drop_cutter(s: RefCounted, slash: Dictionary) -> void:
	var cutter := slash_cutter(s, slash)
	if not cutter.is_empty(): s.enemies.erase(cutter)
	slash.cutter = -2 # made and gone: never made again

static func _advance_slashes(s: RefCounted, dt: float) -> void:
	for slash: Dictionary in s.boss_slashes.duplicate():
		var boss: Dictionary = s.BossSpecial.owner(s, int(slash.owner))
		if boss.is_empty():
			_drop_cutter(s, slash)
			s.boss_slashes.erase(slash)
			continue
		slash.age = float(slash.age) + dt
		var from: Vector2 = slash.from
		var to: Vector2 = slash.to
		var cutter := slash_cutter(s, slash)
		if not slash.has("cutter") and float(slash.age) >= float(slash.start):
			# Its lane starts to show: the cutter comes over the edge and waits there, facing along the lane (its velocity points
			# the way it will go; nothing moves it but this).
			cutter = s.BossSpecial.make_cutter(s, int(boss.id), from.lerp(to, float(slash.enter_t)), slash_cutter_radius(slash), "slash")
			cutter.mc_stage = "aim"
			cutter.aim = to
			cutter.velocity = from.direction_to(to) * from.distance_to(to) / SLASH_TIME
			slash.cutter = int(cutter.id)
		var p := slash_progress(slash)
		if p >= 0.0 and not cutter.is_empty():
			var was: Vector2 = cutter.pos
			var now := from.lerp(to, maxf(p, float(slash.enter_t)))
			cutter.mc_stage = "dash"
			cutter.dash = 1.0
			cutter.pos = now
			s.SpecialEnemies.push_rush_trail(s, cutter)
			# Its body hurts once a cut, along the way it went this tick (it crosses the field in a few ticks).
			if s.is_multi_pilot():
				var s_set: Dictionary = slash.get("hit_pilots", {})
				for pilot: RefCounted in s.pilots:
					var pi := int(pilot.index)
					if not bool(pilot.is_alive()) or s_set.has(pi): continue
					if Geometry2D.get_closest_point_to_segment(Vector2(pilot.hit_center()), was, now).distance_to(Vector2(pilot.hit_center())) < float(cutter.radius) + float(pilot.hit_radius()):
						s_set[pi] = true
						s.hurt_pilot(pilot, float(slash.damage))
				slash.hit_pilots = s_set
			elif not slash.hit and Geometry2D.get_closest_point_to_segment(s.hit_center(), was, now).distance_to(s.hit_center()) < float(cutter.radius) + s.hit_radius():
				slash.hit = true
				s.hurt(float(slash.damage))
			if p >= float(slash.leave_t) or p >= 1.0:
				slash.hit = true
				_drop_cutter(s, slash)
		if p >= 0.0 and p < 1.0 and float(slash.get("cut_t", -1.0)) < 0.0:
			slash.cut_t = 0.0
			s.shake.emit(8.0, 0.25)
			s.event.emit("dash")
		if float(slash.age) > float(slash.at) + SLASH_TIME + SLASH_LINGER:
			_drop_cutter(s, slash)
			s.boss_slashes.erase(slash)

# --- P4-05 Impossible Final Boss Signature Patterns (#26 Summon Cutters, #27 Invuln + Dash-Parry Orbs, #28 Void Instakill) ---

static func _imp_summon_cutters(s: RefCounted, e: Dictionary, n: int) -> void:
	var count := 3 if n >= 4 else 2
	var area: Rect2 = s.attack_rect()
	for k in count:
		var ang := float(k) * TAU / float(count) + 0.4
		var at := (Vector2(e.pos) + Vector2.from_angle(ang) * (float(e.radius) + 70.0)).clamp(area.position + Vector2(60, 60), area.end - Vector2(60, 60))
		s.BossSpecial.spawn_imp_cutter(s, e, at)
	s.event.emit("rush_arrive")
	s.shake.emit(10.0, 0.35)

static func _imp_start_invuln(s: RefCounted, e: Dictionary, _n: int) -> void:
	e.imp_invuln = 8.0
	e.imp_orb_t = 0.0
	e.imp_orbs_left = 3
	s.effect.emit("boss_phase", e.pos, Vector2.ZERO, float(e.radius) * 1.8)
	s.event.emit("boss_skill")

static func _imp_invuln_step(s: RefCounted, e: Dictionary, _n: int, dt: float) -> void:
	if float(e.get("imp_invuln", 0.0)) <= 0.0:
		e.move_left = 0.0
		return
	e.imp_orb_t = float(e.get("imp_orb_t", 0.0)) - dt
	if float(e.imp_orb_t) > 0.0 or int(e.get("imp_orbs_left", 0)) <= 0: return
	e.imp_orbs_left = int(e.imp_orbs_left) - 1
	e.imp_orb_t = 1.35
	var target: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var dir := Vector2(e.pos).direction_to(target)
	if dir.length_squared() < 0.001: dir = Vector2.DOWN
	var orb := {
		"pos": Vector2(e.pos) + dir * (float(e.radius) + 18.0),
		"velocity": dir * 210.0,
		"damage": damage(s, e, 1.0),
		"radius": 16.0,
		"source": int(e.kind),
		"age": 0.0,
		"owner": int(e.id),
		"parryable": true,
		"colour": Color("ff48c8"),
	}
	s.hostile.append(orb)
	s.event.emit("enemy_shoot")

static func _plan_imp_instakill(s: RefCounted, e: Dictionary, telegraph: float) -> void:
	var area: Rect2 = s.attack_rect().grow(-120.0)
	var target: Vector2 = s.nearest_pilot_pos(Vector2(e.pos))
	var offset: Vector2 = Vector2.from_angle(float(s.rng.randf()) * TAU) * float(s.rng.randf_range(200.0, 320.0))
	var at: Vector2 = (target + offset).clamp(area.position, area.end)
	s.boss_safe.append({
		"owner": int(e.id),
		"pos": at,
		"radius": 115.0,
		"velocity": Vector2.ZERO,
		"delay": telegraph,
		"start": 0.0,
		"age": 0.0,
		"hit": false,
		"damage": INF,
		"lethal": true,
		"imp_sanctuary": true,
	})
	s.event.emit("boss_roar")
