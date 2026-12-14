extends "res://scripts/ships/ship_module.gd"
## 오라클 (predictive star shots, 빙결 attribute, an achievement ship; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11,
## MASTER_PLAN_V2 0-2). RunState's own gun (오리온's damage) with fast star shots that lead their target: every shot is turned to
## where the target will be when it arrives (its speed read from its last tick's move).
##   Trait 예지 영역: enemy shots inside ZONE px of the ship fly at half speed; outside they are back at full speed.
##   Start upgrades: (1) 탄막 역류: when the ship's shield breaks, every enemy shot inside the zone stops and, HOLD s later, flies back
##     at its shooter (a dead shooter's: the enemy nearest where it died), boss shots too, at RETURN_SHARE x the shot's damage;
##     (2) 운명의 족쇄: the third hit of the ship's shots on one enemy slows it 75%; FATE_WAIT s later a homing star flies at it -- it
##     passes through every other enemy (hurting them) and only its hit frees the target; if the target died, the star flies to the
##     spot and on until it leaves the field. Bosses are not slowed (the star still comes); (3) 선견: a crit makes the next attack
##     three piercing shots at three predicted spots (the target and the two enemies nearest it), 80% each.
##   Ultimate 예언의 별 (2026-12-13 user): the MARKS enemies with the most health (bosses too) are marked and joined by lines into a
##     pentagon (sorted round their middle); until it lands their shots miss the ship. MARK_TIME s later every enemy inside the
##     pentagon or touching a line takes INSIDE_DAMAGE x the attack, and every enemy on a line (the five corners too) EDGE_DAMAGE more
##     (corners 800% + 700% = 1500%, the old mark). Fewer than three marks left: the line between two, or the one corner.
##   Perks: 예지 회피 (a shot that would kill the ship passes through it; every 60 s; shots only), 별의 인도 (+50% damage to enemies
##     in the zone next to the ship, falling to +10% at its edge), 운명 개변 (zone r 300, shots 75% slower), 미래 시야 (once a run:
##     a fatal hit turns time back 3 s -- the ship returns to where it was then, at half health).

const ZONE := 150.0
const ZONE_SLOW := 0.5
const LEAD_MAX := 1.5 # s ahead at most

const HOLD := 0.35
const RETURN_SHARE := 3.0 # MASTER_PLAN_V2 3-2 #13
const RETURN_MAX := 30 # shots sent back at once at most (the nearest; the others just vanish) -- every returned shot steers

const FATE_HITS := 3
const FATE_SLOW := 0.75
const FATE_WAIT := 1.0
const FATE_SPEED := 900.0
const FATE_TURN := 9.0
const FATE_RADIUS := 9.0
const FATE_FLIGHT := 2.0 # s of flight at most: then a living target takes the hit at once
const FATE_CLOSE := 180.0 # within this the star flies straight at its goal (no turning circle to get caught in)
const FATE_DAMAGE := 1.5 # x attack on its target
const FATE_PASS := 0.6 # x attack on every other enemy it passes
const BOSSLIKE := [13, 14, 24, 26]

const SIGHT_SPOTS := 3
const SIGHT_SHARE := 0.8
const SIGHT_SPREAD := 60.0 # px apart when fewer than three enemies are there

const MARKS := 5
const MARK_TIME := 1.5
const INSIDE_DAMAGE := 8.0 # x attack, every enemy inside the pentagon
const EDGE_DAMAGE := 7.0 # x attack more, every enemy on a line (2026-12-13 user: "모서리에 걸친 적은 추가 피해")
const EDGE_WIDTH := 16.0 # px: a line "touches" an enemy within its radius + half of this
const FLASH_TIME := 0.45
const PASS_TIME := 0.6 # a shot that passed the ship goes on passing this long (time to fly clear), then counts again

const DODGE_RECHARGE := 60.0
const GUIDE_NEAR := 0.5
const GUIDE_EDGE := 0.1
const FATE_ZONE := 300.0
const FATE_ZONE_SLOW := 0.75
const VISION_BACK := 3.0
const VISION_HEALTH := 0.5

