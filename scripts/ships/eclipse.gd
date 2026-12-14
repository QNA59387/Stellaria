extends "res://scripts/ships/ship_module.gd"
## 이클립스 (Impossible Final-Boss Milestone unlock, 화염 속성 / 빛-어둠 이중 전환):
## - Instant Light <-> Dark toggle via Right-Click (`ship_action`):
##   • Switching locks attacks for 0.5s (`SWITCH_LOCK`), then ramps fire rate (and Dark bullet speed) over 3.0s (`RAMP_TIME`).
##   • Already-fired Dark bullets dynamically scale their velocity with the live Dark speed ramp!
## - Light Mode (빛):
##   • Swift-tier rapid hitscan laser-feel attacks (infinite travel speed), Fire damage + burn.
##   • Leaves a 0.2s glowing damaging afterimage trail (`LIGHT_TRAIL_LIFE = 0.20`) that hurts enemies crossing it!
##   • Applies Light Mark (`"light"`).
##   • Cross-Combo: Light hitting a Dark-Marked enemy flips it to Light Mark and spawns a Dark bullet AT that enemy that curves through 3 targets sequentially (passing dead spots) then fades!
## - Dark Mode (어둠):
##   • Fires curved S-arc penetrating bullets simultaneously at up to 3 enemies on screen (curve to target -> bend again after piercing!).
##   • Cross-Combo: Dark hitting a Light-Marked enemy deals bonus damage (+60%), flips it to Dark Mark, and EMPOWERS the bullet to U-turn back along the curve to strike that enemy (or its death spot) again and curve all the way back to the ship!
## - Ultimate (개기 일식 — base 4.0s):
##   • Fires BOTH Light & Dark attacks simultaneously at full speed with 100% Guaranteed Crits!
##   • Applies Eclipse Mark (`"eclipse"`).
##   • Killing an Eclipse-Marked enemy extends ult duration by +0.50, +0.49, +0.48...s AND drops a persistent high-damage Eclipse Zone until ult ends that applies Eclipse Mark (chaining!).

const SWITCH_LOCK := 0.5
const RAMP_TIME := 3.0
const RAMP_MIN := 0.55

const LIGHT_RATE := 4.4 # Swift-tier rapid fire (single-target laser DPS)
const LIGHT_DMG := 0.62
const LIGHT_TRAIL_LIFE := 0.20
const LIGHT_TRAIL_DMG := 0.10 # rebalanced base trail (su_eclipse_trail raises to 0.50s / 0.20)
const LIGHT_RANGE := 860.0

const DARK_RATE := 1.75 # buffed multi-target & curved salvo cadence
const DARK_DMG := 1.35 # strong curved piercing shots + crowd splash
const DARK_BASE_SPEED := 660.0
const DARK_COMBO_BONUS := 1.85
const DARK_SPLASH_R := 68.0
const DARK_SPLASH_SHARE := 0.45

const ULT_BASE_TIME := 4.0
const ULT_EXT_START := 0.50
const ULT_EXT_DECAY := 0.01
const ULT_ZONE_RADIUS := 88.0
const ULT_ZONE_TICK := 0.22
const ULT_ZONE_DMG := 0.95
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.5

const EXCLUDED := ["rebound", "homing"]
const KIT := {"excluded_effects": EXCLUDED}

var stance := "light" # "light" | "dark"
var switch_lock := 0.0
var ramp_timer := RAMP_TIME
var _dual_timer := 0.0
var _veil_timer := 0.0
var _light_cd := 0.0
var _dark_cd := 0.0

var marks: Dictionary = {} # enemy_id -> "light" | "dark" | "eclipse"
var light_trails: Array[Dictionary] = [] # [{from, to, life, tick, hit_cd}]
var dark_shots: Array[Dictionary] = [] # curved penetrating projectiles
var ult_time := 0.0
var ult_total_time := ULT_BASE_TIME
var ult_ext_count := 0
var eclipse_zones: Array[Dictionary] = [] # [{pos, radius, tick, ttl}]
var _domino_queue: Array[Vector2] = []
var _domino_cd := 0.0
var _revive_ready_at := -999.0
var _revive_due := false

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func has_ultimate() -> bool:
	return true

