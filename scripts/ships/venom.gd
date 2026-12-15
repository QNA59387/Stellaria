extends "res://scripts/ships/ship_module.gd"
## 베놈 (3,000 코인, 독 속성):
## - Primary Weapon (2단계 독침 굴절탄, Najia-inspired):
##   * Stage 1 flies straight up to HOOK_RANGE (340px / SU2: 420px), bursts, then hooks sharply toward the nearest enemy (SU2: splits to 3 distinct enemies at 75% each!).
##   * Stage 2 strikes hooked enemy with a 2nd explosion (SU4: stuns non-bosses 0.8s / bosses 2s slow).
## - Passive (전염 표식): 5.0s (SU3: 8.0s) Mark spreads Poison within 185px (SU3: 260px + 1st-gen mark chain + +15% vuln + 20% slow).
## - SU1 (촉매 독침): Hitting Poisoned/Marked enemy grants 3s of 2x Poison tick speed + +25% Poison dmg; Stage 2 kill on Poisoned enemy halves fire_cd!
## - SU4 (신경 마비 독액): Poison duration 5.5s, Stage 2 stun, and non-boss Poisoned enemies <= 12% HP auto-execute with 130px Poison burst!
## - Ultimate (무한 독안개): Up to 3 (SU5: 5) permanent infinite fogs + 15s (SU5: 25s) temporary fogs; non-boss enemies inside lose aggro & flee outward;
##   SU5 overlapping >=2 fogs double Poison tick speed + extra 45% slow + kills inside fog refund +1.5% ult!

const KIT := {"venom": true, "poison_core": true}

const BASE_COOLDOWN := 0.92
const STAGE1_SPEED := 540.0
const STAGE2_SPEED := 700.0
const HOOK_RANGE := 340.0
const BLAST1_RADIUS := 68.0
const BLAST2_RADIUS := 80.0
const MARK_DURATION := 5.0
const MARK_SPREAD_RADIUS := 185.0
const MARK_SPREAD_TICK := 0.45

const FOG_RADIUS := 185.0
const MAX_INFINITE_FOGS := 3
const TEMP_FOG_DURATION := 15.0
const CONTAGION_SLOW := 0.20 # SU3 대역병 진원지: a marked meteor moves 20% slower
const TOXIC_BOSS_SLOW := 0.35 # SU4 신경 마비 독액: a boss hit by stage 2 moves 35% slower for 2 s (others are stunned)
const MIASMA_OVERLAP_SLOW := 0.45 # SU5 영구 역병 영역: 45% slower where two fogs overlap
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.50

var fire_cd := 0.0
var _spread_cd := 0.0
var _revive_ready_at := -999.0

var darts: Array[Dictionary] = [] # [{pos, vel, stage, travelled, max_range, dmg, crit, target_id, chains_left, hit}]
var fogs: Array[Dictionary] = [] # [{pos, radius, infinite, life, max_life}]
var blasts: Array[Dictionary] = [] # [{pos, radius, life, max_life}]

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return float(s.stat(id)) > 0.0

func own_gun() -> bool:
	return true

func speed_factor() -> float:
	if _perk("perk_venom_20b") and _fog_overlap_count(Vector2(s.player)) > 0:
		return 1.25
	return 1.0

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
	var crit_chance := minf(1.0, 0.05 + float(s.stat("crit")) + bonus_crit())
	var crit: bool = float(s.rng.randf()) < crit_chance
	var crit_mult := (2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0
	var dmg := float(s.attack_damage()) * (3.10 if _su("su_venom_fang") else 2.75) * crit_mult
	var rng_dist := (420.0 if _su("su_venom_fang") else HOOK_RANGE) * clampf(float(s.velocity_scale()), 0.75, 1.55)
	var chains := 2 if _perk("perk_venom_20a") else 1
	darts.append({
		"pos": origin + dir * 18.0,
		"vel": dir * STAGE1_SPEED * float(s.velocity_scale()),
		"stage": 1,
		"travelled": 0.0,
		"max_range": rng_dist,
		"dmg": dmg,
		"crit": crit,
		"target_id": 0,
		"chains_left": chains,
		"hit": {},
	})
	if not target.is_empty(): s.Hack.on_attack(s, target)
	s.event.emit("shoot")

func _nearest_enemies(from: Vector2, exclude: Dictionary, limit: int, max_dist: float = 560.0) -> Array[Dictionary]:
	var cand: Array[Dictionary] = []
	var max_d2 := max_dist * max_dist
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0 or exclude.has(int(e.id)) or bool(e.get("untargetable", false)) or s.Hack.is_hacked(e): continue
		var d2 := from.distance_squared_to(Vector2(e.pos))
		if d2 <= max_d2:
			cand.append({"e": e, "d2": d2})
	cand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.d2) < float(b.d2))
	var out: Array[Dictionary] = []
	for k in mini(limit, cand.size()): out.append(cand[k].e)
	return out

