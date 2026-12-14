extends "res://scripts/ships/ship_module.gd"
## 타이탄's own perks, tiers 2 and 3 (user table 2026-12-11; numbers from docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md). The shotgun,
## its falloff, the rams and 철벽 요새 stay in RunState / ShipKits / Ultimates; this module adds the perks.
##   파편 산탄: a pellet stopped by an enemy throws SPALL_COUNT hitscan spalls on at the nearest enemies behind it (body within
##     SPALL_REACH of the exit point, inside SPALL_CONE of the pellet's heading; one candidate takes both) for SPALL_SHARE of the
##     pellet's landed damage each. A spall stops where a shot would (the mid boss's shards, the observer's plates, 방패
##     satellites), never sets off on-hit cards and never spalls again; at most SPALL_BUDGET a tick.
##   돌격 장갑: every dash ram lands again (booked apart: the ram's damage x2; the first RunState.RAM_DASH_HITS rams of a dash on each
##     enemy), and what a dash rammed is thrown aside when the dash ends -- THROW_SPEED / its mass, THROW_FORWARD ahead -- and into a wall within 1.2 s it takes 30% of its maximum health
##     (MeteorShove). Bosses, the treasure meteor, 차원 추격자, boss summons and hacked meteors are not thrown.
##   요새 포격: every attack fires one shell instead of its pellets, carrying all of them without falloff. It bursts on the first body
##     it touches (or at the aim point): that one takes it in full with the on-hit cards, everything else within the blast radius
##     SHELL_SPLASH of it. (RunState's bullet loop calls shot_burst; shards, prisms and mini cutters stop it without a burst.)
##   불굴: a fatal hit is held off -- half health, and on the next tick the enemy shots within CLEAR_RADIUS are gone, the shield is
##     full and 철벽 요새 runs its whole time (the ultimate gauge kept); every 120 s.

const SPALL_COUNT := 2
const SPALL_SHARE := 0.5
const SPALL_REACH := 200.0
const SPALL_CONE := deg_to_rad(45.0)
const SPALL_MISS_ANGLE := deg_to_rad(20.0)
const SPALL_BUDGET := 40
const SPALL_FX := 0.15
const SPALL_FX_CAP := 32

const THROW_SPEED := 900.0
const THROW_FORWARD := 0.5
const UNTHROWN := [13, 14, 24, 26]

const SHELL_SPEED := 560.0
const SHELL_RADIUS := 120.0
const SHELL_SIZE_CAP := 1.5
const SHELL_SPLASH := 0.6
const SHELL_HIT_RADIUS := 9.0
const SHELL_MIN_RANGE := 60.0
const BLAST_FX := 0.6
const SHAKE_GAP := 0.25

const INDOMITABLE_RECHARGE := 120.0
const INDOMITABLE_HEALTH := 0.5
const CLEAR_RADIUS := 450.0
const RISE_FX := 0.6

const SIEGE_STAND_TIME := 1.0
const SIEGE_MOVE_GRACE := 0.5
const SIEGE_DAMAGE_TAKEN := 0.70
const SIEGE_FALLOFF_REACH := 1.30
const SIEGE_SHIELD_REGEN := 1.50
const CITADEL_MISSILES := 6
const CITADEL_RATIO := 3.0
const CITADEL_MIN_ATK := 4.0
const CITADEL_MAX_ATK := 25.0
const CITADEL_MISSILE_SPEED := 540.0

const TITAN_BLUE := Color(0.353, 0.659, 1.0)

var spall_budget := SPALL_BUDGET
var rammed := {} # enemy id -> [enemy, side]: what this dash rammed (돌격 장갑), thrown when it ends
var ram_dir := Vector2.UP # the direction of the dash the marks belong to
var indomitable_ready_at := 0.0
var indomitable_due := false
var _blockers := false # this tick has a mid boss, an observer or a 방패 whose shards / plates / satellites can stop a spall
var _last_shake := -INF
var _fx: Array = [] # [kind, a, b, life, size]
var _stand_time := 0.0
var _move_grace := 0.0
var _last_pos := Vector2.INF
var siege_active := false
var citadel_stored := 0.0
var _missiles: Array[Dictionary] = []

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func on_damage_taken_scale() -> float:
	return SIEGE_DAMAGE_TAKEN if siege_active else 1.0

