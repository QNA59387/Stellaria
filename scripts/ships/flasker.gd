extends "res://scripts/ships/ship_module.gd"
## 플라시커 (3,000 코인, 독 속성):
## - Primary Weapon (좌클릭 맹독 유리병): Throws glass flask creating Poison Puddle (95px, 8s; SU1 bounces 1 extra time +140px for a 2nd puddle!).
##   * Overlapping puddles STACK 0.5s attack-damage ticks (SU2 adds +20% bonus mult per overlapping puddle + +30% Poison dmg!).
##   * Poison DoT itself stays NON-STACKING (refreshes once per enemy).
## - Right-Click (촉매 기폭): Detonates ALL regular puddles (NEVER Ultimate puddles!).
##   * SU3: Radius +30%, dmg +50%, clears enemy shots, and adjacent puddles domino-chain every 0.12s with +15% dmg per chain step (NO CAP!).
##   * SU4: Regular puddle duration 12s, cap 15; every puddle detonated via Right-Click restores +3 shield & +2% ult gauge (NO CAP!).
## - Ultimate (대범람 웅덩이, 10.0s, Space cancelable):
##   * Drops 5 (SU5: 7) HUGE non-overlapping puddles (155px); Poison tick 2x, puddle attack tick 0.25s; SU5 pulls enemies inward.
##   * Auto-detonates on end/cancel (SU5: +50% dmg & 100% refills duration of all existing regular puddles!).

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
const ACID_SLOW := 0.20 # SU1 연쇄 튕김 플라스크: meteors on a regular puddle move 20% slower
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.50

var fire_cd := 0.0
var ult_time := 0.0
var _ult_total_dur := ULT_DURATION
var _revive_ready_at := -999.0

var flasks: Array[Dictionary] = [] # [{pos, target, vel, dir, life, dmg, bounces_left}]
var puddles: Array[Dictionary] = [] # [{pos, radius, life, max_life, tick, is_ult, dmg}]
var domino_queue: Array[Dictionary] = [] # SU3: [{puddle, delay, chain_step}]
var bursts: Array[Dictionary] = [] # [{pos, radius, life, max_life, is_ult}]

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return float(s.stat(id)) > 0.0

func own_gun() -> bool:
	return true

func _puddle_radius(scale: float = 1.0) -> float:
	var r := PUDDLE_RADIUS * scale
	if _su("su_flasker_wide"): r *= 1.25
	if _perk("perk_flasker_20b"): r *= 1.25
	return r

func _max_regular_puddles() -> int:
	return 15 if _su("su_flasker_overflow") else MAX_REGULAR_PUDDLES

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
		"dir": dir,
		"life": dist / maxf(1.0, spd),
		"dmg": float(s.attack_damage()) * (1.25 if _su("su_flasker_acid") else 1.0),
		"bounces_left": 1 if _su("su_flasker_acid") else 0,
	})
	if not target.is_empty(): s.Hack.on_attack(s, target)
	s.event.emit("shoot")

func _spawn_regular_puddle(at: Vector2, base_dmg: float, radius_scale: float = 1.0) -> void:
	var dur := (12.0 if _su("su_flasker_overflow") else PUDDLE_LIFE) + float(s.meta_trait("mech_puddle_dur"))
	puddles.append({
		"pos": at,
		"radius": _puddle_radius(radius_scale),
		"life": dur,
		"max_life": dur,
		"tick": 0.0,
		"is_ult": false,
		"dmg": base_dmg,
	})
	var reg_indices: Array[int] = []
	for i in puddles.size():
		if not bool(puddles[i].is_ult): reg_indices.append(i)
	while reg_indices.size() > _max_regular_puddles():
		puddles.remove_at(reg_indices.pop_front())
		for k in reg_indices.size(): reg_indices[k] -= 1

## The ship's own button (PC right click, run.gd / test_zone.gd): detonates every regular puddle (right_click). Without this
## override the base ShipModule.ship_action returned false, so 촉매 기폭 never ran in real play (2026-12-15 fix).
func ship_action(_at: Vector2) -> bool:
	if s.over or s.dying or s.paused or s.pilot0_downed: return false
	return right_click()

