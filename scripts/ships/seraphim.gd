extends "res://scripts/ships/ship_module.gd"
## 세라핌 (3,000 코인, 체력 속성, 협동/멀티 지원형):
## - Overhealth Cap: Self up to +100% Max HP, Co-op allies up to +50% (SU2: +80%) Max HP.
## - Primary Weapon (성광 빔): Pierces naturally with NO hard pierce cap, losing 20% (SU1: 10%) width & damage per hit until 0%.
##   * Damage scales with HP regen/sec. Hitting an ally heals/overheals them.
##   * SU1: Regen scale 20%->30%, attenuation 20%->10%, solo self-return heal bolt + 140px holy wave.
##   * SU2: Solo & team combat upgrade (+25% base dmg, +25% dmg while holding Overhealth, ally +35% heal & 3s atk+20%/spd+15% buff).
##   * SU3: Piercing >=2 enemies charges NEXT shot to fire 2 auxiliary side beams (+/-25 deg, 65% dmg) + 0.6s lingering light strip.
## - Ultimate (성역의 고동, 12.0s, Space cancelable):
##   * SU4: Radius 340->450, pulse 0.5->0.35s, 40% enemy shot slow, enemy shots hitting Seraphim HEAL Seraphim + ALL allies for the shot damage (2026-12-15 user)!
##   * SU5: Detonation 2.2x healed + 1.6x overhealth (boss cap 9%), +4% ult refund per detonation kill (NO CAP) + 160px chain explosion!

const KIT := {"seraphim": true}

const BASE_COOLDOWN := 0.82
const BEAM_REACH := 920.0
const BEAM_BASE_WIDTH := 22.0
const ATTEN_STEP := 0.20

const ULT_DURATION := 12.0
const ULT_TICK := 0.50
const ULT_RADIUS := 340.0
const BOSS_DETONATE_CAP := 0.06
const AFTERGLOW_SLOW := 0.25 # SU3 칠색 프리즘: meteors in the beam's afterglow move 25% slower
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.50

var fire_cd := 0.0
var ult_time := 0.0
var _ult_total_dur := ULT_DURATION
var _ult_tick := 0.0
var _ult_debt: Dictionary = {} # enemy_id -> {healed, overhealth}
var _revive_ready_at := -999.0
var _prism_ready := false # SU3: charged when a beam pierces >= 2 enemies; next shot adds +/-25 deg aux beams!
var _ally_buff_until: Dictionary = {} # pilot_idx -> until elapsed
var _ally_buff_applied: Dictionary = {} # pilot_idx -> bool

var beams: Array[Dictionary] = [] # [{from, to, width, life, max_life}]
var afterglows: Array[Dictionary] = [] # SU3: [{from, to, width, life, max_life, tick}]
var heal_bolts: Array[Dictionary] = [] # [{p0, p1, p2, t, dur, pilot_idx, amount, solo_wave}]
var _detonations: Array[Dictionary] = [] # [{pos, radius, life, max_life}]

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return float(s.stat(id)) > 0.0

func own_gun() -> bool:
	return true

func _beam_damage() -> float:
	var regen := maxf(0.0, float(s.hp_regen_rate()))
	var regen_scale := 0.30 if _su("su_seraphim_grace") else 0.20
	regen_scale += float(s.meta_trait("mech_regen_dmg"))
	var dmg := float(s.attack_damage()) * (1.45 + regen * regen_scale)
	if _su("su_seraphim_benevolence"):
		dmg *= 1.25
		if float(s.overhealth) > 0.5:
			dmg *= 1.25
	return dmg

func _ult_radius() -> float:
	var r := ULT_RADIUS
	if _su("su_seraphim_halo"): r = 450.0
	if _perk("perk_seraphim_20b"): r += 100.0
	return r

func shot_zone() -> Vector2:
	if ult_time > 0.0 and _su("su_seraphim_halo"):
		return Vector2(_ult_radius(), 0.60)
	return Vector2.ZERO

