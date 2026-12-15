extends "res://scripts/ships/ship_module.gd"
## 세라핌 (3,000 코인, 체력 속성, 협동/멀티 지원형):
## - Overhealth Cap: Self up to +100% Max HP, Co-op allies up to +50% Max HP.
## - Primary Weapon (성광 빔): Slow firing piercing straight beam; damage scales with HP regen/sec.
##   * Pierces up to 5 enemies, losing 20% width & damage per hit (100% -> 80% -> 60% -> 40% -> 20%).
##   * Hitting an ally heals them (or grants Overhealth up to 50% Max HP if full HP).
## - Passive (자비의 곡사): When the beam hits an enemy, launches a curved golden bolt to the nearest co-op ally,
##   healing/overhealing them and vanishing immediately on arrival.
## - Ultimate (성역의 고동, 12.0s, Space cancelable):
##   * On cast: self heals to 100% HP immediately.
##   * Every 0.5s inside sanctuary ring (340px):
##     - Self: +10% Max HP Overhealth (cap 100%).
##     - Allies in ring: +25% Max HP heal + +10% Max HP Overhealth (cap 50%).
##     - Enemies in ring: receive heal + Overhealth recorded as sanctuary debt.
##   * On End (or Space cancel!): detonates all tracked enemies for (1.5 * healed + 1.0 * overhealth)!
##     Real bosses (13/14) take a small capped hit; mini-boss Dimensional Rusher (26) takes the FULL 100%!

const KIT := {"seraphim": true}

const BASE_COOLDOWN := 0.82
const BEAM_REACH := 920.0
const BEAM_BASE_WIDTH := 22.0
const MAX_PIERCE := 5
const ATTEN_STEP := 0.20

const ULT_DURATION := 12.0
const ULT_TICK := 0.50
const ULT_RADIUS := 340.0
const BOSS_DETONATE_CAP := 0.06
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.50

var fire_cd := 0.0
var ult_time := 0.0
var _ult_total_dur := ULT_DURATION
var _ult_tick := 0.0
var _ult_debt: Dictionary = {} # enemy_id -> {healed, overhealth}
var _revive_ready_at := -999.0

var beams: Array[Dictionary] = [] # [{from, to, width, life, max_life}]
var heal_bolts: Array[Dictionary] = [] # [{p0, p1, p2, t, dur, pilot_idx, amount}]
var _detonations: Array[Dictionary] = [] # [{pos, radius, life, max_life}]

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return float(s.stat(id)) > 0.0

func own_gun() -> bool:
	return true

func _beam_damage() -> float:
	var regen := maxf(0.0, float(s.hp_regen_rate()))
	var regen_scale := 0.28 if _su("su_seraphim_grace") else 0.20
	regen_scale += float(s.meta_trait("mech_regen_dmg"))
	return float(s.attack_damage()) * (1.45 + regen * regen_scale)

func _ult_radius() -> float:
	var r := ULT_RADIUS
	if _su("su_seraphim_halo"): r += 80.0
	if _perk("perk_seraphim_20b"): r += 100.0
	return r

func fire(target: Dictionary, dt: float) -> void:
	fire_cd -= dt
	if fire_cd > 0.0: return
	var rate := maxf(0.15, float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)))
	fire_cd = BASE_COOLDOWN / rate
	var origin := Vector2(s.player)
	var dir := Vector2(s.aim)
	if not target.is_empty():
		var d := origin.direction_to(Vector2(target.pos))
		if d.length_squared() > 0.001: dir = d
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	s.aim = dir
	_cast_beam(origin, dir)
	if not target.is_empty(): s.Hack.on_attack(s, target)