const WARP_TIME := 1.5
const WARP_DAMAGE := 1.40
const CONST_HITS := 5
const CONST_MARKS := 3
const CONST_DAMAGE := 4.50
const CONST_FREEZE := 1.5

const GOLD := Color(1.0, 0.9, 0.55)
const PALE := Color(0.72, 0.85, 1.0)

var held: Array = [] # 탄막 역류: {pos, owner, damage, time}
var fates: Array = [] # 운명의 족쇄: {target_id, wait, pos, vel, hit, lost, home, last, gone}
var marks: Array = [] # 예언의 별: {id, time}
var const_marks: Array[int] = [] # 별자리 연결 (SU 5)
var _const_hits := 0
var _const_tri := PackedVector2Array()
var _const_flash := 0.0
var pentagon := PackedVector2Array() # 예언의 별: the corners while the marks wait, then the struck shape (for drawing)
var flash_time := 0.0
var sight_ready := false
var dodge_ready_at := 0.0
var vision_used := false
var _dt := 1.0 / 60.0
var _sight_at := -1.0 # the tick a 선견 volley is going out
var _sight_spots: Array = [] # [spot, enemy id]
var _sight_count := 0
var _sight_extra := false

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func zone_radius() -> float:
	var base := FATE_ZONE if _perk("perk_oracle_fate") else ZONE
	return base * (1.25 if s.meta_trait("mech_1") > 0.0 else 1.0)

func zone_slow() -> float:
	var base: float = FATE_ZONE_SLOW if _perk("perk_oracle_fate") else ZONE_SLOW
	return minf(0.85, base + float(s.meta_trait("mech_slow_add")))

func shot_zone() -> Vector2:
	return Vector2(zone_radius(), 1.0 - zone_slow())

# --- leading the target -------------------------------------------------------------------------------------------------
## An enemy's velocity: its last tick's move (RunState keeps `previous_pos`).
func velocity_of(enemy: Dictionary) -> Vector2:
	if not enemy.has("previous_pos"): return Vector2.ZERO
	return (Vector2(enemy.pos) - Vector2(enemy.previous_pos)) / maxf(0.0001, _dt)

## Where a shot from `from` at `speed` meets `enemy` (it flies straight on at its velocity), at most LEAD_MAX s ahead.
func lead(from: Vector2, speed: float, enemy: Dictionary) -> Vector2:
	var at := Vector2(enemy.pos)
	var velocity := velocity_of(enemy)
	if velocity.length_squared() < 1.0 or speed <= 0.0: return at
	var offset := at - from
	var a := velocity.dot(velocity) - speed * speed
	var b := 2.0 * offset.dot(velocity)
	var c := offset.dot(offset)
	var time := -1.0
	if absf(a) < 0.0001:
		if absf(b) > 0.0001: time = -c / b
	else:
		var root := b * b - 4.0 * a * c
		if root >= 0.0:
			root = sqrt(root)
			for t: float in [(-b - root) / (2.0 * a), (-b + root) / (2.0 * a)]:
				if t > 0.0 and (time < 0.0 or t < time): time = t
	if time <= 0.0: return at
	return at + velocity * minf(time, LEAD_MAX)

func shaped(bullet: Dictionary) -> void:
	if _sight_extra: return # 선견's own extra shots are aimed already
	var from := Vector2(bullet.pos)
	var speed := Vector2(bullet.velocity).length()
	var target := _enemy(int(bullet.get("aim_id", s.target_id))) # 연속 사격's follow-ups were fired at their own enemy
	if sight_ready or _sight_at == float(s.elapsed):
		_sight(bullet, target)
		return
	if target.is_empty() or speed <= 0.0: return
	var direct := from.direction_to(target.pos)
	var ahead := from.direction_to(lead(from, speed, target))
	if direct != Vector2.ZERO and ahead != Vector2.ZERO: bullet.velocity = Vector2(bullet.velocity).rotated(direct.angle_to(ahead))

