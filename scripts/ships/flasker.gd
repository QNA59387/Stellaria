extends "res://scripts/ships/ship_module.gd"
## 플라시커 (3,000 코인, 독 속성):
## - Primary Weapon (좌클릭 맹독 유리병): Slow fire rate; throws a glass bottle creating a long-lasting Poison Puddle (95px, 8.0s).
##   * Overlapping puddles STACK their 0.5s attack-damage ticks (2 puddles = 2x attack damage!).
##   * Poison DoT itself stays NON-STACKING (refreshes once per enemy).
## - Right-Click (촉매 기폭): Simultaneously detonates and consumes ALL regular Poison Puddles for burst AoE damage!
##   * NEVER detonates Ultimate puddles!
## - Ultimate (대범람 웅덩이, 10.0s, Space cancelable):
##   * Drops 5 HUGE non-overlapping random puddles (155px) across the screen.
##   * Inside Ultimate puddles: Poison tick speed DOUBLES (2x) AND attack-damage tick halves (0.5s -> 0.25s)!
##   * When Ultimate ends (or Space canceled): all 5 giant Ultimate puddles AUTOMATICALLY detonate!

const KIT := {"flasker": true, "poison_core": true}

const BASE_COOLDOWN := 0.85
const FLASK_SPEED := 520.0
const PUDDLE_RADIUS := 95.0
const PUDDLE_LIFE := 8.0
const PUDDLE_TICK := 0.50
const PUDDLE_DMG_MULT := 0.95
const MAX_REGULAR_PUDDLES := 10
const DETONATE_DMG_MULT := 2.40

const ULT_DURATION := 10.0
const ULT_PUDDLE_COUNT := 5
const ULT_PUDDLE_RADIUS := 155.0
const ULT_PUDDLE_TICK := 0.25
const ULT_DETONATE_DMG_MULT := 4.20
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.50

var fire_cd := 0.0
var ult_time := 0.0
var _ult_total_dur := ULT_DURATION
var _revive_ready_at := -999.0

var flasks: Array[Dictionary] = [] # [{pos, target, vel, life, dmg}]
var puddles: Array[Dictionary] = [] # [{pos, radius, life, max_life, tick, is_ult, dmg}]
var bursts: Array[Dictionary] = [] # [{pos, radius, life, max_life, is_ult}]

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return float(s.stat(id)) > 0.0

func own_gun() -> bool:
	return true

func _puddle_radius() -> float:
	var r := PUDDLE_RADIUS
	if _su("su_flasker_wide"): r *= 1.25
	if _perk("perk_flasker_20b"): r *= 1.25
	return r

func _max_regular_puddles() -> int:
	return 14 if _su("su_flasker_overflow") else MAX_REGULAR_PUDDLES

func fire(target: Dictionary, dt: float) -> void:
	fire_cd -= dt
	if fire_cd > 0.0: return
	var rate := maxf(0.15, float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)))
	fire_cd = BASE_COOLDOWN / rate
	var origin := Vector2(s.player)
	var dest := Vector2(target.pos) if not target.is_empty() else origin + Vector2(s.aim).normalized() * 240.0
	var dir := origin.direction_to(dest)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	s.aim = dir
	var dist := clampf(origin.distance_to(dest), 60.0, 520.0)
	dest = origin + dir * dist
	var spd := FLASK_SPEED * clampf(float(s.velocity_scale()), 0.75, 1.6)
	flasks.append({
		"pos": origin + dir * 16.0,
		"target": dest,
		"vel": dir * spd,
		"life": dist / maxf(1.0, spd),
		"dmg": float(s.attack_damage()) * (1.20 if _su("su_flasker_acid") else 1.0),
	})
	if not target.is_empty(): s.Hack.on_attack(s, target)
	s.event.emit("shoot")

func _spawn_regular_puddle(at: Vector2, base_dmg: float) -> void:
	var dur := (11.0 if _su("su_flasker_overflow") else PUDDLE_LIFE) + float(s.meta_trait("mech_puddle_dur"))
	puddles.append({
		"pos": at,
		"radius": _puddle_radius(),
		"life": dur,
		"max_life": dur,
		"tick": 0.0,
		"is_ult": false,
		"dmg": base_dmg,
	})
	# Cap regular puddles (never evict ult puddles)
	var reg_indices: Array[int] = []
	for i in puddles.size():
		if not bool(puddles[i].is_ult): reg_indices.append(i)
	while reg_indices.size() > _max_regular_puddles():
		puddles.remove_at(reg_indices.pop_front())
		for k in reg_indices.size(): reg_indices[k] -= 1