func right_click() -> bool:
	var regulars: Array[Dictionary] = []
	for i in range(puddles.size() - 1, -1, -1):
		if not bool(puddles[i].is_ult): # Right-click NEVER detonates Ultimate puddles!
			regulars.append(puddles[i])
			puddles.remove_at(i)
	if regulars.is_empty(): return false
	var crit_chance := minf(1.0, 0.05 + float(s.stat("crit")) + bonus_crit())
	var crit_mult := 2.0 + 0.01 * float(s.stat("crit_dmg"))
	if _su("su_flasker_catalyst"):
		# SU3 Domino Catalyst: the puddle nearest the ship goes first, then each next one is the nearest to the last that blew
		# (a chain from puddle to puddle), 0.12 s apart with +15% per chain step and no cap (2026-12-15 user: "90% 제한 두지마").
		regulars = _domino_order(regulars, Vector2(s.player))
		var step_idx := 0
		for p: Dictionary in regulars:
			if step_idx == 0:
				_detonate_puddle(p, DETONATE_DMG_MULT * 1.50, crit_chance, crit_mult, true)
				_grant_overflow_refund()
			else:
				domino_queue.append({"puddle": p, "delay": 0.12 * float(step_idx), "chain_step": step_idx})
			step_idx += 1
	else:
		for p: Dictionary in regulars:
			_detonate_puddle(p, DETONATE_DMG_MULT, crit_chance, crit_mult, false)
			_grant_overflow_refund()
	s.shake.emit(5.0, 0.22)
	s.event.emit("explosion")
	return true

func _domino_order(list: Array[Dictionary], start: Vector2) -> Array[Dictionary]:
	var left: Array[Dictionary] = list.duplicate()
	var out: Array[Dictionary] = []
	var at := start
	while not left.is_empty():
		var best := 0
		var best_d2 := INF
		for k in left.size():
			var d2 := at.distance_squared_to(Vector2(left[k].pos))
			if d2 < best_d2:
				best_d2 = d2
				best = k
		var p: Dictionary = left[best]
		left.remove_at(best)
		out.append(p)
		at = Vector2(p.pos)
	return out

func _grant_overflow_refund() -> void:
	if not _su("su_flasker_overflow"): return
	# SU4: +3 shield & +2% ult per detonated puddle (NO CAP!)
	var max_sh := float(s.stat("shield"))
	if max_sh > 0.0:
		s.shield = minf(max_sh, float(s.shield) + 3.0)
	s.ult_charge = minf(100.0, float(s.ult_charge) + 2.0)