# --- 선견 -------------------------------------------------------------------------------------------------------------------
## The volley after a crit: its shots take the three predicted spots in turn (the first shot spot 0, the next spot 1 ...); the spots
## the first shot leaves are covered by shots of their own at once. All pierce, 80%.
func _sight(bullet: Dictionary, target: Dictionary) -> void:
	var from := Vector2(bullet.pos)
	var speed := Vector2(bullet.velocity).length()
	var first := _sight_at != float(s.elapsed)
	if first:
		sight_ready = false
		_sight_at = float(s.elapsed)
		_sight_spots = _spots(from, speed, target)
		_sight_count = 0
	bullet.pierce = maxi(int(bullet.get("pierce", 0)), 99)
	bullet.damage = float(bullet.damage) * SIGHT_SHARE
	bullet.sight = true
	if _sight_spots.is_empty(): return
	var spot: Array = _sight_spots[_sight_count % _sight_spots.size()]
	_sight_count += 1
	bullet.velocity = from.direction_to(spot[0]) * speed
	bullet.aim_id = int(spot[1])
	if not first: return
	# The other spots: shots of their own, the same damage as this one before the 80%.
	var amount: float = float(bullet.damage) / SIGHT_SHARE / (1.0 + 0.35 * s.stat("plasma"))
	_sight_extra = true
	for k in range(1, _sight_spots.size()):
		var other: Array = _sight_spots[k]
		var count_before: int = s.bullets.size()
		s.fire_bullet(from, from.direction_to(other[0]), amount, int(other[1]), false, bool(bullet.get("crit", false)))
		if s.bullets.size() > count_before:
			var extra: Dictionary = s.bullets[s.bullets.size() - 1]
			extra.pierce = maxi(int(extra.get("pierce", 0)), 99)
			extra.damage = float(extra.damage) * SIGHT_SHARE
			extra.sight = true
	_sight_extra = false

## Three spots ([place, enemy id]): the target's and the two nearest enemies' predicted places, or spots beside the target's when
## there are fewer.
func _spots(from: Vector2, speed: float, target: Dictionary) -> Array:
	var spots: Array = []
	var aim_at: Vector2 = Vector2(s.player) + Vector2(s.aim) * 400.0
	if not target.is_empty():
		aim_at = lead(from, speed, target)
		spots.append([aim_at, int(target.id)])
		# The two enemies nearest the target (one pass, no sort).
		var first: Dictionary = {}
		var second: Dictionary = {}
		var first_d := INF
		var second_d := INF
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or int(enemy.id) == int(target.id) or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
			var d: float = Vector2(target.pos).distance_squared_to(enemy.pos)
			if d < first_d:
				second = first; second_d = first_d
				first = enemy; first_d = d
			elif d < second_d:
				second = enemy; second_d = d
		for enemy: Dictionary in [first, second]:
			if not enemy.is_empty(): spots.append([lead(from, speed, enemy), int(enemy.id)])
	else:
		spots.append([aim_at, 0])
	var side := from.direction_to(aim_at).orthogonal()
	var k := 1
	while spots.size() < SIGHT_SPOTS:
		spots.append([aim_at + side * SIGHT_SPREAD * (float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)), int(target.get("id", 0))])
		k += 1
	return spots

func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if bool(bullet.get("drone", false)) or String(bullet.get("src", "main")) != "main": return
	if bool(bullet.get("crit", false)) and not bool(bullet.get("sight", false)) and _upgrade("su_oracle_sight"): sight_ready = true
	if _upgrade("su_oracle_constellation") and int(enemy.get("id", 0)) > 0 and not s.Hack.is_hacked(enemy):
		_const_hits += 1
		if _const_hits >= CONST_HITS or enemy.hp <= 0:
			_const_hits = 0
			_add_const_mark(enemy)
	if not _upgrade("su_oracle_fate") or enemy.hp <= 0 or bool(enemy.get("fate_bound", false)): return
	enemy.fate_hits = int(enemy.get("fate_hits", 0)) + 1
	if int(enemy.fate_hits) < FATE_HITS: return
	enemy.fate_hits = 0
	enemy.fate_bound = true
	if not int(enemy.kind) in BOSSLIKE:
		enemy.slow_power = FATE_SLOW
		enemy.slow_until = INF # until its star lands
	fates.append({"target_id": int(enemy.id), "wait": FATE_WAIT, "pos": Vector2.INF, "vel": Vector2.ZERO, "hit": {}, "lost": false,
		"home": Vector2(enemy.pos), "last": Vector2(enemy.pos), "gone": false, "flight": 0.0, "home_gap": INF})
	s.effect.emit("ice_crack", enemy.pos, Vector2.ZERO, float(enemy.radius))