func _cast_beam(origin: Vector2, dir: Vector2) -> void:
	var end := origin + dir * BEAM_REACH
	var base_dmg := _beam_damage()
	var max_hits := (MAX_PIERCE + 2) if _su("su_seraphim_prism") else MAX_PIERCE
	var hit_list: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if float(enemy.hp) <= 0.0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var epos := Vector2(enemy.pos)
		var closest := Geometry2D.get_closest_point_to_segment(epos, origin, end)
		var dist_line := closest.distance_to(epos)
		if dist_line <= BEAM_BASE_WIDTH * 0.5 + float(enemy.radius):
			hit_list.append({"enemy": enemy, "proj": origin.distance_to(epos)})
	hit_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.proj) < float(b.proj))

	var seg_start := origin
	var hit_count := 0
	var any_enemy_hit := false
	var last_hit_pos := end
	var crit_chance := minf(1.0, 0.05 + float(s.stat("crit")) + bonus_crit())
	var crit_mult := 2.0 + 0.01 * float(s.stat("crit_dmg"))
	for entry: Dictionary in hit_list:
		if hit_count >= max_hits: break
		var factor := maxf(0.20, 1.0 - ATTEN_STEP * float(hit_count))
		var width := BEAM_BASE_WIDTH * factor
		var enemy: Dictionary = entry.enemy
		var epos := Vector2(enemy.pos)
		var closest := Geometry2D.get_closest_point_to_segment(epos, origin, end)
		if closest.distance_to(epos) > width * 0.5 + float(enemy.radius): continue
		beams.append({"from": seg_start, "to": epos, "width": width, "life": 0.20, "max_life": 0.20})
		seg_start = epos
		last_hit_pos = epos
		hit_count += 1
		any_enemy_hit = true
		var crit: bool = float(s.rng.randf()) < crit_chance
		var dmg := base_dmg * factor * (crit_mult if crit else 1.0)
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, dmg)
		else:
			s.Effects.hit(s, "main", enemy, dmg, true, true, "crit" if crit else "")
	if hit_count < max_hits:
		var rem_w := BEAM_BASE_WIDTH * maxf(0.20, 1.0 - ATTEN_STEP * float(hit_count))
		beams.append({"from": seg_start, "to": end, "width": rem_w, "life": 0.20, "max_life": 0.20})
	if hit_count >= max_hits and _perk("perk_seraphim_30a"):
		_detonations.append({"pos": last_hit_pos, "radius": 135.0, "life": 0.38, "max_life": 0.38})
		for e: Dictionary in s.enemies.duplicate():
			if float(e.hp) <= 0.0: continue
			if last_hit_pos.distance_to(Vector2(e.pos)) <= 135.0 + float(e.radius):
				s.Effects.hit(s, "perk_seraphim_30a", e, base_dmg * 1.4, true, true, "blast")

	# Direct ally heal along the beam (co-op wingmen)
	var ally_heal := base_dmg * (0.85 if _su("su_seraphim_benevolence") else 0.65)
	if s.is_multi_pilot():
		for i in range(1, s.pilots.size()):
			var p: RefCounted = s.pilots[i]
			if p == null or not bool(p.is_alive()): continue
			var ppos := Vector2(p.pos)
			if Geometry2D.get_closest_point_to_segment(ppos, origin, end).distance_to(ppos) <= BEAM_BASE_WIDTH * 0.65 + 22.0:
				_heal_ally(p, ally_heal)

	# Curved redirect heal bolt to nearest co-op ally when beam strikes an enemy
	if any_enemy_hit and s.is_multi_pilot():
		var targets := _nearest_allies(last_hit_pos, 2 if _perk("perk_seraphim_20a") else 1)
		var bolt_amt := base_dmg * (0.75 if _perk("perk_seraphim_20a") else 0.55)
		for idx: int in targets:
			var p: RefCounted = s.pilots[idx]
			var ppos := Vector2(p.pos)
			var mid := last_hit_pos.lerp(ppos, 0.5)
			var perp := (ppos - last_hit_pos).normalized().orthogonal()
			var ctrl := mid + perp * (85.0 if idx % 2 == 0 else -85.0)
			heal_bolts.append({"p0": last_hit_pos, "p1": ctrl, "p2": ppos, "t": 0.0, "dur": 0.32, "pilot_idx": idx, "amount": bolt_amt})

	s.event.emit("laser")

func _nearest_allies(from: Vector2, limit: int) -> Array[int]:
	var cand: Array[Dictionary] = []
	for i in range(1, s.pilots.size()):
		var p: RefCounted = s.pilots[i]
		if p == null or not bool(p.is_alive()): continue
		cand.append({"idx": i, "d2": from.distance_squared_to(Vector2(p.pos))})
	cand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.d2) < float(b.d2))
	var out: Array[int] = []
	for k in mini(limit, cand.size()): out.append(int(cand[k].idx))
	return out