func _detonate_puddle(p: Dictionary, mult: float, crit_chance: float, crit_mult: float, wipe_shots: bool) -> void:
	var c := Vector2(p.pos)
	var r_scale := 1.35 * (1.30 if (not bool(p.is_ult) and _su("su_flasker_catalyst")) else 1.0)
	var r := float(p.radius) * r_scale
	var is_u := bool(p.is_ult)
	bursts.append({"pos": c, "radius": r, "life": 0.40, "max_life": 0.40, "is_ult": is_u})
	if wipe_shots:
		for h: Dictionary in s.hostile.duplicate():
			if c.distance_to(Vector2(h.pos)) <= r:
				s.hostile.erase(h)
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
	var count := 7 if _su("su_flasker_deluge") else ULT_PUDDLE_COUNT
	var r := ULT_PUDDLE_RADIUS * (1.0 + float(s.meta_trait("ult_power")) * 0.15)
	var min_sep := 215.0 if count > 5 else 230.0
	var base_dmg := float(s.attack_damage()) * (1.25 if _su("su_flasker_acid") else 1.0)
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
	var mult := ULT_DETONATE_DMG_MULT * (1.0 + float(s.meta_trait("ult_power"))) * (1.50 if _su("su_flasker_deluge") else 1.0) * (1.60 if _perk("perk_flasker_30a") else 1.0)
	var crit_chance := minf(1.0, 0.05 + float(s.stat("crit")) + bonus_crit())
	var crit_mult := 2.0 + 0.01 * float(s.stat("crit_dmg"))
	var spawned := 0
	for i in range(puddles.size() - 1, -1, -1):
		var p: Dictionary = puddles[i]
		if not bool(p.is_ult): continue
		var pos := Vector2(p.pos)
		var base_dmg := float(p.dmg)
		_detonate_puddle(p, mult, crit_chance, crit_mult, false)
		puddles.remove_at(i)
		if _perk("perk_flasker_30a") and spawned < 3:
			_spawn_regular_puddle(pos, base_dmg)
			spawned += 1
	if _su("su_flasker_deluge"):
		# SU5: 100% refill duration of all remaining regular puddles!
		for p: Dictionary in puddles:
			if not bool(p.is_ult):
				p.life = float(p.max_life)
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

	# SU3 Domino chain detonations (uncapped +15% per chain step!)
	var crit_chance := minf(1.0, 0.05 + float(s.stat("crit")) + bonus_crit())
	var crit_mult := 2.0 + 0.01 * float(s.stat("crit_dmg"))
	for i in range(domino_queue.size() - 1, -1, -1):
		var item: Dictionary = domino_queue[i]
		item.delay = float(item.delay) - dt
		if float(item.delay) <= 0.0:
			var step_bonus := 1.0 + 0.15 * float(int(item.chain_step))
			_detonate_puddle(item.puddle, DETONATE_DMG_MULT * 1.50 * step_bonus, crit_chance, crit_mult, true)
			_grant_overflow_refund()
			domino_queue.remove_at(i)

	# Flight of thrown glass flasks (with SU1 1x bounce!)
	for i in range(flasks.size() - 1, -1, -1):
		var fl: Dictionary = flasks[i]
		fl.pos = Vector2(fl.pos) + Vector2(fl.vel) * dt
		fl.life = float(fl.life) - dt
		if float(fl.life) <= 0.0:
			var land := Vector2(fl.target)
			var is_bounce := int(fl.bounces_left) < (1 if _su("su_flasker_acid") else 0)
			_spawn_regular_puddle(land, float(fl.dmg), 0.85 if is_bounce else 1.0)
			if int(fl.bounces_left) > 0:
				fl.bounces_left = int(fl.bounces_left) - 1
				var dir := Vector2(fl.dir).normalized()
				var next_dest := land + dir * 140.0
				var area: Rect2 = s.play_rect()
				next_dest = Vector2(clampf(next_dest.x, area.position.x + 40.0, area.end.x - 40.0), clampf(next_dest.y, area.position.y + 40.0, area.end.y - 40.0))
				var spd := maxf(100.0, Vector2(fl.vel).length())
				fl.pos = land
				fl.target = next_dest
				fl.life = land.distance_to(next_dest) / spd
			else:
				flasks.remove_at(i)

	# Step all puddles: overlapping puddles STACK attack-damage ticks independently, while Poison refreshes non-stacking.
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
			var ep := Vector2(e.pos)
			if c.distance_to(ep) > r + float(e.radius): continue
			s.Effects.apply_poison(s, e, 2.5)
			if _su("su_flasker_acid") and not is_u and int(e.kind) not in [13, 14]:
				s.Effects.apply_slow(s, e, ACID_SLOW, 0.45)
			if is_u:
				e.poison_ult_haste_until = maxf(float(e.get("poison_ult_haste_until", -1.0)), float(s.elapsed) + 0.35)
				if _su("su_flasker_deluge") and int(e.kind) not in [13, 14]:
					var pull := ep.direction_to(c)
					e.pos = ep + pull * minf(ep.distance_to(c), 35.0 * dt)
			var ov := _overlap_count(ep)
			if _su("su_flasker_wide") and ov >= 2:
				e.poison_boost_until = maxf(float(e.get("poison_boost_until", -1.0)), float(s.elapsed) + 0.6)
				e.poison_dmg_mult = maxf(float(e.get("poison_dmg_mult", 1.0)), 1.30)
			if fire_tick:
				var force_crit := _perk("perk_flasker_20b") and ov >= 3
				var crit: bool = force_crit or float(s.rng.randf()) < crit_chance
				# SU2: each puddle's own tick gets +20% for every other puddle on the spot (2 puddles 2 x 1.2 = 2.4x, 3 puddles 3 x 1.4 = 4.2x).
				var ov_mult := (1.0 + 0.20 * float(ov - 1)) if (_su("su_flasker_wide") and ov >= 2) else 1.0
				var dmg := float(p.dmg) * PUDDLE_DMG_MULT * ov_mult * (crit_mult if crit else 1.0)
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