# --- every tick ---------------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	if dt > 0.0: _dt = dt
	if s.over: return
	_const_flash = maxf(0.0, _const_flash - dt)
	_step_held(dt)
	_step_fates(dt)
	if _upgrade("su_oracle_warp"): _step_warp(dt)

func _step_warp(dt: float) -> void:
	var r2 := zone_radius() * zone_radius()
	var ship_pos := Vector2(s.player)
	for h: Dictionary in s.hostile.duplicate():
		if ship_pos.distance_squared_to(Vector2(h.pos)) <= r2:
			h.oracle_zone_t = float(h.get("oracle_zone_t", 0.0)) + dt
			if float(h.oracle_zone_t) >= WARP_TIME:
				var from := Vector2(h.pos)
				s.hostile.erase(h)
				var best: Dictionary = {}
				var best_d := INF
				for enemy: Dictionary in s.enemies:
					if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
					var d := from.distance_squared_to(Vector2(enemy.pos))
					if d < best_d:
						best_d = d
						best = enemy
				if not best.is_empty():
					var dir := from.direction_to(Vector2(best.pos))
					s.fire_bullet(from, dir, float(s.attack_damage()) * WARP_DAMAGE, int(best.id), true)
				s.effect.emit("shard_block", from, Vector2.ZERO, 14.0)
		else:
			h.oracle_zone_t = 0.0

func _add_const_mark(enemy: Dictionary) -> void:
	var target := enemy
	if target.hp <= 0 or int(target.id) in const_marks:
		# Pick nearest living unmarked enemy if this one just died or is already marked
		var best: Dictionary = {}
		var best_d := INF
		for other: Dictionary in s.enemies:
			if other.hp <= 0 or bool(other.get("untargetable", false)) or s.Hack.is_hacked(other): continue
			if int(other.id) in const_marks: continue
			var d := Vector2(enemy.pos).distance_squared_to(Vector2(other.pos))
			if d < best_d:
				best_d = d
				best = other
		target = best
	if target.is_empty(): return
	const_marks.append(int(target.id))
	# Prune dead marks
	var alive_pts := PackedVector2Array()
	var alive_ids: Array[int] = []
	for id: int in const_marks:
		var e := _enemy(id)
		if not e.is_empty():
			alive_ids.append(id)
			alive_pts.append(Vector2(e.pos))
	const_marks = alive_ids
	if alive_pts.size() < CONST_MARKS: return
	# Trigger Triangle Constellation
	var tri := PackedVector2Array([alive_pts[0], alive_pts[1], alive_pts[2]])
	_const_tri = tri
	_const_flash = FLASH_TIME
	const_marks.clear()
	var dmg := float(s.attack_damage()) * CONST_DAMAGE
	for e: Dictionary in (s.enemies + s.boss_cores).duplicate():
		if e.hp <= 0 or bool(e.get("untargetable", false)) or s.Hack.is_hacked(e): continue
		var where := placed(tri, e)
		if not bool(where[0]): continue
		if int(e.id) < 0: s.BossSpecial.hit_core(s, e, dmg)
		else:
			s.Effects.hit(s, "su_oracle_constellation", e, dmg, true, true, "frost")
			if e.hp > 0: s.Freeze.freeze(s, e, CONST_FREEZE)
	s.effect.emit("ice_nova", (tri[0] + tri[1] + tri[2]) / 3.0, Vector2.ZERO, 160.0)
	s.event.emit("ice_shatter")

func _step_held(dt: float) -> void:
	for k in range(held.size() - 1, -1, -1):
		var one: Dictionary = held[k]
		one.time = float(one.time) - dt
		if float(one.time) > 0.0: continue
		held.remove_at(k)
		s.Parry.send(s, Vector2(one.pos), int(one.owner), 0.0, false, "oracle_return", 0.0, float(one.damage), true, "su_oracle_backflow")