func _apply_mark(enemy: Dictionary, gen: int) -> void:
	var mark_dur := (8.0 if _su("su_venom_contagion") else MARK_DURATION) + float(s.meta_trait("mech_mark_dur"))
	enemy.venom_mark_until = maxf(float(enemy.get("venom_mark_until", -1.0)), float(s.elapsed) + mark_dur)
	var cur_gen := int(enemy.get("venom_mark_gen", 99))
	enemy.venom_mark_gen = mini(cur_gen, gen)
	if _su("su_venom_contagion"):
		enemy.vuln = maxf(float(enemy.get("vuln", 0.0)), 0.15)
		enemy.vuln_until = maxf(float(enemy.get("vuln_until", -1.0)), float(s.elapsed) + mark_dur)
		if int(enemy.kind) not in [13, 14]:
			s.Effects.apply_slow(s, enemy, CONTAGION_SLOW, 2.0)

func _explode(at: Vector2, radius: float, dmg: float, crit: bool, is_stage2: bool = false) -> void:
	blasts.append({"pos": at, "radius": radius, "life": 0.28, "max_life": 0.28})
	var poison_dur := 5.5 if _su("su_venom_toxic_burst") else 3.5
	var in_fog := _fog_overlap_count(at) > 0
	var mult := 1.30 if (_perk("perk_venom_20b") and in_fog) else 1.0
	for e: Dictionary in s.enemies.duplicate():
		if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)) or s.Hack.is_hacked(e): continue
		if at.distance_to(Vector2(e.pos)) > radius + float(e.radius): continue
		var was_poisoned := float(e.get("poison_time", 0.0)) > 0.0
		var was_primed := was_poisoned or float(e.get("venom_mark_until", -1.0)) > float(s.elapsed)
		s.Effects.hit(s, "main", e, dmg * mult, true, true, "crit" if crit else "")
		s.Effects.apply_poison(s, e, poison_dur)
		_apply_mark(e, 0)
		if was_primed and _su("su_venom_catalyst"):
			e.poison_haste_until = maxf(float(e.get("poison_haste_until", -1.0)), float(s.elapsed) + 3.0)
			e.poison_boost_until = maxf(float(e.get("poison_boost_until", -1.0)), float(s.elapsed) + 3.0)
			e.poison_dmg_mult = maxf(float(e.get("poison_dmg_mult", 1.0)), 1.25)
		if is_stage2:
			if was_poisoned and float(e.hp) <= 0.0 and _su("su_venom_catalyst"):
				fire_cd *= 0.50
			if _su("su_venom_toxic_burst") and float(e.hp) > 0.0:
				if int(e.kind) in [13, 14]:
					s.Effects.apply_slow(s, e, TOXIC_BOSS_SLOW, 2.0)
				else:
					e.stun_time = maxf(float(e.get("stun_time", 0.0)), 0.8)

func _fog_overlap_count(at: Vector2) -> int:
	var n := 0
	for f: Dictionary in fogs:
		if at.distance_to(Vector2(f.pos)) <= float(f.radius): n += 1
	return n

func _count_infinite_fogs() -> int:
	var n := 0
	for f: Dictionary in fogs:
		if bool(f.infinite): n += 1
	return n

func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	var r := (245.0 if _su("su_venom_miasma") else FOG_RADIUS) * (1.0 + float(s.meta_trait("ult_power")) * 0.25)
	var place := Vector2(s.player) + Vector2(s.aim).normalized() * 140.0
	var area: Rect2 = s.play_rect()
	place = Vector2(clampf(place.x, area.position.x + 50.0, area.end.x - 50.0), clampf(place.y, area.position.y + 50.0, area.end.y - 50.0))
	var max_inf := 5 if _su("su_venom_miasma") else MAX_INFINITE_FOGS
	var is_inf := _count_infinite_fogs() < max_inf
	var dur := (25.0 if _su("su_venom_miasma") else TEMP_FOG_DURATION) + float(s.meta_trait("ult_dur"))
	fogs.append({
		"pos": place,
		"radius": r,
		"infinite": is_inf,
		"life": 999999.0 if is_inf else dur,
		"max_life": 1.0 if is_inf else dur,
	})
	s.effect.emit("ultimate", place, Vector2.ZERO, r)

func on_kill(enemy: Dictionary) -> void:
	if _su("su_venom_miasma") and _fog_overlap_count(Vector2(enemy.pos)) > 0:
		s.ult_charge = minf(100.0, float(s.ult_charge) + 1.5)
	if not _perk("perk_venom_30a"): return
	if float(enemy.get("venom_mark_until", -1.0)) <= float(s.elapsed): return
	_explode(Vector2(enemy.pos), 200.0, float(s.attack_damage()) * 1.4, false, false)