func _ramp_duration() -> float:
	var light_ramp_bonus := 1.0 + 0.01 * float(s.stat("light_ramp"))
	return maxf(0.45, RAMP_TIME * (1.0 - float(s.meta_trait("mech_ramp_fast"))) / light_ramp_bonus)

func _ramp_factor() -> float:
	if ult_time > 0.0 or _su("su_eclipse_fluid"): return 1.0
	return lerpf(RAMP_MIN, 1.0, clampf(ramp_timer / _ramp_duration(), 0.0, 1.0))

## Instant Light <-> Dark stance switch (su_eclipse_fluid: 0s lock & 0s ramp; perk_eclipse_30a: 3s dual fire + 0.5 dash).
func ship_action(_at: Vector2) -> bool:
	if s.dying or s.over: return false
	stance = "dark" if stance == "light" else "light"
	var fluid := _su("su_eclipse_fluid")
	switch_lock = 0.0 if fluid else SWITCH_LOCK
	ramp_timer = _ramp_duration() if fluid else 0.0
	if float(s.stat("shadow_veil")) > 0.0:
		_veil_timer = 3.0
	if stance == "light" and float(s.stat("light_ward")) > 0.0:
		var max_sh := float(s.stat("shield"))
		if max_sh > 0.0:
			s.shield = minf(max_sh, float(s.shield) + max_sh * 0.0025 * float(s.stat("light_ward")))
	if float(s.stat("perk_eclipse_30a")) > 0.0:
		_dual_timer = 3.0
		s.stamina = minf(float(s.max_stamina()), float(s.stamina) + float(s.CELL) * 0.5)
	s.feedback.emit("phase", s.player)
	s.event.emit("dash")
	return true

func on_damage_taken_scale() -> float:
	if _veil_timer > 0.0 and float(s.stat("shadow_veil")) > 0.0:
		return clampf(1.0 - 0.01 * float(s.stat("shadow_veil")), 0.45, 1.0)
	return 1.0

func speed_bonus_factor() -> float:
	if _veil_timer > 0.0 and float(s.stat("shadow_veil")) > 0.0:
		return 1.0 + 0.006 * float(s.stat("shadow_veil"))
	return 1.0

func _pick_screen_targets(primary: Dictionary, count: int) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	if not primary.is_empty() and float(primary.get("hp", 0.0)) > 0.0 and int(primary.get("id", 0)) != 0:
		pool.append(primary)
	var others: Array[Dictionary] = []
	var p := Vector2(s.player)
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0: continue
		if not pool.is_empty() and int(e.id) == int(pool[0].id): continue
		others.append(e)
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return p.distance_squared_to(Vector2(a.pos)) < p.distance_squared_to(Vector2(b.pos)))
	for e: Dictionary in others:
		if pool.size() >= count: break
		pool.append(e)
	# If fewer unique enemies exist than volley count, allow multiple Dark shots to focus the same target(s) on distinct arcs!
	if not pool.is_empty():
		var base_n := pool.size()
		var rr := 0
		while pool.size() < count:
			pool.append(pool[rr % base_n])
			rr += 1
	return pool

func fire(target: Dictionary, dt: float) -> void:
	if switch_lock > 0.0 and ult_time <= 0.0: return
	var rf := _ramp_factor() * maxf(0.35, float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)))
	var dual := _dual_timer > 0.0
	var do_light := (stance == "light" or ult_time > 0.0 or dual)
	var do_dark := (stance == "dark" or ult_time > 0.0 or dual)

	if do_light:
		_light_cd -= dt
		if _light_cd <= 0.0:
			var light_spd := 1.0 + 0.005 * float(s.stat("light_ramp"))
			_light_cd = 1.0 / (LIGHT_RATE * rf * light_spd)
			var l_share := 0.70 if (dual and ult_time <= 0.0 and stance != "light") else 1.0
			_fire_light_beam(target, l_share)
	if do_dark:
		_dark_cd -= dt
		if _dark_cd <= 0.0:
			_dark_cd = 1.0 / (DARK_RATE * rf)
			var d_share := 0.70 if (dual and ult_time <= 0.0 and stance != "dark") else 1.0
			_fire_dark_volley(target, d_share)