func _step_fates(dt: float) -> void:
	var any_gone := false
	for star: Dictionary in fates:
		var target := _enemy(int(star.target_id))
		if not target.is_empty(): star.last = Vector2(target.pos)
		if float(star.wait) > 0.0:
			star.wait = float(star.wait) - dt
			if float(star.wait) > 0.0: continue
			star.pos = Vector2(s.player)
			var aim_at: Vector2 = Vector2(target.pos) if not target.is_empty() else Vector2(star.last)
			star.vel = Vector2(s.player).direction_to(aim_at) * FATE_SPEED
			if Vector2(star.vel) == Vector2.ZERO: star.vel = Vector2.UP * FATE_SPEED
		var at := Vector2(star.pos)
		if target.is_empty() and not bool(star.lost):
			star.lost = true # it goes to where its target died, and on
			star.home = Vector2(star.last)
		star.flight = float(star.flight) + dt
		if not target.is_empty() and float(star.flight) > FATE_FLIGHT:
			_land(star, target) # it never takes longer than this
			any_gone = true
			continue
		var goal: Vector2 = Vector2(target.pos) if not target.is_empty() else Vector2(star.home)
		if bool(star.lost) and not bool(star.get("past", false)):
			# Past the spot once it is there or starts to draw away from it; then straight on until it leaves the field.
			var gap: float = at.distance_to(star.home)
			if gap < 24.0 or gap > float(star.home_gap) + 0.5: star.past = true
			star.home_gap = gap
		if not bool(star.get("past", false)):
			var wanted: Vector2 = at.direction_to(goal) * FATE_SPEED
			if wanted != Vector2.ZERO:
				if at.distance_to(goal) < FATE_CLOSE: star.vel = wanted # close in: straight at it (a turning circle could hold it off)
				else: star.vel = Vector2(star.vel).lerp(wanted, minf(1.0, dt * FATE_TURN)).normalized() * FATE_SPEED
		var next: Vector2 = at + Vector2(star.vel) * dt
		star.pos = next
		var hit: Dictionary = star.hit
		for enemy: Dictionary in near(at, next, FATE_RADIUS):
			if enemy.hp <= 0 or int(enemy.id) < 0 or bool(enemy.get("untargetable", false)): continue
			var reach := FATE_RADIUS + float(enemy.radius)
			if Geometry2D.get_closest_point_to_segment(enemy.pos, at, next).distance_squared_to(enemy.pos) > reach * reach: continue
			if int(enemy.id) == int(star.target_id):
				_land(star, enemy) # its own target, hacked meanwhile or not
				break
			if hit.has(int(enemy.id)) or s.Hack.is_hacked(enemy): continue
			hit[int(enemy.id)] = true
			s.Effects.hit(s, "su_oracle_fate", enemy, float(s.attack_damage()) * FATE_PASS, true, true, "frost")
		if not bool(star.gone) and not Rect2(s.field).grow(60.0).has_point(next): star.gone = true
		if bool(star.gone): any_gone = true
	if any_gone:
		for star: Dictionary in fates:
			if bool(star.gone):
				for enemy: Dictionary in s.enemies: # untargetable or not: nothing stays bound once its star is gone
					if int(enemy.id) == int(star.target_id): _free(enemy)
		fates = fates.filter(func(star: Dictionary) -> bool: return not bool(star.gone))

## The star lands on its target: 150% (held as hack debt on a hacked one, like any hit), and the target is free.
func _land(star: Dictionary, enemy: Dictionary) -> void:
	s.Effects.hit(s, "su_oracle_fate", enemy, float(s.attack_damage()) * FATE_DAMAGE, true, true, "frost")
	_free(enemy)
	s.effect.emit("blast", enemy.pos, Vector2.ZERO, 34.0)
	star.gone = true

func _free(enemy: Dictionary) -> void:
	enemy.fate_bound = false
	enemy.slow_until = -1.0