func extra_full_taps() -> int:
	return 1 if siege_active else 0

func falloff_reach_factor() -> float:
	return SIEGE_FALLOFF_REACH if siege_active else 1.0

func shield_regen_factor() -> float:
	return SIEGE_SHIELD_REGEN if siege_active else 1.0

func on_shield_absorbed(amount: float) -> void:
	if _upgrade("su_titan_citadel") and amount > 0.0:
		citadel_stored += amount
	var ult_gain: float = float(s.meta_trait("mech_2"))
	if amount > 0.0 and ult_gain > 0.0:
		s.add_ult(ult_gain)

func on_shield_break() -> void:
	if not _upgrade("su_titan_citadel"): return
	var atk: float = float(s.attack_damage())
	var total := clampf(citadel_stored * CITADEL_RATIO, atk * CITADEL_MIN_ATK, atk * CITADEL_MAX_ATK)
	citadel_stored = 0.0
	var per := total / float(CITADEL_MISSILES)
	for k in CITADEL_MISSILES:
		var ang := float(k) * TAU / float(CITADEL_MISSILES)
		_missiles.append({"pos": Vector2(s.player), "vel": Vector2.from_angle(ang) * CITADEL_MISSILE_SPEED * 0.6, "damage": per, "life": 4.0})
	s.effect.emit("blast", Vector2(s.player), Vector2.ZERO, 90.0)
	s.event.emit("explosion")

# --- the kit (P3-01: moved here from ShipKits / Ultimates / RunState, unchanged) ---------------------------------------------------
## heavy_hull: rams hard and takes less from contact (ShipKits.ram_damage / contact_taken_factor). hurt_rush: 1.3x speed for
## hurt_rush_time s after a hit. excluded_*: no homing (its pellets spread on purpose).
const KIT := {"heavy_hull": true, "hurt_rush": 1.3, "hurt_rush_time": 2.0, "excluded_effects": ["homing"], "excluded_ids": ["seek"]}

## 요새. Cast while a fortress already stands (불굴's, 비상 요새's): it runs its whole time again, keeps what it stored and bursts at
## full power (it used to reset the store and keep 비상 요새's half burst and empty shield).
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	if float(s.ult_fortress) <= 0.0: s.ult_absorbed = 0.0
	s.ult_fortress = s.Ultimates.FORTRESS_TIME + s.meta_trait("ult_dur")
	s.fortress_half = false

func excluded(card: Dictionary) -> bool:
	# One shell: pierce means nothing to it.
	return _perk("perk_siege_shell") and String(card.get("effect", "")) == "pierce"

# --- 파편 산탄 -----------------------------------------------------------------------------------------------------------------
## A pellet's hit (Effects.impact, while its falloff damage is set): when it stops on `enemy`, the spalls fly on from behind it.
func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if not _perk("perk_spall") or not bullet.has("falloff") or bool(bullet.get("burst", false)): return
	if Dictionary(bullet.get("hit", {})).size() <= int(bullet.get("pierce", 0)): return # it goes on: spalls come from behind the last
	var heading := Vector2(bullet.velocity).normalized()
	if heading == Vector2.ZERO: return
	_spall(heading, enemy, float(bullet.damage), bool(bullet.get("crit", false)), {})