func step(dt: float) -> void:
	for i in range(blasts.size() - 1, -1, -1):
		blasts[i].life = float(blasts[i].life) - dt
		if float(blasts[i].life) <= 0.0: blasts.remove_at(i)

	# Update 2-stage hook darts
	var spawned_darts: Array[Dictionary] = []
	for i in range(darts.size() - 1, -1, -1):
		var d: Dictionary = darts[i]
		var step_v := Vector2(d.vel) * dt
		d.pos = Vector2(d.pos) + step_v
		d.travelled = float(d.travelled) + step_v.length()
		var hit_enemy: Dictionary = {}
		for e: Dictionary in s.enemies:
			if float(e.hp) <= 0.0 or (d.hit as Dictionary).has(int(e.id)) or bool(e.get("untargetable", false)) or s.Hack.is_hacked(e): continue
			if Vector2(d.pos).distance_to(Vector2(e.pos)) <= float(e.radius) + 10.0:
				hit_enemy = e
				break
		if int(d.stage) == 1:
			if not hit_enemy.is_empty() or float(d.travelled) >= float(d.max_range):
				var spot := Vector2(hit_enemy.pos) if not hit_enemy.is_empty() else Vector2(d.pos)
				if not hit_enemy.is_empty(): d.hit[int(hit_enemy.id)] = true
				_explode(spot, BLAST1_RADIUS, float(d.dmg) * 0.75, bool(d.crit), false)
				var split_cnt := 3 if _su("su_venom_fang") else 1
				var targets := _nearest_enemies(spot, d.hit, split_cnt, 560.0)
				if targets.is_empty():
					darts.remove_at(i)
					continue
				var split_dmg := float(d.dmg) * (0.75 if split_cnt > 1 else 1.0)
				for k in targets.size():
					var t_e: Dictionary = targets[k]
					var hd := spot.direction_to(Vector2(t_e.pos))
					if k == 0:
						d.stage = 2
						d.pos = spot
						d.target_id = int(t_e.id)
						d.travelled = 0.0
						d.max_range = 620.0
						d.dmg = split_dmg
						d.vel = hd * STAGE2_SPEED * float(s.velocity_scale())
					else:
						spawned_darts.append({
							"pos": spot,
							"vel": hd * STAGE2_SPEED * float(s.velocity_scale()),
							"stage": 2,
							"travelled": 0.0,
							"max_range": 620.0,
							"dmg": split_dmg,
							"crit": bool(d.crit),
							"target_id": int(t_e.id),
							"chains_left": int(d.chains_left),
							"hit": (d.hit as Dictionary).duplicate(),
						})
		else:
			var target := _enemy_by_id(int(d.target_id))
			if not target.is_empty():
				var desired := Vector2(d.pos).direction_to(Vector2(target.pos))
				if desired.length_squared() > 0.001:
					d.vel = desired * STAGE2_SPEED * float(s.velocity_scale())
			if not hit_enemy.is_empty() or float(d.travelled) >= float(d.max_range):
				var spot := Vector2(hit_enemy.pos) if not hit_enemy.is_empty() else Vector2(d.pos)
				if not hit_enemy.is_empty(): d.hit[int(hit_enemy.id)] = true
				_explode(spot, BLAST2_RADIUS, float(d.dmg) * 1.25, bool(d.crit), true)
				d.chains_left = int(d.chains_left) - 1
				if int(d.chains_left) > 0:
					var next_list := _nearest_enemies(spot, d.hit, 1, 420.0)
					if not next_list.is_empty():
						var next_t: Dictionary = next_list[0]
						d.pos = spot
						d.target_id = int(next_t.id)
						d.travelled = 0.0
						d.vel = spot.direction_to(Vector2(next_t.pos)) * STAGE2_SPEED * float(s.velocity_scale())
						continue
				darts.remove_at(i)
	for sd: Dictionary in spawned_darts:
		darts.append(sd)

	# SU4 Poison Execute (non-boss <= 12% HP while poisoned)
	if _su("su_venom_toxic_burst"):
		for e: Dictionary in s.enemies.duplicate():
			if float(e.hp) <= 0.0 or int(e.kind) in [13, 14] or float(e.get("poison_time", 0.0)) <= 0.0: continue
			if float(e.hp) <= float(e.max_hp) * 0.12:
				var ep := Vector2(e.pos)
				s.Effects.execute(s, e, "poison")
				_explode(ep, 130.0, float(s.attack_damage()) * 1.2, false, false)

	# Mark contagion spread tick
	_spread_cd -= dt
	if _spread_cd <= 0.0:
		_spread_cd = MARK_SPREAD_TICK
		var contagion := _su("su_venom_contagion")
		var sp_r := 260.0 if contagion else MARK_SPREAD_RADIUS
		var sp_r2 := sp_r * sp_r
		for e: Dictionary in s.enemies:
			if float(e.hp) <= 0.0 or float(e.get("venom_mark_until", -1.0)) <= float(s.elapsed): continue
			var ep := Vector2(e.pos)
			var can_chain_mark := contagion and int(e.get("venom_mark_gen", 0)) == 0
			for other: Dictionary in s.enemies:
				if other == e or float(other.hp) <= 0.0: continue
				if ep.distance_squared_to(Vector2(other.pos)) <= sp_r2:
					s.Effects.apply_poison(s, other, 3.5)
					if can_chain_mark and float(other.get("venom_mark_until", -1.0)) <= float(s.elapsed):
						_apply_mark(other, 1)

	# Poison Fog clouds: apply poison + fog flee AI + SU5 overlap 2x tick & 45% extra slow
	for i in range(fogs.size() - 1, -1, -1):
		var f: Dictionary = fogs[i]
		if not bool(f.infinite):
			f.life = float(f.life) - dt
			if float(f.life) <= 0.0:
				fogs.remove_at(i)
				continue
		var fc := Vector2(f.pos)
		var fr := float(f.radius)
		for e: Dictionary in s.enemies:
			if float(e.hp) <= 0.0 or bool(e.get("untargetable", false)): continue
			if fc.distance_to(Vector2(e.pos)) <= fr + float(e.radius):
				s.Effects.apply_poison(s, e, 2.5)
				if int(e.kind) not in [13, 14]:
					e.fog_flee_until = maxf(float(e.get("fog_flee_until", -1.0)), float(s.elapsed) + 0.35)
					e.fog_center = fc
				if _su("su_venom_miasma") and _fog_overlap_count(Vector2(e.pos)) >= 2:
					e.poison_haste_until = maxf(float(e.get("poison_haste_until", -1.0)), float(s.elapsed) + 0.35)
					if int(e.kind) not in [13, 14]:
						s.Effects.apply_slow(s, e, MIASMA_OVERLAP_SLOW, 0.35)