func _fire_light_beam(target: Dictionary, share: float = 1.0) -> void:
	var p := Vector2(s.player)
	var dir := p.direction_to(Vector2(target.pos))
	if dir.length_squared() < 0.001: dir = Vector2(s.aim)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	s.aim = dir
	var from := p + dir * 18.0
	var to := from + dir * LIGHT_RANGE
	var base_life := 0.50 if _su("su_eclipse_trail") else LIGHT_TRAIL_LIFE
	var echo_dur := 1.0 + 0.0035 * float(s.stat("shadow_echo"))
	var t_life := (base_life + float(s.meta_trait("mech_trail_life"))) * echo_dur
	light_trails.append({"from": from, "to": to, "life": t_life, "max_life": t_life, "tick": 0.05})
	s.event.emit("shoot")

	var crit: bool = ult_time > 0.0 or s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
	var reap_crit := 0.01 * float(s.stat("shadow_reap"))
	var light_mult := float(s.Synergy.light_beam_mult(s))
	var dmg := float(s.attack_damage()) * LIGHT_DMG * light_mult * share * ((2.0 + 0.01 * float(s.stat("crit_dmg")) + reap_crit) if crit else 1.0)
	var max_hits := 1 + int(s.stat("light_pierce"))
	var hits_done := 0
	var flare_pct := float(s.stat("light_flare"))
	for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
		if float(enemy.hp) <= 0.0: continue
		if not s.segment_hits(from, to, Vector2(enemy.pos), float(enemy.radius) + 8.0): continue
		var eid := int(enemy.id)
		if eid < 0:
			s.BossSpecial.hit_core(s, enemy, dmg)
		else:
			var prev_mark := String(marks.get(eid, ""))
			var combo_extra := (1.0 + 0.01 * float(s.stat("shadow_combo"))) if prev_mark == "dark" else 1.0
			var epos_hit := Vector2(enemy.pos)
			s.Effects.impact(s, shot({"pos": epos_hit, "velocity": dir * 900.0, "damage": dmg * combo_extra, "radius": 8.0,
				"hit": {}, "pierce": 99, "age": 0.0, "crit": crit, "src": "main", "incendiary": float(s.stat("incendiary"))}), enemy)
			enemy["shadow_marked"] = true
			if flare_pct > 0.0:
				var fl_dmg := float(s.attack_damage()) * (0.01 * flare_pct) * share
				s.effect.emit("spark", epos_hit, Vector2.ZERO, 85.0)
				for other_f: Dictionary in s.enemies.duplicate():
					if float(other_f.hp) <= 0.0 or int(other_f.id) == eid: continue
					if epos_hit.distance_to(Vector2(other_f.pos)) <= 85.0 + float(other_f.radius):
						s.Effects.hit(s, "main", other_f, fl_dmg, true, false, "blast")
			if ult_time > 0.0:
				marks[eid] = "eclipse"
			elif prev_mark == "dark":
				# Cross-Combo: Light hits Dark Mark -> flip to Light Mark + spawn 3-target chained Dark bullet!
				marks[eid] = "light"
				_spawn_chained_dark_shot(Vector2(enemy.pos), eid)
				# Tier 20 A perk (태양 플레어): 120px fire burst (110% atk) + spread Light Mark
				if float(s.stat("perk_eclipse_20a")) > 0.0:
					var epos := Vector2(enemy.pos)
					var fdmg := float(s.attack_damage()) * 1.10
					s.effect.emit("enemy_explosion", epos, Vector2.ZERO, 120.0)
					for other: Dictionary in s.enemies.duplicate():
						if float(other.hp) <= 0.0 or int(other.id) == eid: continue
						if epos.distance_to(Vector2(other.pos)) <= 120.0 + float(other.radius):
							s.Effects.hit(s, "perk_eclipse_20a", other, fdmg, true, false, "blast")
							marks[int(other.id)] = "light"
			else:
				marks[eid] = "light"
		hits_done += 1
		if hits_done >= max_hits: break