# --- 탄막 역류 ---------------------------------------------------------------------------------------------------------------
func on_shield_break() -> void:
	if not _upgrade("su_oracle_backflow"): return
	var reach := zone_radius()
	var caught: Array = []
	for shot: Dictionary in s.hostile.duplicate():
		if Vector2(shot.pos).distance_to(s.player) > reach: continue
		s.hostile.erase(shot)
		caught.append(shot)
	if caught.size() > RETURN_MAX:
		caught.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.pos).distance_squared_to(s.player) < Vector2(b.pos).distance_squared_to(s.player))
		for k in range(RETURN_MAX, caught.size()): s.effect.emit("shard_block", Vector2(caught[k].pos), Vector2.ZERO, 8.0)
		caught.resize(RETURN_MAX)
	for shot: Dictionary in caught:
		held.append({"pos": Vector2(shot.pos), "owner": int(shot.get("owner", -1)), "damage": _shot_damage(shot) * RETURN_SHARE, "time": HOLD})
	if not caught.is_empty():
		s.event.emit("parry")
		s.effect.emit("parry_return", s.player, Vector2(s.player) + Vector2.UP * 40.0, reach)

func _shot_damage(shot: Dictionary) -> float:
	var raw := float(shot.get("damage", 1.0))
	if is_inf(raw) or bool(shot.get("boundless", false)): return float(s.attack_damage()) * 5.0
	return raw * (1.0 if int(shot.get("source", -1)) in [13, 14] else float(s.Effects.HOSTILE_SCALE))

# --- shots that miss: 예지 회피 and the marked -------------------------------------------------------------------------------
func shot_misses(shot: Dictionary) -> bool:
	if float(shot.get("passed_until", -1.0)) > float(s.elapsed): return true
	var owner := int(shot.get("owner", -1))
	for mark: Dictionary in marks:
		if int(mark.id) == owner:
			shot.passed_until = float(s.elapsed) + PASS_TIME
			return true
	if _perk("perk_oracle_dodge") and float(s.elapsed) >= dodge_ready_at and _would_kill(shot):
		dodge_ready_at = float(s.elapsed) + DODGE_RECHARGE
		shot.passed_until = float(s.elapsed) + PASS_TIME
		s.effect.emit("rewind_arrive", s.player, Vector2.ZERO, 30.0)
		s.feedback.emit("phase", s.player)
		return true
	return false

## Whether this shot, hitting now, would end the run: the shot's damage as Effects.hostile_step deals it, through RunState's own rules
## (invulnerability, guards, 무적 charges, the shield, the health cards).
func _would_kill(shot: Dictionary) -> bool:
	var raw := float(shot.get("damage", 1.0))
	var amount: float = INF if bool(shot.get("boundless", false)) or is_inf(raw) else raw * (1.0 if int(shot.get("source", -1)) in [13, 14] else float(s.Effects.HOSTILE_SCALE))
	return bool(s.would_kill(amount, bool(shot.get("lethal", false))))

# --- 별의 인도 ---------------------------------------------------------------------------------------------------------------
func damage_factor(_bullet: Dictionary, enemy: Dictionary) -> float:
	if not _perk("perk_oracle_guide"): return 1.0
	var reach := zone_radius()
	var gap: float = Vector2(enemy.pos).distance_to(s.player)
	if gap > reach: return 1.0
	return 1.0 + lerpf(GUIDE_NEAR, GUIDE_EDGE, gap / reach)

# --- 예언의 별 ---------------------------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	var pool: Array = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		pool.append(enemy)
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.hp) > float(b.hp))
	marks = []
	for k in mini(MARKS, pool.size()): marks.append({"id": int(pool[k].id), "time": MARK_TIME})
	flash_time = 0.0
	pentagon = corners()

## The marked enemies still there, joined into a shape: their places sorted by angle round their middle (so the lines never cross).
func corners() -> PackedVector2Array:
	var points := PackedVector2Array()
	for mark: Dictionary in marks:
		var enemy := _enemy(int(mark.id))
		if not enemy.is_empty(): points.append(Vector2(enemy.pos))
	if points.size() < 3: return points
	var middle := Vector2.ZERO
	for point: Vector2 in points: middle += point
	middle /= float(points.size())
	var sorted: Array = Array(points)
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return (a - middle).angle() < (b - middle).angle())
	return PackedVector2Array(sorted)