func right_click() -> bool:
	var detonated := 0
	var mult := DETONATE_DMG_MULT * (1.40 if _su("su_flasker_catalyst") else 1.0)
	var crit_chance := minf(1.0, 0.05 + float(s.stat("crit")) + bonus_crit())
	var crit_mult := 2.0 + 0.01 * float(s.stat("crit_dmg"))
	for i in range(puddles.size() - 1, -1, -1):
		var p: Dictionary = puddles[i]
		if bool(p.is_ult): continue # Right-click NEVER detonates Ultimate puddles!
		detonated += 1
		_detonate_puddle(p, mult, crit_chance, crit_mult)
		puddles.remove_at(i)
	if detonated > 0:
		s.shake.emit(5.0, 0.22)
		s.event.emit("explosion")
		return true
	return false

func _detonate_puddle(p: Dictionary, mult: float, crit_chance: float, crit_mult: float) -> void:
	var c := Vector2(p.pos)
	var r := float(p.radius) * 1.35
	var is_u := bool(p.is_ult)
	bursts.append({"pos": c, "radius": r, "life": 0.40, "max_life": 0.40, "is_ult": is_u})
	var p_dur := 5.5 if _perk("perk_flasker_20a") else 3.5
	for e: Dictionary in s.enemies.duplicate():
		if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)): continue
		if c.distance_to(Vector2(e.pos)) > r + float(e.radius): continue
		var crit: bool = float(s.rng.randf()) < crit_chance
		var dmg := float(p.dmg) * mult * (crit_mult if crit else 1.0)
		s.Effects.hit(s, "ult" if is_u else "main", e, dmg, true, true, "crit" if crit else "blast")
		s.Effects.apply_poison(s, e, p_dur)
		if _perk("perk_flasker_20a"):
			e.chill_until = maxf(float(e.get("chill_until", -1.0)), float(s.elapsed) + 2.5)

func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	var dur := ULT_DURATION + float(s.meta_trait("ult_dur"))
	_ult_total_dur = dur
	ult_time = dur
	var area: Rect2 = s.play_rect()
	var margin := 120.0
	var placed: Array[Vector2] = []
	var count := ULT_PUDDLE_COUNT + (1 if _su("su_flasker_deluge") else 0)
	var r := ULT_PUDDLE_RADIUS * (1.0 + float(s.meta_trait("ult_power")) * 0.15)
	var min_sep := 230.0
	var base_dmg := float(s.attack_damage()) * (1.20 if _su("su_flasker_acid") else 1.0)
	for _k in count:
		var chosen := Vector2(
			s.rng.randf_range(area.position.x + margin, area.end.x - margin),
			s.rng.randf_range(area.position.y + margin, area.end.y - margin)
		)
		for _attempt in 18:
			var cand := Vector2(
				s.rng.randf_range(area.position.x + margin, area.end.x - margin),
				s.rng.randf_range(area.position.y + margin, area.end.y - margin)
			)
			var ok := true
			for prev: Vector2 in placed:
				if cand.distance_to(prev) < min_sep:
					ok = false
					break
			if ok:
				chosen = cand
				break
		placed.append(chosen)
		puddles.append({
			"pos": chosen,
			"radius": r,
			"life": dur,
			"max_life": dur,
			"tick": 0.0,
			"is_ult": true,
			"dmg": base_dmg,
		})

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	if ult_time <= 0.0:
		_detonate_ult_puddles()

func _detonate_ult_puddles() -> void:
	var mult := ULT_DETONATE_DMG_MULT * (1.0 + float(s.meta_trait("ult_power"))) * (1.60 if _perk("perk_flasker_30a") else 1.0)
	var crit_chance := minf(1.0, 0.05 + float(s.stat("crit")) + bonus_crit())
	var crit_mult := 2.0 + 0.01 * float(s.stat("crit_dmg"))
	var spawned := 0
	for i in range(puddles.size() - 1, -1, -1):
		var p: Dictionary = puddles[i]
		if not bool(p.is_ult): continue
		var pos := Vector2(p.pos)
		var base_dmg := float(p.dmg)
		_detonate_puddle(p, mult, crit_chance, crit_mult)
		puddles.remove_at(i)
		if _perk("perk_flasker_30a") and spawned < 3:
			_spawn_regular_puddle(pos, base_dmg)
			spawned += 1
	s.shake.emit(8.0, 0.35)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return _ult_total_dur

func cancel_ultimate() -> bool:
	if ult_time <= 0.0: return false
	ult_time = 0.0
	_detonate_ult_puddles()
	return true