func _heal_ally(p: RefCounted, amount: float) -> void:
	if p == null or not bool(p.is_alive()) or amount <= 0.0: return
	var missing := maxf(0.0, float(p.max_hp) - float(p.hp))
	var hp_add := minf(missing, amount)
	if hp_add > 0.0: p.heal(hp_add)
	var rem := maxf(0.0, amount - hp_add)
	if rem > 0.0:
		var cap := 0.65 if _su("su_seraphim_benevolence") else 0.50
		p.add_overhealth(rem, cap)
	s.feedback.emit("heal", Vector2(p.pos))

func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	var dur := ULT_DURATION + float(s.meta_trait("ult_dur"))
	_ult_total_dur = dur
	ult_time = dur
	_ult_tick = 0.0
	_ult_debt.clear()
	# Self immediately restores to full HP on cast
	s.heal(float(s.max_hp))
	s.feedback.emit("heal", s.player)

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	_ult_tick -= dt
	if _ult_tick <= 0.0:
		_ult_tick = ULT_TICK
		_sanctuary_pulse()
	if ult_time <= 0.0:
		_detonate_sanctuary()

func _sanctuary_pulse() -> void:
	var center := Vector2(s.player)
	var r := _ult_radius()
	# Self: +10% max_hp overhealth (cap 100% max_hp)
	s.add_overhealth(float(s.max_hp) * 0.10, 1.0)
	# Co-op allies in ring: +25% HP heal + +10% overhealth
	if s.is_multi_pilot():
		for i in range(1, s.pilots.size()):
			var p: RefCounted = s.pilots[i]
			if p == null or not bool(p.is_alive()): continue
			if center.distance_to(Vector2(p.pos)) <= r:
				p.heal(float(p.max_hp) * 0.25)
				p.add_overhealth(float(p.max_hp) * 0.10, 0.50)
	# Enemies in ring: receive heal + overhealth tracked for end detonation
	for enemy: Dictionary in s.enemies:
		if float(enemy.hp) <= 0.0: continue
		if center.distance_to(Vector2(enemy.pos)) > r + float(enemy.radius): continue
		var eid := int(enemy.id)
		var is_boss := int(enemy.kind) in [13, 14]
		var heal_amt := float(enemy.max_hp) * (0.015 if is_boss else 0.10)
		var oh_amt := float(enemy.max_hp) * (0.010 if is_boss else 0.08)
		var missing := maxf(0.0, float(enemy.max_hp) - float(enemy.hp))
		var actual_heal := minf(missing, heal_amt)
		if actual_heal > 0.0:
			enemy.hp = float(enemy.hp) + actual_heal
		var granted_oh := oh_amt + maxf(0.0, heal_amt - actual_heal)
		var entry: Dictionary = _ult_debt.get(eid, {"healed": 0.0, "overhealth": 0.0})
		entry.healed = float(entry.healed) + actual_heal
		entry.overhealth = float(entry.overhealth) + granted_oh
		_ult_debt[eid] = entry
		if _perk("perk_seraphim_20b") and not is_boss:
			enemy.chill_until = maxf(float(enemy.get("chill_until", -1.0)), float(s.elapsed) + 0.65)

func _detonate_sanctuary() -> void:
	var power := (1.0 + float(s.meta_trait("ult_power"))) * (1.35 if _su("su_seraphim_judgement") else 1.0)
	var by_id := {}
	for enemy: Dictionary in s.enemies:
		if float(enemy.hp) > 0.0: by_id[int(enemy.id)] = enemy
	for eid: int in _ult_debt.keys():
		if not by_id.has(eid): continue
		var enemy: Dictionary = by_id[eid]
		if float(enemy.hp) <= 0.0: continue
		var d: Dictionary = _ult_debt[eid]
		var raw := (float(d.healed) * 1.5 + float(d.overhealth) * 1.0) * power
		var is_real_boss := int(enemy.kind) in [13, 14] # Mini-boss Dimensional Rusher (26) takes FULL 100%!
		var dealt := minf(raw, float(enemy.max_hp) * BOSS_DETONATE_CAP) if is_real_boss else raw
		if dealt > 0.5:
			s.Effects.hit(s, "ult", enemy, dealt, true, true, "blast")
			_detonations.append({"pos": Vector2(enemy.pos), "radius": float(enemy.radius) + 46.0, "life": 0.45, "max_life": 0.45})
	_ult_debt.clear()
	s.shake.emit(6.5, 0.25)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return _ult_total_dur