## The lines of the shape: a closed ring for three corners or more, the one line for two, none for one.
func edges(points: PackedVector2Array) -> Array:
	var out: Array = []
	if points.size() == 2: out.append([points[0], points[1]])
	elif points.size() >= 3:
		for k in points.size(): out.append([points[k], points[(k + 1) % points.size()]])
	return out

## Where `enemy` stands against the shape: [inside or touching, on a line]. One corner alone counts as a line of no length.
func placed(points: PackedVector2Array, enemy: Dictionary) -> Array:
	var center := Vector2(enemy.pos)
	var reach: float = float(enemy.get("radius", 0.0)) + EDGE_WIDTH * 0.5
	var on_line := false
	if points.size() == 1: on_line = center.distance_to(points[0]) <= reach
	for edge: Array in edges(points):
		if Geometry2D.get_closest_point_to_segment(center, edge[0], edge[1]).distance_to(center) <= reach:
			on_line = true
			break
	var inside := on_line or (points.size() >= 3 and Geometry2D.is_point_in_polygon(center, points))
	return [inside, on_line]

func step_ultimate(dt: float) -> void:
	if flash_time > 0.0: flash_time = maxf(0.0, flash_time - dt)
	if marks.is_empty(): return
	pentagon = corners() # the lines follow the marked enemies
	var due := false
	for mark: Dictionary in marks:
		mark.time = float(mark.time) - dt
		if float(mark.time) <= 0.0: due = true
	if not due: return
	var points := corners()
	marks = []
	pentagon = points
	flash_time = FLASH_TIME
	if points.is_empty(): return
	var attack: float = float(s.attack_damage())
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var where := placed(points, enemy)
		if not bool(where[0]): continue
		var amount: float = attack * (INSIDE_DAMAGE + (EDGE_DAMAGE if bool(where[1]) else 0.0)) * (1.0 + s.meta_trait("ult_power"))
		if int(enemy.id) < 0: s.BossSpecial.hit_core(s, enemy, amount)
		else: s.Effects.hit(s, "ult", enemy, amount, true, true, "crit" if bool(where[1]) else "frost")
		if bool(where[1]): s.effect.emit("blast", enemy.pos, Vector2.ZERO, float(enemy.radius) + 30.0)

func ult_left() -> float:
	var left := 0.0
	for mark: Dictionary in marks: left = maxf(left, float(mark.time))
	return left

func ult_total() -> float:
	return MARK_TIME

# --- 미래 시야 ---------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_oracle_vision") or vision_used: return false
	vision_used = true
	var log: Array = s.rewind_log
	var back := int(round(VISION_BACK / 0.05)) # Ultimates.REWIND_STEP
	var bounds: Rect2 = s.player_bounds()
	if not log.is_empty():
		var sample: Dictionary = log[maxi(0, log.size() - 1 - back)]
		s.effect.emit("rewind_arrive", s.player, Vector2.ZERO, 40.0)
		s.player = Vector2(sample.pos).clamp(bounds.position, bounds.end)
	s.velocity = Vector2.ZERO
	s.hp = maxf(1.0, float(s.max_hp) * VISION_HEALTH)
	s._revived()
	return true

# --- helpers ----------------------------------------------------------------------------------------------------------
func _enemy(id: int) -> Dictionary:
	if id == 0: return {}
	for enemy: Dictionary in s.enemies:
		if int(enemy.id) == id and enemy.hp > 0 and not bool(enemy.get("untargetable", false)): return enemy
	return {}