## Two spalls of `landed` x SPALL_SHARE from behind `victim` along `heading` (not at the enemies in `skip`).
func _spall(heading: Vector2, victim: Dictionary, landed: float, crit: bool, skip: Dictionary) -> void:
	var exit: Vector2 = Vector2(victim.pos) + heading * (float(victim.radius) + 2.0)
	var pool: Array = near(exit, exit + heading * SPALL_REACH, SPALL_REACH)
	var picks: Array = []
	for other: Dictionary in pool:
		if other.hp <= 0 or int(other.id) < 0 or other == victim or skip.has(int(other.id)): continue
		if bool(other.get("untargetable", false)) or bool(other.get("mine_dead", false)) or s.Hack.is_hacked(other): continue
		var offset: Vector2 = Vector2(other.pos) - exit
		var gap: float = offset.length() - float(other.radius)
		if gap > SPALL_REACH: continue
		if offset.length() > 0.5 and absf(heading.angle_to(offset)) > SPALL_CONE: continue
		picks.append([gap, other])
	if picks.is_empty():
		for k in SPALL_COUNT: _add_fx(["spall", exit, exit + heading.rotated(SPALL_MISS_ANGLE * (1.0 if k == 0 else -1.0)) * 36.0, SPALL_FX, 0.0])
		return
	picks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for k in SPALL_COUNT:
		if spall_budget <= 0: return
		spall_budget -= 1
		var target: Dictionary = picks[mini(k, picks.size() - 1)][1]
		var amount: float = landed * SPALL_SHARE * (1.0 + s.stat("boss") if int(target.kind) in [13, 14] else 1.0)
		var stop := _spall_blocked(exit, Vector2(target.pos), amount)
		if stop != Vector2.INF:
			_add_fx(["spall", exit, stop, SPALL_FX, 0.0])
			continue
		amount = s.Freeze.on_hit(s, target, amount)
		s.Effects.hit(s, "perk_spall", target, amount, true, true, "crit" if crit else "")
		s.Freeze.after_hit(s, target)
		_add_fx(["spall", exit, Vector2(target.pos) - exit.direction_to(target.pos) * float(target.radius) * 0.6, SPALL_FX, 0.0])

## Where a spall from `a` to `b` is stopped as a shot would be, or Vector2.INF: the mid boss's shards (no damage), the observer's
## plates and 방패 satellites (they take it).
func _spall_blocked(a: Vector2, b: Vector2, amount: float) -> Vector2:
	if not _blockers: return Vector2.INF
	var first := INF
	var what: Array = []
	for e: Dictionary in s.enemies:
		if e.hp <= 0: continue
		match int(e.kind):
			13:
				var reach: float = float(s.SpecialEnemies.boss_shard_radius(e)) + 3.0
				for at: Vector2 in s.SpecialEnemies.boss_shards(e, s.elapsed):
					var t: float = s.segment_contact(a, b, at, reach)
					if t < first:
						first = t
						what = ["shard"]
			14:
				var plate: Array = s.SpecialEnemies.eye_plate_contact(s, e, a, b, 3.0)
				if float(plate[0]) < first:
					first = float(plate[0])
					what = ["plate", e, int(plate[1])]
	var probe := {"pos": b, "radius": 3.0, "hit": {}}
	var satellite: Dictionary = s.SpecialEnemies.first_satellite_contact(s, probe, a)
	if not satellite.is_empty() and float(satellite.contact) < first:
		s.SpecialEnemies.hit_satellite(s, probe, satellite)
		return Vector2(satellite.center)
	if what.is_empty(): return Vector2.INF
	var at := a.lerp(b, first)
	if String(what[0]) == "plate": s.SpecialEnemies.hit_eye_plate(s, what[1], int(what[2]), amount, at)
	return at

# --- 돌격 장갑 -----------------------------------------------------------------------------------------------------------------
## RunState's dash ram on `enemy` just landed for `amount`: it lands again (booked apart), and the enemy is marked for the throw.
func on_ram(enemy: Dictionary, amount: float) -> void:
	if not _perk("perk_ram_armor") or float(s.dash_time) <= 0.0 or enemy.hp <= 0: return
	# The extra hit keeps to RAM_DASH_HITS rams per enemy per dash (a dash rams every tick of overlap: 7 times through the mid boss).
	if int(enemy.get("ram_dash", -1)) == int(s.dash_serial) and int(enemy.get("ram_hits", 0)) > int(s.RAM_DASH_HITS): return
	s.Effects.hit(s, "perk_ram_armor", enemy, amount, false, false)
	var id := int(enemy.id)
	if rammed.has(id): return
	if rammed.is_empty(): ram_dir = Vector2(s.dash_dir) if Vector2(s.dash_dir).length_squared() > 0.0 else Vector2.UP
	var side: float = signf(ram_dir.orthogonal().dot(Vector2(enemy.pos) - Vector2(s.player)))
	if side == 0.0: side = 1.0 if id % 2 == 0 else -1.0
	rammed[id] = [enemy, side]
	_add_fx(["ram_hit", Vector2(s.player).lerp(Vector2(enemy.pos), 0.6), Vector2.ZERO, 0.25, float(enemy.radius) * 0.8])

## A new dash throws what the last one rammed first.
func on_dash(_direction: Vector2) -> void:
	_throw()