## SU4 (대성당의 후광): Enemy projectiles touching Seraphim during Sanctuary heal Seraphim AND all living co-op allies for the shot's damage!
## The heal is the damage the shot would have done (meteor shots x HOSTILE_SCALE like Effects.hostile_step; boss shots as set).
## A boundless (instant-kill) shot is not caught and stays lethal.
func catch_shot(shot: Dictionary, previous: Vector2) -> bool:
	if ult_time <= 0.0 or not _su("su_seraphim_halo"): return false
	if bool(s.dying) or bool(s.pilot0_downed) or bool(shot.get("boundless", false)): return false
	var p := Vector2(s.player)
	var reach := float(s.hit_radius()) + float(shot.get("radius", 5.0)) + 6.0
	var at := Vector2(shot.pos)
	if Geometry2D.get_closest_point_to_segment(p, previous, at).distance_squared_to(p) > reach * reach:
		return false
	var shot_scale := 1.0 if int(shot.get("source", -1)) in [13, 14] else float(s.Effects.HOSTILE_SCALE)
	var heal_amt := maxf(1.0, float(shot.get("damage", 10.0)) * shot_scale)
	_heal_self(heal_amt)
	if s.is_multi_pilot():
		for i in range(1, s.pilots.size()):
			var ally: RefCounted = s.pilots[i]
			if ally != null and bool(ally.is_alive()):
				_heal_ally(ally, heal_amt)
	return true

func _heal_self(amount: float) -> void:
	if amount <= 0.0: return
	var healed := float(s.heal(amount))
	var rem := maxf(0.0, amount - healed)
	if rem > 0.0:
		s.add_overhealth(rem, 1.0)
	s.feedback.emit("heal", s.player)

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
	var fire_aux := _prism_ready and _su("su_seraphim_prism")
	_prism_ready = false
	var main_hits := _cast_beam(origin, dir, 1.0, true)
	if fire_aux:
		var spread := deg_to_rad(25.0)
		_cast_beam(origin, dir.rotated(spread), 0.65, false)
		_cast_beam(origin, dir.rotated(-spread), 0.65, false)
	if _su("su_seraphim_prism") and main_hits >= 2:
		_prism_ready = true
	if not target.is_empty(): s.Hack.on_attack(s, target)
	s.event.emit("laser")

func _cast_beam(origin: Vector2, dir: Vector2, dmg_mult: float, allow_redirect: bool) -> int:
	var end := origin + dir * BEAM_REACH
	var base_dmg := _beam_damage() * dmg_mult
	var atten := 0.10 if _su("su_seraphim_grace") else ATTEN_STEP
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
	var crit_mult := 2.0 + 0.01 * (float(s.stat("crit_dmg")) + bonus_crit_dmg())
	for entry: Dictionary in hit_list:
		var factor := 1.0 - atten * float(hit_count)
		if factor <= 0.001: break # Natural attenuation stop (no hard pierce cap!)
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
		var crit: bool = force_crit() or float(s.rng.randf()) < crit_chance
		var dmg := base_dmg * factor * (crit_mult if crit else 1.0)
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, dmg)
		else:
			s.Effects.hit(s, "main", enemy, dmg, true, true, "crit" if crit else "")
	var rem_factor := 1.0 - atten * float(hit_count)
	var final_end := end if rem_factor > 0.001 else last_hit_pos
	if rem_factor > 0.001:
		beams.append({"from": seg_start, "to": end, "width": BEAM_BASE_WIDTH * rem_factor, "life": 0.20, "max_life": 0.20})
	if _su("su_seraphim_prism"):
		afterglows.append({"from": origin, "to": final_end, "width": 16.0, "life": 0.60, "max_life": 0.60, "tick": 0.0, "heal": base_dmg * 0.18})
	if rem_factor <= 0.001 and hit_count > 0 and _perk("perk_seraphim_30a"):
		_detonations.append({"pos": last_hit_pos, "radius": 135.0, "life": 0.38, "max_life": 0.38})
		for e: Dictionary in s.enemies.duplicate():
			if float(e.hp) <= 0.0: continue
			if last_hit_pos.distance_to(Vector2(e.pos)) <= 135.0 + float(e.radius):
				s.Effects.hit(s, "perk_seraphim_30a", e, base_dmg * 1.4, true, true, "blast")

	# Direct ally heal along the beam (co-op wingmen)
	var ally_heal := base_dmg * (0.88 if _su("su_seraphim_benevolence") else 0.65)
	if s.is_multi_pilot():
		for i in range(1, s.pilots.size()):
			var p: RefCounted = s.pilots[i]
			if p == null or not bool(p.is_alive()): continue
			var ppos := Vector2(p.pos)
			if Geometry2D.get_closest_point_to_segment(ppos, origin, final_end).distance_to(ppos) <= BEAM_BASE_WIDTH * 0.65 + 22.0:
				_heal_ally(p, ally_heal)

	# Curved redirect heal bolt to nearest co-op ally (or self-return with SU1 in solo!)
	if allow_redirect and any_enemy_hit:
		var targets: Array[int] = _nearest_allies(last_hit_pos, 2 if _perk("perk_seraphim_20a") else 1) if s.is_multi_pilot() else ([] as Array[int])
		if not targets.is_empty():
			var bolt_amt := base_dmg * (0.75 if _perk("perk_seraphim_20a") else 0.55)
			for idx: int in targets:
				var p: RefCounted = s.pilots[idx]
				var ppos := Vector2(p.pos)
				var mid := last_hit_pos.lerp(ppos, 0.5)
				var perp := (ppos - last_hit_pos).normalized().orthogonal()
				var ctrl := mid + perp * (85.0 if idx % 2 == 0 else -85.0)
				heal_bolts.append({"p0": last_hit_pos, "p1": ctrl, "p2": ppos, "t": 0.0, "dur": 0.32, "pilot_idx": idx, "amount": bolt_amt, "solo_wave": 0.0})
		elif _su("su_seraphim_grace"):
			var ppos := Vector2(s.player)
			var mid := last_hit_pos.lerp(ppos, 0.5)
			var perp := (ppos - last_hit_pos).normalized().orthogonal()
			heal_bolts.append({"p0": last_hit_pos, "p1": mid + perp * 75.0, "p2": ppos, "t": 0.0, "dur": 0.30, "pilot_idx": 0, "amount": base_dmg * 0.50, "solo_wave": base_dmg * 0.60})
	return hit_count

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
		var cap := 0.80 if _su("su_seraphim_benevolence") else 0.50
		var gained := float(p.add_overhealth(rem, cap))
		if gained > 0.0 and _su("su_seraphim_benevolence"):
			_grant_ally_blessing(int(p.index))
	s.feedback.emit("heal", Vector2(p.pos))