func cancel_ultimate() -> bool:
	if ult_time <= 0.0: return false
	ult_time = 0.0
	_detonate_sanctuary()
	return true

func step(dt: float) -> void:
	for i in range(beams.size() - 1, -1, -1):
		beams[i].life = float(beams[i].life) - dt
		if float(beams[i].life) <= 0.0: beams.remove_at(i)
	for i in range(_detonations.size() - 1, -1, -1):
		_detonations[i].life = float(_detonations[i].life) - dt
		if float(_detonations[i].life) <= 0.0: _detonations.remove_at(i)
	for i in range(heal_bolts.size() - 1, -1, -1):
		var b: Dictionary = heal_bolts[i]
		b.t = float(b.t) + dt / maxf(0.05, float(b.dur))
		var idx := int(b.pilot_idx)
		if idx < s.pilots.size() and s.pilots[idx] != null and bool(s.pilots[idx].is_alive()):
			b.p2 = Vector2(s.pilots[idx].pos)
		if float(b.t) >= 1.0:
			if idx < s.pilots.size() and s.pilots[idx] != null:
				_heal_ally(s.pilots[idx], float(b.amount))
			heal_bolts.remove_at(i)

func save_from_death() -> bool:
	if not _perk("perk_seraphim_30b") or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s.add_overhealth(float(s.max_hp) * 0.50, 1.0)
	s._revived()
	if s.is_multi_pilot():
		for i in range(1, s.pilots.size()):
			var p: RefCounted = s.pilots[i]
			if p != null and bool(p.is_alive()): _heal_ally(p, float(p.max_hp) * 0.50)
	return true

func draw_ground(canvas: Node2D) -> void:
	if ult_time > 0.0:
		var c := Vector2(s.player)
		var r := _ult_radius()
		canvas.draw_circle(c, r, Color(1.0, 0.94, 0.62, 0.09))
		canvas.draw_arc(c, r, 0.0, TAU, 64, Color(1.0, 0.92, 0.55, 0.78), 3.0, true)
		canvas.draw_arc(c, r * 0.72, 0.0, TAU, 48, Color(1.0, 0.98, 0.85, 0.25), 1.5, true)
	for d: Dictionary in _detonations:
		var u := 1.0 - float(d.life) / maxf(0.01, float(d.max_life))
		canvas.draw_circle(Vector2(d.pos), float(d.radius) * (0.4 + 0.6 * u), Color(1.0, 0.95, 0.60, (1.0 - u) * 0.42))
		canvas.draw_arc(Vector2(d.pos), float(d.radius) * (0.4 + 0.6 * u), 0.0, TAU, 32, Color(1.0, 1.0, 0.88, (1.0 - u) * 0.9), 3.0, true)

func draw(canvas: Node2D, glows: Array) -> void:
	for b: Dictionary in beams:
		var u := clampf(float(b.life) / maxf(0.01, float(b.max_life)), 0.0, 1.0)
		var w := float(b.width) * (0.45 + 0.55 * u)
		canvas.draw_line(Vector2(b.from), Vector2(b.to), Color(1.0, 0.90, 0.45, 0.35 * u), w * 1.6, true)
		canvas.draw_line(Vector2(b.from), Vector2(b.to), Color(1.0, 0.98, 0.82, 0.92 * u), w * 0.65, true)
	for hb: Dictionary in heal_bolts:
		var t := clampf(float(hb.t), 0.0, 1.0)
		var q0 := Vector2(hb.p0).lerp(Vector2(hb.p1), t)
		var q1 := Vector2(hb.p1).lerp(Vector2(hb.p2), t)
		var pos := q0.lerp(q1, t)
		canvas.draw_circle(pos, 7.0, Color(0.55, 1.0, 0.72, 0.85))
		canvas.draw_circle(pos, 3.5, Color.WHITE)
		glows.append([pos, 22.0, Color(0.55, 1.0, 0.72, 0.35)])