func on_kill(enemy: Dictionary) -> void:
	rammed.erase(int(enemy.id))

func _throw() -> void:
	if rammed.is_empty(): return
	for pair: Array in rammed.values():
		var enemy: Dictionary = pair[0]
		if enemy.hp <= 0 or int(enemy.kind) in UNTHROWN or bool(enemy.get("boss_summoned", false)) or s.Hack.is_hacked(enemy): continue
		var mass: float = float(s.SpecialEnemies.MeteorShove.MASSES.get(int(enemy.kind), 1.2))
		var away := (ram_dir.orthogonal() * float(pair[1]) + ram_dir * THROW_FORWARD).normalized()
		enemy.velocity = away * THROW_SPEED / mass
		s.SpecialEnemies.MeteorShove.mark(s, enemy) # into a wall within 1.2 s: 30% of its maximum health
	rammed = {}
	_add_fx(["ram_wake", Vector2(s.player), ram_dir, 0.4, 0.0])

# --- 요새 포격 -----------------------------------------------------------------------------------------------------------------
## RunState._volley: every attack (and every 이중 격발 follow-up) fires one shell carrying its pellets.
func volley(target: Dictionary, factor: float, count: int) -> bool:
	if not _perk("perk_siege_shell"): return false
	if s.bullets.size() >= 180: return true # the shot cap, as fire_bullet keeps it (the attack is spent)
	var kit: Dictionary = s.ShipKits.weapon("titan")
	var barrel: int = mini(count, int(s.barrel_bonus_shots()))
	var units: float = float(count - barrel) + float(barrel) * float(s.barrel_damage_factor())
	var amount: float = float(s.attack_damage()) * factor * float(kit.damage) * float(s.ShipKits.attack_factor(s)) * units * (1.0 + 0.35 * s.stat("plasma"))
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + s.stat("crit"))
	if crit: amount *= 2.0 + 0.01 * s.stat("crit_dmg")
	var heading: Vector2 = Vector2(s.aim) if Vector2(s.aim).length_squared() > 0.0 else Vector2.UP
	var from: Vector2 = Vector2(s.player) + heading * 20.0
	var box: Rect2 = Rect2(s.field)
	var to: Vector2 = Vector2(target.get("pos", from + heading * 400.0)).clamp(box.position, box.end)
	if from.distance_to(to) < SHELL_MIN_RANGE: to = from + (from.direction_to(to) if from.distance_to(to) > 0.5 else heading) * SHELL_MIN_RANGE
	var speed := SHELL_SPEED * float(s.velocity_scale())
	var direction := from.direction_to(to)
	s.bullets.append(shot({"pos": from, "velocity": direction * speed, "damage": amount, "radius": SHELL_HIT_RADIUS * float(s.bullet_size_factor()),
		"pierce": 0, "hit": {}, "age": 0.0, "drone": false, "crit": crit, "burst": true, "life_max": from.distance_to(to) / speed, "aim_at": to,
		"blast_radius": blast_radius(), "style": "titan_shell", "launch_angle": direction.angle(), "aim_id": int(target.get("id", 0))}))
	s.shots_fired = int(s.shots_fired) + 1
	s.event.emit("shoot")
	return true

func blast_radius() -> float:
	return SHELL_RADIUS * minf(float(s.bullet_size_factor()), SHELL_SIZE_CAP)