func _spawn_chained_dark_shot(origin: Vector2, skip_id: int) -> void:
	var targets: Array[Dictionary] = []
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0 or int(e.id) == skip_id: continue
		targets.append(e)
	targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return origin.distance_squared_to(Vector2(a.pos)) < origin.distance_squared_to(Vector2(b.pos)))
	var chain_cap := 5 if _su("su_eclipse_resonance") else 3
	var chain: Array[Dictionary] = []
	for i in mini(chain_cap, targets.size()):
		chain.append({"id": int(targets[i].id), "pos": Vector2(targets[i].pos)})
	if chain.is_empty(): return
	var first_pos := Vector2(chain[0].pos)
	var sign_c := 1.0 if s.rng.randf() < 0.5 else -1.0
	dark_shots.append({
		"mode": "chain",
		"p0": origin,
		"p2": first_pos,
		"ctrl": _curve_control(origin, first_pos, sign_c * 0.48),
		"t": 0.0,
		"pos": origin,
		"curve_sign": sign_c,
		"bend": 0.48,
		"chain": chain,
		"chain_idx": 0,
		"hit": {skip_id: true},
		"trail": PackedVector2Array([origin]),
	})

func _fire_dark_volley(target: Dictionary, share: float = 1.0) -> void:
	var volley_cnt := 4 if _su("su_eclipse_curve") else 3
	var targets := _pick_screen_targets(target, volley_cnt)
	if targets.is_empty(): return
	var p := Vector2(s.player)
	s.event.emit("shoot")
	for idx in targets.size():
		var e := targets[idx]
		var sign_c := -1.0 if idx % 2 == 0 else 1.0
		var ep := Vector2(e.pos)
		var bend_mag := 0.52 + 0.14 * float(idx) # outer curved shots bend harder
		dark_shots.append({
			"mode": "approach",
			"target_id": int(e.id),
			"p0": p,
			"p2": ep,
			"ctrl": _curve_control(p, ep, sign_c * bend_mag),
			"t": 0.0,
			"pos": p,
			"curve_sign": sign_c,
			"bend": bend_mag,
			"share": share,
			"hit": {},
			"trail": PackedVector2Array([p]),
		})

func _curve_control(a: Vector2, b: Vector2, bend: float) -> Vector2:
	var mid := (a + b) * 0.5
	var diff := b - a
	var perp := Vector2(-diff.y, diff.x)
	return mid + perp * bend