func _grant_ally_blessing(idx: int) -> void:
	if idx <= 0 or idx >= s.pilots.size(): return
	var p: RefCounted = s.pilots[idx]
	if p == null: return
	_ally_buff_until[idx] = float(s.elapsed) + 3.0
	if not bool(_ally_buff_applied.get(idx, false)):
		_ally_buff_applied[idx] = true
		p.ship_damage = float(p.ship_damage) + 0.20
		p.ship_speed = float(p.ship_speed) + 0.15

func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	var dur := ULT_DURATION + float(s.meta_trait("ult_dur"))
	_ult_total_dur = dur
	ult_time = dur
	_ult_tick = 0.0
	_ult_debt.clear()
	s.heal(float(s.max_hp))
	s.feedback.emit("heal", s.player)

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	_ult_tick -= dt
	if _ult_tick <= 0.0:
		_ult_tick = 0.35 if _su("su_seraphim_halo") else ULT_TICK
		_sanctuary_pulse()
	if ult_time <= 0.0:
		_detonate_sanctuary()

func _sanctuary_pulse() -> void:
	var center := Vector2(s.player)
	var r := _ult_radius()
	s.add_overhealth(float(s.max_hp) * 0.10, 1.0)
	if s.is_multi_pilot():
		var ally_cap := 0.80 if _su("su_seraphim_benevolence") else 0.50
		for i in range(1, s.pilots.size()):
			var p: RefCounted = s.pilots[i]
			if p == null or not bool(p.is_alive()): continue
			if center.distance_to(Vector2(p.pos)) <= r:
				p.heal(float(p.max_hp) * 0.25)
				if float(p.add_overhealth(float(p.max_hp) * 0.10, ally_cap)) > 0.0 and _su("su_seraphim_benevolence"):
					_grant_ally_blessing(i)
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
	var power := 1.0 + float(s.meta_trait("ult_power"))
	var judge := _su("su_seraphim_judgement")
	var heal_k := 2.2 if judge else 1.5
	var oh_k := 1.6 if judge else 1.0
	var boss_cap := 0.09 if judge else BOSS_DETONATE_CAP
	var by_id := {}
	for enemy: Dictionary in s.enemies:
		if float(enemy.hp) > 0.0: by_id[int(enemy.id)] = enemy
	for eid: int in _ult_debt.keys():
		if not by_id.has(eid): continue
		var enemy: Dictionary = by_id[eid]
		if float(enemy.hp) <= 0.0: continue
		var d: Dictionary = _ult_debt[eid]
		var raw := (float(d.healed) * heal_k + float(d.overhealth) * oh_k) * power
		var is_real_boss := int(enemy.kind) in [13, 14] # Mini-boss Dimensional Rusher (26) takes FULL 100%!
		var dealt := minf(raw, float(enemy.max_hp) * boss_cap) if is_real_boss else raw
		if dealt > 0.5:
			var epos := Vector2(enemy.pos)
			s.Effects.hit(s, "ult", enemy, dealt, true, true, "blast")
			_detonations.append({"pos": epos, "radius": float(enemy.radius) + 46.0, "life": 0.45, "max_life": 0.45})
			if judge and float(enemy.hp) <= 0.0:
				# SU5: +4% ult refund per detonation kill (NO CAP!) + 160px chain explosion!
				s.ult_charge = minf(100.0, float(s.ult_charge) + 4.0)
				_detonations.append({"pos": epos, "radius": 160.0, "life": 0.40, "max_life": 0.40})
				var chain_dmg := float(s.attack_damage()) * 1.80
				for other: Dictionary in s.enemies.duplicate():
					if other == enemy or float(other.hp) <= 0.0: continue
					if epos.distance_to(Vector2(other.pos)) <= 160.0 + float(other.radius):
						s.Effects.hit(s, "ult", other, chain_dmg, true, true, "blast")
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
	# Expire SU2 ally blessings cleanly
	for idx: int in _ally_buff_applied.keys().duplicate():
		if bool(_ally_buff_applied[idx]) and float(_ally_buff_until.get(idx, -1.0)) <= float(s.elapsed):
			_ally_buff_applied[idx] = false
			if idx > 0 and idx < s.pilots.size() and s.pilots[idx] != null:
				s.pilots[idx].ship_damage = float(s.pilots[idx].ship_damage) - 0.20
				s.pilots[idx].ship_speed = float(s.pilots[idx].ship_speed) - 0.15
	# SU3 lingering light afterglows
	for i in range(afterglows.size() - 1, -1, -1):
		var ag: Dictionary = afterglows[i]
		ag.life = float(ag.life) - dt
		ag.tick = float(ag.tick) - dt
		if float(ag.tick) <= 0.0:
			ag.tick = 0.20
			var a := Vector2(ag.from)
			var b := Vector2(ag.to)
			for e: Dictionary in s.enemies:
				if float(e.hp) <= 0.0 or int(e.kind) in [13, 14]: continue
				if Geometry2D.get_closest_point_to_segment(Vector2(e.pos), a, b).distance_to(Vector2(e.pos)) <= float(ag.width) + float(e.radius):
					s.Effects.apply_slow(s, e, AFTERGLOW_SLOW, 0.5)
			if s.is_multi_pilot():
				for pi in range(1, s.pilots.size()):
					var p: RefCounted = s.pilots[pi]
					if p != null and bool(p.is_alive()) and Geometry2D.get_closest_point_to_segment(Vector2(p.pos), a, b).distance_to(Vector2(p.pos)) <= float(ag.width) + 20.0:
						_heal_ally(p, float(ag.heal))
		if float(ag.life) <= 0.0: afterglows.remove_at(i)
	# Curved heal bolts
	for i in range(heal_bolts.size() - 1, -1, -1):
		var b: Dictionary = heal_bolts[i]
		b.t = float(b.t) + dt / maxf(0.05, float(b.dur))
		var idx := int(b.pilot_idx)
		if idx == 0:
			b.p2 = Vector2(s.player)
		elif idx < s.pilots.size() and s.pilots[idx] != null and bool(s.pilots[idx].is_alive()):
			b.p2 = Vector2(s.pilots[idx].pos)
		if float(b.t) >= 1.0:
			if idx == 0:
				_heal_self(float(b.amount))
				var sw := float(b.get("solo_wave", 0.0))
				if sw > 0.0:
					var sp := Vector2(s.player)
					_detonations.append({"pos": sp, "radius": 140.0, "life": 0.30, "max_life": 0.30})
					for e: Dictionary in s.enemies.duplicate():
						if float(e.hp) <= 0.0: continue
						if sp.distance_to(Vector2(e.pos)) <= 140.0 + float(e.radius):
							s.Effects.hit(s, "main", e, sw, true, true, "blast")
			elif idx < s.pilots.size() and s.pilots[idx] != null:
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
	for ag: Dictionary in afterglows:
		var u := clampf(float(ag.life) / maxf(0.01, float(ag.max_life)), 0.0, 1.0)
		canvas.draw_line(Vector2(ag.from), Vector2(ag.to), Color(1.0, 0.95, 0.65, 0.28 * u), float(ag.width) * u, true)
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