## RunState's bullet loop: the shell touched `victim` (or reached its point, `victim` empty) at `at`.
func shot_burst(bullet: Dictionary, victim: Dictionary, at: Vector2) -> void:
	var amount := float(bullet.damage)
	var radius := float(bullet.get("blast_radius", blast_radius()))
	var crit := bool(bullet.get("crit", false))
	var direct := victim
	if direct.is_empty():
		var best := INF
		for enemy: Dictionary in near(at, at, radius):
			if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or bool(enemy.get("mine_dead", false)): continue
			var d: float = at.distance_to(enemy.pos)
			if d <= radius + float(enemy.radius) and d < best:
				best = d
				direct = enemy
	var struck := {}
	if not direct.is_empty():
		struck[int(direct.id)] = true
		if int(direct.id) < 0: s.BossSpecial.hit_core(s, direct, amount)
		else: s.Effects.impact(s, bullet, direct) # the on-hit cards, on the one it hit only
	for enemy: Dictionary in near(at, at, radius):
		if enemy.hp <= 0 or struck.has(int(enemy.id)) or bool(enemy.get("untargetable", false)) or bool(enemy.get("mine_dead", false)): continue
		if at.distance_to(enemy.pos) > radius + float(enemy.radius): continue
		struck[int(enemy.id)] = true
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, amount * SHELL_SPLASH)
			continue
		var splash: float = amount * SHELL_SPLASH * (1.0 + s.stat("boss") if int(enemy.kind) in [13, 14] else 1.0)
		splash = s.Freeze.on_hit(s, enemy, splash)
		s.Effects.hit(s, "perk_siege_shell", enemy, splash, true, true, "crit" if crit else "blast")
		s.Freeze.after_hit(s, enemy)
	if _perk("perk_spall") and not direct.is_empty() and int(direct.id) >= 0:
		_spall(Vector2(bullet.velocity).normalized(), direct, amount, crit, struck)
	_add_fx(["siege_blast", at, Vector2.ZERO, BLAST_FX, radius])
	s.event.emit("explosion")
	if float(s.elapsed) - _last_shake >= SHAKE_GAP:
		_last_shake = float(s.elapsed)
		s.shake.emit(2.0, 0.08)

# --- 불굴 -------------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_indomitable") or float(s.elapsed) < indomitable_ready_at: return false
	indomitable_ready_at = float(s.elapsed) + INDOMITABLE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * INDOMITABLE_HEALTH)
	s._revived()
	indomitable_due = true # the fortress comes on the next tick (hurt() runs inside the hazard, shot and body loops)
	return true

func _fortress_revive() -> void:
	var at: Vector2 = s.player
	for shot_left: Dictionary in s.hostile.duplicate():
		if at.distance_to(shot_left.pos) <= CLEAR_RADIUS: s.hostile.erase(shot_left)
	s.shield = s.stat("shield")
	s.shield_lock = 0.0
	# 철벽 요새 as the ultimate makes it; the ultimate gauge is not touched.
	s.ult_fortress = s.Ultimates.FORTRESS_TIME
	s.ult_absorbed = 0.0
	s.fortress_half = false
	s.event.emit("ultimate_titan")
	_add_fx(["titan_rise", at, Vector2.ZERO, RISE_FX, 0.0])

# --- every tick -------------------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	spall_budget = SPALL_BUDGET
	if s.over: return
	if s.dying:
		rammed = {}
		return
	if indomitable_due:
		indomitable_due = false
		_fortress_revive()
	if not rammed.is_empty() and float(s.dash_time) <= 0.0: _throw()
	_blockers = false
	if _perk("perk_spall"):
		for e: Dictionary in s.enemies:
			if e.hp > 0 and int(e.kind) in [13, 14, 23]:
				_blockers = true
				break
	if not _fx.is_empty():
		for item: Array in _fx: item[3] = float(item[3]) - dt
		_fx = _fx.filter(func(item: Array) -> bool: return float(item[3]) > 0.0)
	if _upgrade("su_titan_siege"):
		var cur := Vector2(s.player)
		if _last_pos == Vector2.INF: _last_pos = cur
		var moved: bool = cur.distance_to(_last_pos) > 1.5 or float(s.dash_time) > 0.0
		_last_pos = cur
		if moved:
			_move_grace = maxf(0.0, _move_grace - dt)
			if _move_grace <= 0.0:
				_stand_time = 0.0
				siege_active = false
		else:
			_stand_time += dt
			_move_grace = SIEGE_MOVE_GRACE
			if _stand_time >= SIEGE_STAND_TIME: siege_active = true
	else:
		siege_active = false
	if not _missiles.is_empty(): _step_missiles(dt)