func _enemy_by_id(id: int) -> Dictionary:
	for e: Dictionary in s.enemies:
		if int(e.id) == id and float(e.hp) > 0.0: return e
	return {}

func save_from_death() -> bool:
	if not _perk("perk_venom_30b") or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	fogs.append({"pos": Vector2(s.player), "radius": FOG_RADIUS, "infinite": false, "life": 10.0, "max_life": 10.0})
	return true

func draw_ground(canvas: Node2D) -> void:
	for f: Dictionary in fogs:
		var c := Vector2(f.pos)
		var r := float(f.radius)
		var alpha := 1.0 if bool(f.infinite) else clampf(float(f.life) / 2.0, 0.25, 1.0)
		var col := Color(0.28, 0.92, 0.36) if bool(f.infinite) else Color(0.55, 0.95, 0.25)
		canvas.draw_circle(c, r, Color(col, 0.14 * alpha))
		canvas.draw_circle(c, r * 0.62, Color(col, 0.12 * alpha))
		canvas.draw_arc(c, r, 0.0, TAU, 48, Color(col, 0.65 * alpha), 2.8 if bool(f.infinite) else 2.0, true)
	for b: Dictionary in blasts:
		var u := 1.0 - float(b.life) / maxf(0.01, float(b.max_life))
		canvas.draw_circle(Vector2(b.pos), float(b.radius) * (0.35 + 0.65 * u), Color(0.45, 1.0, 0.32, (1.0 - u) * 0.38))
		canvas.draw_arc(Vector2(b.pos), float(b.radius) * (0.35 + 0.65 * u), 0.0, TAU, 28, Color(0.75, 1.0, 0.45, (1.0 - u) * 0.9), 2.5, true)

func draw(canvas: Node2D, glows: Array) -> void:
	for d: Dictionary in darts:
		var p := Vector2(d.pos)
		var dir := Vector2(d.vel).normalized()
		var col := Color(0.45, 1.0, 0.35) if int(d.stage) == 1 else Color(0.82, 1.0, 0.28)
		canvas.draw_line(p - dir * 16.0, p + dir * 10.0, col, 4.5, true)
		canvas.draw_circle(p + dir * 6.0, 4.2, Color.WHITE)
		glows.append([p, 20.0, Color(col, 0.40)])
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0 or float(e.get("venom_mark_until", -1.0)) <= float(s.elapsed): continue
		var ep := Vector2(e.pos)
		var r := float(e.radius) + 9.0
		canvas.draw_arc(ep, r, 0.0, TAU, 20, Color(0.65, 1.0, 0.25, 0.80), 2.0, true)