# --- drawing ----------------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	var time := float(Time.get_ticks_msec()) * 0.001
	# The zone: a faint ring where enemy shots slow down.
	canvas.draw_arc(s.player, zone_radius(), 0.0, TAU, 72, Color(PALE, 0.16), 1.5, true)
	for one: Dictionary in held:
		var at := Vector2(one.pos)
		canvas.draw_circle(at, 6.0, Color(PALE, 0.9))
		canvas.draw_arc(at, 10.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.5, true)
		glows.append([at, 20.0, Color(PALE, 0.5)])
	for star: Dictionary in fates:
		var target := _enemy(int(star.target_id))
		if not target.is_empty():
			# The bound enemy: a ring of chains while it waits for its star.
			var around: float = float(target.radius) + 8.0
			for k in 6:
				var a := time * 1.5 + float(k) * TAU / 6.0
				canvas.draw_arc(target.pos, around, a, a + 0.6, 6, Color(PALE, 0.85), 2.2, true)
		if Vector2(star.pos) == Vector2.INF: continue
		var at := Vector2(star.pos)
		var heading := Vector2(star.vel).normalized()
		canvas.draw_line(at - heading * 26.0, at, Color(PALE, 0.5), 4.0, false)
		_star(canvas, at, 9.0, time * 8.0, GOLD)
		glows.append([at, 26.0, Color(GOLD, 0.55)])
	_draw_pentagon(canvas, glows, time)
	if _const_flash > 0.0 and _const_tri.size() == 3:
		var fade := clampf(_const_flash / FLASH_TIME, 0.0, 1.0)
		canvas.draw_colored_polygon(_const_tri, Color(PALE, 0.25 * fade))
		var ring := PackedVector2Array([_const_tri[0], _const_tri[1], _const_tri[2], _const_tri[0]])
		canvas.draw_polyline(ring, Color(GOLD, 0.9 * fade), 3.0, true)
	for id: int in const_marks:
		var ce := _enemy(id)
		if not ce.is_empty(): _star(canvas, Vector2(ce.pos), 8.0, time * 4.0, GOLD)
	for mark: Dictionary in marks:
		var enemy := _enemy(int(mark.id))
		if enemy.is_empty(): continue
		var at: Vector2 = Vector2(enemy.pos) + Vector2(0, -float(enemy.radius) - 22.0)
		var left: float = clampf(float(mark.time) / MARK_TIME, 0.0, 1.0)
		_star(canvas, at, 11.0, time * 3.0, GOLD)
		canvas.draw_arc(enemy.pos, float(enemy.radius) + 12.0, -PI * 0.5, -PI * 0.5 + TAU * left, 40, Color(GOLD, 0.9), 2.5, true)
		glows.append([at, 30.0, Color(GOLD, 0.6)])

## 예언의 별's shape: faint gold lines between the marks while they wait (filling in as the time runs out), a bright flash when it lands.
func _draw_pentagon(canvas: Node2D, glows: Array, time: float) -> void:
	if pentagon.is_empty() or (marks.is_empty() and flash_time <= 0.0): return
	var points := PackedVector2Array(pentagon)
	var waiting := not marks.is_empty()
	var fill := 0.0
	if waiting: fill = 1.0 - clampf(ult_left() / MARK_TIME, 0.0, 1.0)
	var glow := 1.0 if not waiting else 0.45 + 0.25 * sin(time * 9.0)
	var fade := 1.0 if waiting else flash_time / FLASH_TIME
	if points.size() >= 3 and Geometry2D.triangulate_polygon(points).size() > 0:
		canvas.draw_colored_polygon(points, Color(GOLD, (0.05 + 0.12 * fill if waiting else 0.35) * fade))
	for edge: Array in edges(points):
		canvas.draw_line(edge[0], edge[1], Color(GOLD, 0.35 * fade), (EDGE_WIDTH if not waiting else 6.0), false)
		canvas.draw_line(edge[0], edge[1], Color(1, 1, 1, glow * fade), 2.0, false)
	if not waiting:
		for point: Vector2 in points: glows.append([point, 46.0, Color(GOLD, 0.6 * fade)])

func _star(canvas: Node2D, at: Vector2, size: float, turn: float, tone: Color) -> void:
	var points := PackedVector2Array()
	for k in 8: points.append(at + Vector2.from_angle(turn + float(k) * TAU / 8.0) * size * (1.0 if k % 2 == 0 else 0.38))
	canvas.draw_colored_polygon(points, tone)
	canvas.draw_circle(at, size * 0.3, Color.WHITE)