func _step_missiles(dt: float) -> void:
	for i in range(_missiles.size() - 1, -1, -1):
		var m: Dictionary = _missiles[i]
		m.life = float(m.life) - dt
		if float(m.life) <= 0.0:
			_missiles.remove_at(i)
			continue
		var pos := Vector2(m.pos)
		var best: Dictionary = {}
		var best_d := INF
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
			var d := pos.distance_squared_to(Vector2(enemy.pos))
			if d < best_d:
				best_d = d
				best = enemy
		if not best.is_empty():
			var desired := pos.direction_to(Vector2(best.pos)) * CITADEL_MISSILE_SPEED
			m.vel = Vector2(m.vel).lerp(desired, minf(1.0, dt * 8.0))
		pos += Vector2(m.vel) * dt
		m.pos = pos
		var hit_enemy: Dictionary = {}
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
			if pos.distance_to(Vector2(enemy.pos)) <= float(enemy.radius) + 12.0:
				hit_enemy = enemy
				break
		if not hit_enemy.is_empty():
			s.Effects.hit(s, "su_titan_citadel", hit_enemy, float(m.damage), true, true, "blast")
			_add_fx(["siege_blast", pos, Vector2.ZERO, 0.25, 36.0])
			_missiles.remove_at(i)

func _add_fx(item: Array) -> void:
	if String(item[0]) == "spall":
		var spalls := 0
		for other: Array in _fx:
			if String(other[0]) == "spall": spalls += 1
		if spalls >= SPALL_FX_CAP: return
	_fx.append(item)

# --- drawing ------------------------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	if siege_active:
		var hex := PackedVector2Array()
		for k in 7: hex.append(Vector2(s.player) + Vector2.from_angle(float(k) * TAU / 6.0) * 34.0)
		canvas.draw_polyline(hex, Color(TITAN_BLUE, 0.8), 2.5, true)
		glows.append([Vector2(s.player), 48.0, Color(TITAN_BLUE, 0.28)])
	for m: Dictionary in _missiles:
		var mp := Vector2(m.pos)
		var md := Vector2(m.vel).normalized()
		canvas.draw_line(mp - md * 12.0, mp + md * 4.0, Color(0.55, 0.85, 1.0, 0.95), 3.0, true)
		canvas.draw_circle(mp + md * 4.0, 3.5, Color(1, 1, 1, 0.95))
		glows.append([mp, 16.0, Color(TITAN_BLUE, 0.45)])
	if _perk("perk_ram_armor") and float(s.dash_time) > 0.0:
		# The prow while dashing: a blue wedge ahead of the hull with a white edge and two speed lines.
		var d: Vector2 = Vector2(s.dash_dir) if Vector2(s.dash_dir).length_squared() > 0.0 else Vector2.UP
		var side := d.orthogonal()
		var tip: Vector2 = Vector2(s.player) + d * 40.0
		var back: Vector2 = Vector2(s.player) + d * 14.0
		canvas.draw_colored_polygon(PackedVector2Array([tip, back + side * 18.0, back - side * 18.0]), Color(TITAN_BLUE, 0.35))
		canvas.draw_polyline(PackedVector2Array([back + side * 18.0, tip, back - side * 18.0]), Color(1, 1, 1, 0.9), 2.0, true)
		for k in 2:
			var flank := side * (20.0 if k == 0 else -20.0)
			canvas.draw_line(back + flank, back + flank - d * 26.0, Color(0.8, 0.9, 1.0, 0.6), 1.5, true)
		glows.append([tip, 40.0, Color(TITAN_BLUE, 0.4)])
	for bullet: Dictionary in s.bullets:
		if not bool(bullet.get("burst", false)) or not bullet.has("aim_at"): continue
		# Where the shell will burst and how wide: a dashed ring shrinking onto the blast radius as it arrives.
		var left := clampf(1.0 - float(bullet.age) / maxf(0.01, float(bullet.get("life_max", 1.0))), 0.0, 1.0)
		var r := float(bullet.get("blast_radius", SHELL_RADIUS)) * (1.0 + 0.1 * left)
		for k in 12:
			var a := float(k) * TAU / 12.0
			canvas.draw_arc(bullet.aim_at, r, a, a + TAU / 24.0, 4, Color(TITAN_BLUE, 0.3), 1.5, true)
	for item: Array in _fx:
		var life := float(item[3])
		match String(item[0]):
			"spall":
				var go := 1.0 - life / SPALL_FX
				var a: Vector2 = item[1]
				var b: Vector2 = item[2]
				var head := a.lerp(b, minf(1.0, go / 0.4))
				var tail := a.lerp(b, maxf(0.0, (go - 0.4) / 0.6))
				canvas.draw_line(tail, head, TITAN_BLUE, 2.5, true)
				canvas.draw_line(tail, head, Color(1, 1, 1, 0.9), 1.0, true)
				if go < 0.3: canvas.draw_circle(a, 2.0, Color(1, 1, 1, 0.9))
			"ram_hit":
				var t := 1.0 - life / 0.25
				var size := float(item[4]) * (0.6 + 0.6 * t)
				for k in 6:
					var d := Vector2.from_angle(float(k) * TAU / 6.0 + 0.3)
					canvas.draw_line(item[1], Vector2(item[1]) + d * size, Color(0.85, 0.93, 1.0, 0.9 * (1.0 - t)), 2.0, true)
			"ram_wake":
				var t := 1.0 - life / 0.4
				var d: Vector2 = item[2]
				for turn: float in [1.0, -1.0]:
					canvas.draw_line(item[1], Vector2(item[1]) - d.rotated(deg_to_rad(35.0) * turn) * 70.0, Color(0.75, 0.88, 1.0, 0.7 * (1.0 - t)), 2.0, true)
			"siege_blast":
				var t := 1.0 - life / BLAST_FX
				var r := float(item[4])
				if t < 0.14: canvas.draw_circle(item[1], r * 0.5, Color(1, 1, 1, 0.55 * (1.0 - t / 0.14)))
				canvas.draw_circle(item[1], r * lerpf(0.4, 1.0, minf(1.0, t * 2.0)), Color(TITAN_BLUE, 0.22 * (1.0 - t)))
				canvas.draw_arc(item[1], r, 0.0, TAU, 48, Color(0.75, 0.88, 1.0, 0.85 * (1.0 - t)), 3.0, true)
				for k in 8:
					var d := Vector2.from_angle(float(k) * TAU / 8.0 + 0.4)
					var p: Vector2 = Vector2(item[1]) + d * r * lerpf(0.3, 1.2, t)
					canvas.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(TITAN_BLUE, 0.8 * (1.0 - t)), true)
				if t < 0.5: glows.append([item[1], r * 1.2, Color(TITAN_BLUE, 0.35 * (1.0 - t * 2.0))])
			"titan_rise":
				var t := 1.0 - life / RISE_FX
				var pull := clampf(t / 0.6, 0.0, 1.0)
				for k in 6:
					var p: Vector2 = Vector2(s.player) + Vector2.from_angle(float(k) * TAU / 6.0) * lerpf(90.0, 22.0, pull)
					var plate := PackedVector2Array()
					for j in 6: plate.append(p + Vector2.from_angle(float(j) * TAU / 6.0) * 7.0)
					canvas.draw_colored_polygon(plate, Color(TITAN_BLUE, 0.85 * (1.0 - maxf(0.0, t - 0.6) / 0.4)))
				if t > 0.55 and t < 0.75: glows.append([s.player, 70.0, Color(1, 1, 1, 0.5)])