func _quad_bezier(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	var inv := 1.0 - t
	return inv * inv * a + 2.0 * inv * t * c + t * t * b

func _find_enemy(eid: int) -> Dictionary:
	for e: Dictionary in s.enemies:
		if int(e.id) == eid and float(e.hp) > 0.0: return e
	return {}

func step(dt: float) -> void:
	if _revive_due and not s.dying and not s.over:
		_revive_due = false
		eclipse_zones.append({"pos": Vector2(s.player), "radius": 150.0, "tick": 0.0, "ttl": 3.0, "revive": true})
		s.effect.emit("ultimate", s.player, Vector2.ZERO, 150.0)
	_dual_timer = maxf(0.0, _dual_timer - dt)
	_veil_timer = maxf(0.0, _veil_timer - dt)
	if switch_lock > 0.0:
		switch_lock = maxf(0.0, switch_lock - dt)
	else:
		ramp_timer = minf(_ramp_duration(), ramp_timer + dt)

	# Step domino zone explosions (0.03s interval, no cap, no decay!)
	if not _domino_queue.is_empty():
		_domino_cd -= dt
		while _domino_cd <= 0.0 and not _domino_queue.is_empty():
			var zpos: Vector2 = _domino_queue.pop_front()
			_detonate_eclipse_zone(zpos)
			_domino_cd += 0.03

	# Light afterimage trails hurt enemies crossing them (0.08s tick preserved)
	var echo_dmg := 1.0 + 0.01 * float(s.stat("shadow_echo"))
	var trail_dmg_mult := (0.20 if _su("su_eclipse_trail") else LIGHT_TRAIL_DMG) * echo_dmg
	for i in range(light_trails.size() - 1, -1, -1):
		var tr: Dictionary = light_trails[i]
		tr.life = float(tr.life) - dt
		tr.tick = float(tr.tick) - dt
		if float(tr.tick) <= 0.0:
			tr.tick = 0.08
			var tdmg := float(s.attack_damage()) * trail_dmg_mult
			for e: Dictionary in s.enemies.duplicate():
				if float(e.hp) <= 0.0: continue
				if s.segment_hits(Vector2(tr.from), Vector2(tr.to), Vector2(e.pos), float(e.radius) + 7.0):
					s.Effects.hit(s, "main", e, tdmg, true, false, "")
		if float(tr.life) <= 0.0: light_trails.remove_at(i)

	# Step curved penetrating Dark bullets (dynamic speed ramp applies to already-fired shots too!)
	var speed_now := DARK_BASE_SPEED * (1.0 + float(s.meta_trait("mech_dark_spd"))) * (_ramp_factor() if (stance == "dark" or ult_time > 0.0 or _dual_timer > 0.0) else 0.72)
	for i in range(dark_shots.size() - 1, -1, -1):
		var b: Dictionary = dark_shots[i]
		var mode := String(b.mode)
		# Track live target position while approaching / U-turning
		if mode == "approach":
			var te := _find_enemy(int(b.target_id))
			if not te.is_empty():
				b.p2 = Vector2(te.pos)
				b.ctrl = _curve_control(Vector2(b.p0), Vector2(b.p2), float(b.curve_sign) * float(b.get("bend", 0.52)))
		elif mode == "uturn_hit":
			var te := _find_enemy(int(b.target_id))
			if not te.is_empty():
				b.p2 = Vector2(te.pos)
		elif mode == "return":
			b.p2 = Vector2(s.player)
		elif mode == "chain":
			var chain: Array = b.chain
			var ci := int(b.chain_idx)
			if ci < chain.size():
				var te := _find_enemy(int(chain[ci].id))
				if not te.is_empty():
					chain[ci].pos = Vector2(te.pos)
					b.p2 = Vector2(te.pos)

		var seg_len := maxf(40.0, Vector2(b.p0).distance_to(Vector2(b.p2)) * 1.25)
		b.t = float(b.t) + (speed_now / seg_len) * dt
		var prev_pos := Vector2(b.pos)
		var next_pos := _quad_bezier(Vector2(b.p0), Vector2(b.ctrl), Vector2(b.p2), clampf(float(b.t), 0.0, 1.0))
		b.pos = next_pos
		var trail: PackedVector2Array = b.trail
		trail.append(next_pos)
		if trail.size() > 14: trail.remove_at(0)
		b.trail = trail

		# Penetrating collision check along step
		var hit_map: Dictionary = b.hit
		var empowered_triggered := false
		for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
			if float(enemy.hp) <= 0.0: continue
			var eid := int(enemy.id)
			if hit_map.has(eid): continue
			if not s.segment_hits(prev_pos, next_pos, Vector2(enemy.pos), float(enemy.radius) + 16.0): continue
			hit_map[eid] = true
			var crit: bool = ult_time > 0.0 or s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
			var prev_mark := String(marks.get(eid, ""))
			var combo_m := DARK_COMBO_BONUS + float(s.meta_trait("mech_combo_dmg")) + 0.01 * float(s.stat("shadow_combo"))
			var mult := combo_m if (mode == "approach" and prev_mark == "light") else 1.0
			if mode == "chain":
				mult *= 1.0 + 0.01 * float(s.stat("shadow_combo"))
			if _su("su_eclipse_resonance") and mode in ["uturn_hit", "return"]:
				mult *= 1.30
			if _su("su_eclipse_curve"):
				var bend_val := clampf(float(b.get("bend", 0.52)) / 0.90, 0.0, 1.0)
				mult *= 1.0 + 0.30 * bend_val
			var reap_crit := 0.01 * float(s.stat("shadow_reap"))
			var dmg := float(s.attack_damage()) * DARK_DMG * float(b.get("share", 1.0)) * mult * ((2.0 + 0.01 * float(s.stat("crit_dmg")) + reap_crit) if crit else 1.0)
			if eid < 0:
				s.BossSpecial.hit_core(s, enemy, dmg)
			else:
				var epos := Vector2(enemy.pos)
				s.Effects.impact(s, shot({"pos": epos, "velocity": (next_pos - prev_pos).normalized() * speed_now,
					"damage": dmg, "radius": 16.0, "hit": {}, "pierce": 99, "age": 0.0, "crit": crit, "src": "main"}), enemy)
				enemy["shadow_marked"] = true
				# Crowd-clearing dark pulse around each Dark hit!
				var splash_dmg := dmg * DARK_SPLASH_SHARE
				for near_e: Dictionary in s.enemies.duplicate():
					if float(near_e.hp) <= 0.0 or int(near_e.id) == eid: continue
					if epos.distance_to(Vector2(near_e.pos)) <= DARK_SPLASH_R + float(near_e.radius):
						s.Effects.hit(s, "main", near_e, splash_dmg, true, false, "blast")
				if ult_time > 0.0:
					marks[eid] = "eclipse"
				elif mode == "approach" and prev_mark == "light":
					# Cross-Combo: Dark hits Light Mark -> flip to Dark Mark + U-turn back through target & return to ship!
					marks[eid] = "dark"
					empowered_triggered = true
					var overshoot := next_pos + (next_pos - prev_pos).normalized() * 95.0
					b.mode = "uturn_hit"
					b.p0 = overshoot
					b.p2 = Vector2(enemy.pos)
					b.ctrl = _curve_control(overshoot, Vector2(enemy.pos), -float(b.curve_sign) * 0.72)
					b.t = 0.0
					b.hit = {} # allow hitting the target a second time on U-turn!
				elif prev_mark != "eclipse":
					marks[eid] = "dark"

		if empowered_triggered: continue

		# Segment completion transitions
		if float(b.t) >= 1.0:
			if mode == "approach":
				# Bend again after piercing (dark-blue second curve in user's sketch!)
				var forward := (Vector2(b.p2) - Vector2(b.p0)).normalized()
				if forward.length_squared() < 0.001: forward = Vector2.DOWN
				var exit_dir := forward.rotated(float(b.curve_sign) * 1.15)
				var exit_end := Vector2(b.p2) + exit_dir * 260.0
				b.mode = "post_pierce"
				b.p0 = Vector2(b.p2)
				b.p2 = exit_end
				b.ctrl = _curve_control(Vector2(b.p0), exit_end, float(b.curve_sign) * 0.55)
				b.t = 0.0
			elif mode == "uturn_hit":
				# Curve all the way back to the ship!
				b.mode = "return"
				b.p0 = Vector2(b.pos)
				b.p2 = Vector2(s.player)
				b.ctrl = _curve_control(Vector2(b.p0), Vector2(b.p2), float(b.curve_sign) * 0.45)
				b.t = 0.0
			elif mode == "chain":
				var next_ci := int(b.chain_idx) + 1
				var chain: Array = b.chain
				if next_ci < chain.size():
					b.chain_idx = next_ci
					b.p0 = Vector2(b.pos)
					b.p2 = Vector2(chain[next_ci].pos)
					b.curve_sign = -float(b.curve_sign)
					b.ctrl = _curve_control(Vector2(b.p0), Vector2(b.p2), float(b.curve_sign) * 0.5)
					b.t = 0.0
				else:
					dark_shots.remove_at(i)
			elif mode == "return":
				# Tier 20 B perk (월식 회귀): returning U-turn dark shot restores +4 shield & +2% ult charge!
				if float(s.stat("perk_eclipse_20b")) > 0.0:
					var max_sh := float(s.stat("shield"))
					if max_sh > 0.0: s.shield = minf(max_sh, float(s.shield) + 4.0)
					s.add_ult(2.0)
				dark_shots.remove_at(i)
			else:
				dark_shots.remove_at(i)

	# Step persistent Eclipse Zones (ult zones live until ult ends; revive zones have finite ttl)
	var upow := 1.0 + float(s.meta_trait("ult_power"))
	for i in range(eclipse_zones.size() - 1, -1, -1):
		var z: Dictionary = eclipse_zones[i]
		var is_rev := bool(z.get("revive", false))
		if is_rev:
			z.ttl = float(z.get("ttl", 0.0)) - dt
			if float(z.ttl) <= 0.0:
				eclipse_zones.remove_at(i)
				continue
		elif ult_time <= 0.0:
			eclipse_zones.remove_at(i)
			continue
		z.tick = float(z.tick) - dt
		if float(z.tick) <= 0.0:
			z.tick += ULT_ZONE_TICK
			var zp := Vector2(z.pos)
			var zr := float(z.radius)
			var zdmg := float(s.attack_damage()) * (1.80 if is_rev else ULT_ZONE_DMG * upow * echo_dmg) * (2.0 + 0.01 * float(s.stat("crit_dmg")) + 0.01 * float(s.stat("shadow_reap")))
			for e: Dictionary in s.enemies.duplicate():
				if float(e.hp) <= 0.0: continue
				if zp.distance_to(Vector2(e.pos)) <= zr + float(e.radius):
					marks[int(e.id)] = "eclipse"
					e["shadow_marked"] = true
					s.Effects.hit(s, "perk_eclipse_30b" if is_rev else "ult", e, zdmg, true, false, "crit")

func save_from_death() -> bool:
	if float(s.stat("perk_eclipse_30b")) <= 0.0 or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	_revive_due = true
	return true

func on_kill(enemy: Dictionary) -> void:
	var eid := int(enemy.id)
	var mk := String(marks.get(eid, ""))
	marks.erase(eid)
	if mk != "" and float(s.stat("shadow_reap")) > 0.0:
		s.add_ult(0.5 * (1.0 + 0.01 * float(s.stat("shadow_reap"))))
	if mk in ["light", "eclipse"] and float(s.stat("light_ward")) > 0.0:
		var max_sh := float(s.stat("shield"))
		if max_sh > 0.0:
			s.shield = minf(max_sh, float(s.shield) + max_sh * 0.0025 * float(s.stat("light_ward")))
	if ult_time > 0.0 and mk == "eclipse":
		var ext := maxf(0.05, ULT_EXT_START - ULT_EXT_DECAY * float(ult_ext_count))
		ult_ext_count += 1
		ult_time += ext
		ult_total_time = maxf(ult_total_time, ult_time)
		eclipse_zones.append({"pos": Vector2(enemy.pos), "radius": ULT_ZONE_RADIUS, "tick": 0.0})
		s.effect.emit("ultimate", Vector2(enemy.pos), Vector2.ZERO, ULT_ZONE_RADIUS)

func _detonate_eclipse_zone(zpos: Vector2) -> void:
	var dmg := float(s.attack_damage()) * 1.80
	s.effect.emit("enemy_explosion", zpos, Vector2.ZERO, 115.0)
	for e: Dictionary in (s.enemies + s.boss_cores).duplicate():
		if float(e.hp) <= 0.0: continue
		if zpos.distance_to(Vector2(e.pos)) <= 115.0 + float(e.radius):
			if int(e.id) < 0: s.BossSpecial.hit_core(s, e, dmg)
			else: s.Effects.hit(s, "su_eclipse_domino", e, dmg, true, false, "blast")

func _flush_zones_for_domino(instant: bool) -> void:
	var popped: Array[Vector2] = []
	for i in range(eclipse_zones.size() - 1, -1, -1):
		if not bool(eclipse_zones[i].get("revive", false)):
			popped.append(Vector2(eclipse_zones[i].pos))
			eclipse_zones.remove_at(i)
	if instant:
		while not _domino_queue.is_empty():
			_detonate_eclipse_zone(_domino_queue.pop_front())
		for zp: Vector2 in popped:
			_detonate_eclipse_zone(zp)
	elif _su("su_eclipse_domino"):
		for zp: Vector2 in popped:
			_domino_queue.append(zp)
		_domino_cd = 0.0

## Auto-detonates lingering zones right BEFORE a real boss (mid-boss 13 / final-boss 14) enters (never for rusher 26).
func on_boss_spawning(kind: int) -> void:
	if kind in [13, 14] and _su("su_eclipse_domino"):
		_flush_zones_for_domino(true)

func ultimate() -> void:
	var base_t := 6.0 if _su("su_eclipse_domino") else ULT_BASE_TIME
	ult_time = base_t + float(s.meta_trait("ult_dur"))
	ult_total_time = ult_time
	ult_ext_count = 0
	for i in range(eclipse_zones.size() - 1, -1, -1):
		if not bool(eclipse_zones[i].get("revive", false)): eclipse_zones.remove_at(i)
	switch_lock = 0.0
	ramp_timer = _ramp_duration()

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	if ult_time <= 0.0:
		_flush_zones_for_domino(false)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return maxf(1.0, ult_total_time)

func draw_ground(canvas: Node2D) -> void:
	for z: Dictionary in eclipse_zones:
		var zp := Vector2(z.pos)
		var zr := float(z.radius)
		canvas.draw_circle(zp, zr, Color(0.18, 0.08, 0.32, 0.38))
		canvas.draw_arc(zp, zr, 0.0, TAU, 36, Color("ffdf6b", 0.85), 2.8, true)
		canvas.draw_arc(zp, zr * 0.72, 0.0, TAU, 28, Color("5a78ff", 0.7), 2.0, true)

func draw(canvas: Node2D, _glows: Array) -> void:
	# Stance ring around ship
	var p := Vector2(s.player)
	var s_col := Color("ffdf6b") if stance == "light" else Color("4a88ff")
	if ult_time > 0.0: s_col = Color("d88cff")
	canvas.draw_arc(p, 26.0, 0.0, TAU, 32, Color(s_col, 0.65), 2.0, true)

	# Light beam afterimages
	for tr: Dictionary in light_trails:
		var u := clampf(float(tr.life) / maxf(0.01, float(tr.get("max_life", LIGHT_TRAIL_LIFE))), 0.0, 1.0)
		canvas.draw_line(Vector2(tr.from), Vector2(tr.to), Color(1.0, 0.72, 0.24, 0.35 * u), 12.0 * u, true)
		canvas.draw_line(Vector2(tr.from), Vector2(tr.to), Color(1.0, 0.96, 0.78, 0.92 * u), 4.0 * u, true)

	# Curved Dark penetrating bullets & trails
	for b: Dictionary in dark_shots:
		var mode := String(b.mode)
		var col := Color("2e4cff") if mode in ["post_pierce", "chain"] else (Color("b56bff") if mode in ["uturn_hit", "return"] else Color("38b6ff"))
		var trail: PackedVector2Array = b.trail
		if trail.size() >= 2:
			canvas.draw_polyline(trail, Color(col, 0.72), 3.6, true)
		var bp := Vector2(b.pos)
		canvas.draw_circle(bp, 8.5, Color(col, 0.32))
		canvas.draw_circle(bp, 5.0, col)
		canvas.draw_circle(bp, 2.2, Color.WHITE)

	# Enemy mark indicators
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0: continue
		var mk := String(marks.get(int(e.id), ""))
		if mk == "": continue
		var ep := Vector2(e.pos)
		var er := float(e.radius) + 6.0
		var mc := Color("ffdf6b") if mk == "light" else (Color("4d88ff") if mk == "dark" else Color("e070ff"))
		canvas.draw_arc(ep, er, 0.0, TAU, 20, Color(mc, 0.85), 2.2, true)