func step(dt: float) -> void:
	for i in range(bursts.size() - 1, -1, -1):
		bursts[i].life = float(bursts[i].life) - dt
		if float(bursts[i].life) <= 0.0: bursts.remove_at(i)

	# Flight of thrown glass flasks
	for i in range(flasks.size() - 1, -1, -1):
		var fl: Dictionary = flasks[i]
		fl.pos = Vector2(fl.pos) + Vector2(fl.vel) * dt
		fl.life = float(fl.life) - dt
		if float(fl.life) <= 0.0:
			_spawn_regular_puddle(Vector2(fl.target), float(fl.dmg))
			flasks.remove_at(i)

	# Step all puddles: each puddle ticks its own attack damage independently (overlap = 2x/3x dmg!)
	# while Poison refreshes non-stacking once per enemy.
	var crit_chance := minf(1.0, 0.05 + float(s.stat("crit")) + bonus_crit())
	var crit_mult := 2.0 + 0.01 * float(s.stat("crit_dmg"))
	for i in range(puddles.size() - 1, -1, -1):
		var p: Dictionary = puddles[i]
		var is_u := bool(p.is_ult)
		if not is_u:
			p.life = float(p.life) - dt
			if float(p.life) <= 0.0:
				puddles.remove_at(i)
				continue
		p.tick = float(p.tick) - dt
		var c := Vector2(p.pos)
		var r := float(p.radius)
		var fire_tick := float(p.tick) <= 0.0
		if fire_tick:
			p.tick = ULT_PUDDLE_TICK if is_u else PUDDLE_TICK
		for e: Dictionary in s.enemies.duplicate():
			if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)): continue
			if c.distance_to(Vector2(e.pos)) > r + float(e.radius): continue
			s.Effects.apply_poison(s, e, 2.5)
			if is_u:
				e.poison_ult_haste_until = maxf(float(e.get("poison_ult_haste_until", -1.0)), float(s.elapsed) + 0.35)
			if fire_tick:
				var force_crit := _perk("perk_flasker_20b") and _overlap_count(Vector2(e.pos)) >= 3
				var crit: bool = force_crit or float(s.rng.randf()) < crit_chance
				var dmg := float(p.dmg) * PUDDLE_DMG_MULT * (crit_mult if crit else 1.0)
				s.Effects.hit(s, "ult" if is_u else "main", e, dmg, true, true, "crit" if crit else "")

func _overlap_count(at: Vector2) -> int:
	var n := 0
	for p: Dictionary in puddles:
		if at.distance_to(Vector2(p.pos)) <= float(p.radius): n += 1
	return n

func save_from_death() -> bool:
	if not _perk("perk_flasker_30b") or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	for k in 3:
		var ang := float(k) * TAU / 3.0
		_spawn_regular_puddle(Vector2(s.player) + Vector2.from_angle(ang) * 90.0, float(s.attack_damage()))
	return true

func draw_ground(canvas: Node2D) -> void:
	for p: Dictionary in puddles:
		var c := Vector2(p.pos)
		var r := float(p.radius)
		var is_u := bool(p.is_ult)
		var alpha := 1.0 if is_u else clampf(float(p.life) / 1.5, 0.25, 1.0)
		var col := Color(0.58, 1.0, 0.20) if is_u else Color(0.32, 0.92, 0.42)
		canvas.draw_circle(c, r, Color(col, (0.20 if is_u else 0.14) * alpha))
		canvas.draw_arc(c, r, 0.0, TAU, 44, Color(col, (0.85 if is_u else 0.60) * alpha), 3.2 if is_u else 2.2, true)
	for b: Dictionary in bursts:
		var u := 1.0 - float(b.life) / maxf(0.01, float(b.max_life))
		var col := Color(0.70, 1.0, 0.22) if bool(b.is_ult) else Color(0.45, 1.0, 0.45)
		canvas.draw_circle(Vector2(b.pos), float(b.radius) * (0.3 + 0.7 * u), Color(col, (1.0 - u) * 0.45))
		canvas.draw_arc(Vector2(b.pos), float(b.radius) * (0.3 + 0.7 * u), 0.0, TAU, 36, Color(1.0, 1.0, 0.7, (1.0 - u) * 0.9), 3.0, true)

func draw(canvas: Node2D, glows: Array) -> void:
	for fl: Dictionary in flasks:
		var p := Vector2(fl.pos)
		canvas.draw_circle(p, 7.0, Color(0.42, 1.0, 0.45, 0.90))
		canvas.draw_arc(p, 8.0, 0.0, TAU, 16, Color(0.92, 1.0, 0.95, 0.85), 1.6, true)
		glows.append([p, 18.0, Color(0.42, 1.0, 0.45, 0.35)])