## The cast of the ultimate, this ship's own look over world.gd's common flash (P3-01: moved from world._draw_ult_cast unchanged).
func draw_ult_cast(canvas: Node2D, _glows: Array, cast: float, at: Vector2, reach: float, col: Color, view: Rect2) -> void:
	var fade: float = 1.0 - cast
	var quick: float = clampf(cast * 2.2, 0.0, 1.0)
	var burst: bool = reach > 400.0 # the shockwave ending the fortress is the biggest ring
	for k in 2:
		var ring: float = clampf(cast * 1.3 - float(k) * 0.2, 0.0, 1.0)
		var hex := PackedVector2Array()
		for i in 7: hex.append(at + Vector2.from_angle(float(i) * TAU / 6.0 + 0.5) * reach * (0.15 + 0.85 * ring))
		canvas.draw_colored_polygon(hex.slice(0, 6), Color(col, 0.08 * (1.0 - ring)))
		canvas.draw_polyline(hex, Color(0.85, 0.95, 1.0, 0.95 * (1.0 - ring)), 8.0 * (1.0 - ring) + 2.0, false)
	for i in 6:
		var d := Vector2.from_angle(float(i) * TAU / 6.0 + 0.5)
		canvas.draw_line(at + d * reach * 0.1, at + d * reach * (0.15 + 0.85 * quick), Color(0.85, 0.95, 1.0, 0.8 * fade), 3.0, false)
	if burst: canvas.draw_rect(view, Color(1, 1, 1, 0.2 * fade * fade))
