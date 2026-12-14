extends "res://scripts/ships/ship_module.gd"
## 발키리 (Normal Mid-Boss Milestone unlock, 방벽 속성):
## - High Armor / Low HP brawler (intrinsic -28% incoming damage via on_damage_taken_scale).
## - Basic Attack: Close-mid 180° sweeping axe cleave toward target.
##   • Every hit applies +1 Mark (up to MAX_ENEMY_MARKS = 4 per enemy).
##   • Each Mark spawns 1 orbiting melee axe around THAT enemy, slicing it periodically.
##   • Simultaneously grants the player +1 close-mid orbiting axe (up to MAX_PLAYER_AXES = 8).
## - Right-Click / Ship Action (도끼 투척):
##   • Aim-assisted spinning axe throw toward cursor/enemy; ALWAYS deals Critical damage and applies +1 Mark (+4 during Ult!).
## - Ultimate (전장의 여신 — 3.0s, fast cycle):
##   • Instantly maxes marks (4) on all currently marked enemies & maxes player axes (8)!
##   • Boosts axe orbit speed & throw speed/cooldown!
##   • Any new enemy hit during Ult instantly jumps to max 4 marks!
##   • Reverts cleanly to pre-ult mark/axe counts after 3.0s!

const CLEAVE_RANGE := 128.0 # slightly larger than PLAYER_ORBIT_R (96.0)
const CLEAVE_HALF_ARC := PI * 0.5 # 180-degree frontal arc
const CLEAVE_COOLDOWN := 0.58
const CLEAVE_DMG := 1.95

const MAX_ENEMY_MARKS := 4
const MAX_PLAYER_AXES := 8
const PLAYER_ORBIT_R := 96.0
const PLAYER_ORBIT_SPEED := 2.6 # calmer base spin so every orbiting axe reads & connects cleanly
const ENEMY_ORBIT_SPEED := 5.4 # fast buzzsaw orbit around marked meteors
const ENEMY_ORBIT_R := 24.0
const ORBIT_HIT_GAP := 0.28
const PLAYER_AXE_DMG := 0.55
const ENEMY_AXE_DMG := 0.72

const THROW_CD := 0.13 # smooth hold-RMB rapid throw cadence (consumes own orbiting axe)
const THROW_SPEED := 720.0
const THROW_RANGE := 520.0
const THROW_DMG := 1.85
const THROW_ASSIST := 115.0

const ULT_TIME := 3.0
const ULT_ORBIT_SPEED := 2.2
const ULT_THROW_SPEED := 1.75
const ULT_AXE_SCALE := 1.55
const BASE_AXE_SCALE := 1.05
const ARMOR_DR := 0.30 # intrinsic shield-active damage reduction (-30%)
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.5

const EXCLUDED := ["velocity", "rebound", "homing", "pierce"]
const KIT := {"excluded_effects": EXCLUDED}

var _cleave_cd := 0.0
var _cleave_count := 0
var _twin_slash_timer := 0.0
var _twin_slash_dir := Vector2.UP
var _throw_cd := 0.0
var _vortex_throw_cd := 0.0
var _orbit_angle := 0.0
var _enemy_orbit_angle := 0.0
var _player_axe_cd: Dictionary = {} # "eid_idx" -> next_hit_time
var _enemy_axe_cd: Dictionary = {} # "host_other" -> next_hit_time
var player_axes := 0
var enemy_marks: Dictionary = {} # enemy_id -> int (1..4 or 6)
var slashes: Array[Dictionary] = [] # [{pos, angle, life, max_life, radius, full}]
var thrown_axes: Array[Dictionary] = [] # [{pos, vel, life, hit, spin, pierce, forced_crit}]

var ult_time := 0.0
var _saved_player_axes := 0
var _saved_enemy_marks: Dictionary = {}
var _revive_ready_at := -999.0
var _revive_due := false

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _max_enemy_marks() -> int:
	return 6 if _su("su_valkyrie_orbit") else MAX_ENEMY_MARKS

func _max_player_axes() -> int:
	return 12 if _su("su_valkyrie_orbit") else MAX_PLAYER_AXES

func _player_axe_scale() -> float:
	return ULT_AXE_SCALE if ult_time > 0.0 else BASE_AXE_SCALE

func _enemy_orbit_radius(enemy: Dictionary) -> float:
	var er := float(enemy.get("radius", 18.0))
	return er + maxf(ENEMY_ORBIT_R, er * 0.45)

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func has_ultimate() -> bool:
	return true

func ult_charge_factor() -> float:
	return 1.40 if _su("su_valkyrie_vortex") else 1.0

func on_damage_taken_scale() -> float:
	# Armor DR only applies while shield is active (-30% base, -60% with su_valkyrie_thorns)
	if float(s.shield) > 0.0 and float(s.shield_lock) <= 0.0:
		return 1.0 - (0.60 if _su("su_valkyrie_thorns") else ARMOR_DR)
	return 1.0

func on_ram(enemy: Dictionary, _amount: float) -> void:
	if _su("su_valkyrie_thorns") and float(enemy.hp) > 0.0:
		s.Effects.hit(s, "su_valkyrie_thorns", enemy, float(s.attack_damage()) * 2.00, true, false, "")

func catch_shot(_shot: Dictionary, _previous: Vector2) -> bool:
	return ult_time > 0.0 and _su("su_valkyrie_vortex") and player_axes > 0

func on_laser(_owner_id: int, _hazard: Dictionary) -> bool:
	return ult_time > 0.0 and _su("su_valkyrie_vortex") and player_axes > 0

func _apply_mark(enemy: Dictionary, add_player_axe: bool = true) -> void:
	var eid := int(enemy.id)
	if eid <= 0: return
	var cur := int(enemy_marks.get(eid, 0))
	var max_m := _max_enemy_marks()
	var next := max_m if ult_time > 0.0 else mini(max_m, cur + 1)
	enemy_marks[eid] = next
	if add_player_axe:
		var max_p := _max_player_axes()
		player_axes = max_p if ult_time > 0.0 else mini(max_p, player_axes + 1)

func fire(target: Dictionary, dt: float) -> void:
	_cleave_cd -= dt
	if _cleave_cd > 0.0: return
	var rate_s: float = maxf(0.3, float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)))
	_cleave_cd = CLEAVE_COOLDOWN / rate_s
	var p := Vector2(s.player)
	var dir := p.direction_to(Vector2(target.pos))
	if dir.length_squared() < 0.001: dir = Vector2(s.aim)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	s.aim = dir
	var twin := _su("su_valkyrie_twin")
	_perform_cleave(dir, 1.35 if twin else CLEAVE_DMG)
	if twin:
		_twin_slash_timer = 0.11
		_twin_slash_dir = dir
	var full_360 := float(s.stat("perk_valkyrie_30a")) > 0.0
	_cleave_count += 1
	if full_360 and _cleave_count % 3 == 0:
		_spawn_thrown_axe(Vector2(target.pos))

func _perform_cleave(dir: Vector2, dmg_mult: float) -> void:
	var p := Vector2(s.player)
	var arc_angle := dir.angle()
	var full_360 := float(s.stat("perk_valkyrie_30a")) > 0.0
	var reach := CLEAVE_RANGE * (1.0 + float(s.meta_trait("mech_cleave_r"))) * (1.30 if _su("su_valkyrie_twin") else 1.0)
	slashes.append({"pos": p, "angle": arc_angle, "life": 0.22, "max_life": 0.22, "radius": reach, "full": full_360})
	s.event.emit("shoot")

	var dmg_base := float(s.attack_damage()) * dmg_mult * (1.20 if full_360 else 1.0)
	var hit_any := false
	for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
		if float(enemy.hp) <= 0.0: continue
		var off := Vector2(enemy.pos) - p
		var d := off.length()
		if d > reach + float(enemy.radius): continue
		var ang_diff := absf(wrapf(off.angle() - arc_angle, -PI, PI))
		if not full_360 and d > float(enemy.radius) + 18.0 and ang_diff > CLEAVE_HALF_ARC: continue
		hit_any = true
		var crit: bool = s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
		var dmg := dmg_base * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, dmg)
		else:
			s.Effects.impact(s, shot({"pos": Vector2(enemy.pos), "velocity": dir * 320.0, "damage": dmg, "radius": 18.0,
				"hit": {}, "pierce": 99, "age": 0.0, "crit": crit, "src": "main"}), enemy)
			_apply_mark(enemy, true)
	if hit_any and not s.enemies.is_empty():
		s.Hack.on_attack(s, s.enemies[0])

## Right-click / Ship action: No cooldown; consumes 1 player orbiting axe to throw! (Cannot throw at 0 axes.)
func ship_action(at: Vector2) -> bool:
	if _throw_cd > 0.0 or player_axes <= 0 or s.dying or s.over: return false
	_throw_cd = THROW_CD
	player_axes -= 1
	_spawn_thrown_axe(at)
	s.event.emit("shoot")
	return true

## Holding right-click continuously throws orbiting axes without needing rapid clicks.
func ship_action_held(at: Vector2) -> bool:
	return ship_action(at)

func _spawn_thrown_axe(at: Vector2) -> void:
	var speed_mult := ULT_THROW_SPEED if ult_time > 0.0 else 1.0
	var p := Vector2(s.player)
	var aim_pos := at
	# 1) Aim assist toward enemy near cursor; 2) if cursor isn't aimed at an enemy, auto-target nearest living enemy!
	var found := false
	var best_d := THROW_ASSIST
	for enemy: Dictionary in s.enemies:
		if float(enemy.hp) <= 0.0: continue
		var d := Vector2(enemy.pos).distance_to(at)
		if d < best_d:
			best_d = d
			aim_pos = Vector2(enemy.pos)
			found = true
	if not found:
		var near_d := INF
		for enemy: Dictionary in s.enemies:
			if float(enemy.hp) <= 0.0: continue
			var d := p.distance_squared_to(Vector2(enemy.pos))
			if d < near_d:
				near_d = d
				aim_pos = Vector2(enemy.pos)
				found = true
	var dir := p.direction_to(aim_pos)
	if dir.length_squared() < 0.001: dir = Vector2(s.aim)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	var spd := THROW_SPEED * speed_mult
	var piercing := _su("su_valkyrie_pierce")
	thrown_axes.append({"pos": p + dir * 18.0, "vel": dir * spd, "life": THROW_RANGE / spd, "hit": {}, "spin": 0.0,
		"pierce": piercing, "forced_crit": piercing})

func step(dt: float) -> void:
	if _revive_due and not s.dying and not s.over:
		_revive_due = false
		s.shield = float(s.stat("shield"))
		s.shield_lock = 0.0
		if ult_time <= 0.0: ultimate()
		else: ult_time = maxf(ult_time, ult_total())
	_throw_cd = maxf(0.0, _throw_cd - dt)
	if _twin_slash_timer > 0.0:
		_twin_slash_timer = maxf(0.0, _twin_slash_timer - dt)
		if _twin_slash_timer <= 0.0 and not s.dying and not s.over:
			_perform_cleave(_twin_slash_dir, 1.35)
	# su_valkyrie_vortex: during ult, orbiting axes intercept nearby hostile shots & throw free mark axes every 0.1s!
	if ult_time > 0.0 and _su("su_valkyrie_vortex"):
		if player_axes > 0:
			var p := Vector2(s.player)
			for hi in range(s.hostile.size() - 1, -1, -1):
				var h: Dictionary = s.hostile[hi]
				var hp_v := Vector2(h.pos)
				var blocked := false
				for idx in player_axes:
					var ang := _orbit_angle + TAU * float(idx) / float(player_axes)
					var ax_pos := p + Vector2.from_angle(ang) * PLAYER_ORBIT_R
					if ax_pos.distance_to(hp_v) <= 40.0 + float(h.get("radius", 6.0)):
						blocked = true
						break
				if blocked:
					s.effect.emit("spark", hp_v, Vector2.ZERO, 12.0)
					s.hostile.remove_at(hi)
		_vortex_throw_cd -= dt
		if _vortex_throw_cd <= 0.0:
			_vortex_throw_cd = 0.10
			var best_e: Dictionary = {}
			var best_d := INF
			var p := Vector2(s.player)
			for e: Dictionary in s.enemies:
				if float(e.hp) <= 0.0 or int(enemy_marks.get(int(e.id), 0)) > 0: continue
				var d := p.distance_squared_to(Vector2(e.pos))
				if d < best_d:
					best_d = d
					best_e = e
			if not best_e.is_empty():
				_spawn_thrown_axe(Vector2(best_e.pos))
	var frenzy := float(s.stat("perk_valkyrie_20a")) > 0.0 and player_axes >= 4
	var orbit_mult := (ULT_ORBIT_SPEED if ult_time > 0.0 else 1.0) * (1.0 + float(s.meta_trait("mech_orbit_spd"))) * (1.40 if frenzy else 1.0)
	_orbit_angle = wrapf(_orbit_angle + PLAYER_ORBIT_SPEED * orbit_mult * dt, 0.0, TAU)
	_enemy_orbit_angle = wrapf(_enemy_orbit_angle + ENEMY_ORBIT_SPEED * orbit_mult * dt, 0.0, TAU)

	# Decay visual cleave arcs
	for i in range(slashes.size() - 1, -1, -1):
		slashes[i].life = float(slashes[i].life) - dt
		if float(slashes[i].life) <= 0.0: slashes.remove_at(i)

	# Step thrown axes (infinite pierce & guaranteed crit only with su_valkyrie_pierce!)
	for i in range(thrown_axes.size() - 1, -1, -1):
		var axe: Dictionary = thrown_axes[i]
		axe.life = float(axe.life) - dt
		axe.pos = Vector2(axe.pos) + Vector2(axe.vel) * dt
		axe.spin = float(axe.spin) + 18.0 * dt
		var hit_map: Dictionary = axe.hit
		var piercing := bool(axe.get("pierce", false))
		var consumed := false
		for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
			if float(enemy.hp) <= 0.0: continue
			var eid := int(enemy.id)
			if hit_map.has(eid): continue
			if Vector2(axe.pos).distance_to(Vector2(enemy.pos)) <= float(enemy.radius) + 18.0:
				hit_map[eid] = true
				var max_marked := int(enemy_marks.get(eid, 0)) >= _max_enemy_marks()
				var exec_throw := max_marked and float(s.stat("perk_valkyrie_20b")) > 0.0
				var is_crit: bool = bool(axe.get("forced_crit", false)) or s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
				var crit_mult := (2.0 + 0.01 * float(s.stat("crit_dmg"))) if is_crit else 1.0
				var dmg := float(s.attack_damage()) * THROW_DMG * (1.0 + float(s.meta_trait("mech_throw_dmg"))) * (1.80 if exec_throw else 1.0) * crit_mult
				if eid < 0:
					s.BossSpecial.hit_core(s, enemy, dmg)
				else:
					s.Effects.impact(s, shot({"pos": Vector2(enemy.pos), "velocity": Vector2(axe.vel), "damage": dmg, "radius": 18.0,
						"hit": {}, "pierce": 99 if piercing else 0, "age": 0.0, "crit": is_crit, "src": "main"}), enemy)
					if exec_throw:
						var epos := Vector2(enemy.pos)
						var bdmg := float(s.attack_damage()) * 1.50
						s.effect.emit("enemy_explosion", epos, Vector2.ZERO, 110.0)
						for other: Dictionary in s.enemies.duplicate():
							if float(other.hp) <= 0.0 or int(other.id) == eid: continue
							if epos.distance_to(Vector2(other.pos)) <= 110.0 + float(other.radius):
								s.Effects.hit(s, "perk_valkyrie_20b", other, bdmg, true, false, "blast")
					_apply_mark(enemy, true)
				if not piercing:
					consumed = true
					break
		if consumed or float(axe.life) <= 0.0:
			thrown_axes.remove_at(i)

	# Clean up dead enemy marks & run continuous per-axe contact collision
	var alive_ids := {}
	for e: Dictionary in s.enemies:
		if float(e.hp) > 0.0: alive_ids[int(e.id)] = e
	for k: Variant in enemy_marks.keys().duplicate():
		if not alive_ids.has(int(k)): enemy_marks.erase(k)

	var now := float(s.elapsed)
	var hit_gap := maxf(0.14, ORBIT_HIT_GAP / maxf(1.0, orbit_mult * 0.65))
	var atk := float(s.attack_damage()) * (1.30 if frenzy else 1.0) * (1.0 + float(s.meta_trait("ult_power")))
	# 1) Player orbiting axes: every axe independently hits enemies on contact; hitbox enlarges during Ultimate!
	if player_axes > 0:
		var p := Vector2(s.player)
		var p_axe_r := 34.0 if ult_time > 0.0 else 22.0
		for idx in player_axes:
			var ang := _orbit_angle + TAU * float(idx) / float(player_axes)
			var ax_pos := p + Vector2.from_angle(ang) * PLAYER_ORBIT_R
			for e: Dictionary in s.enemies.duplicate():
				if float(e.hp) <= 0.0: continue
				var eid := int(e.id)
				var key := "%d_%d" % [eid, idx]
				if now < float(_player_axe_cd.get(key, -99.0)): continue
				if ax_pos.distance_to(Vector2(e.pos)) <= float(e.radius) + p_axe_r:
					_player_axe_cd[key] = now + hit_gap
					s.Effects.hit(s, "main", e, atk * PLAYER_AXE_DMG, true, false, "")
	# 2) Enemy-attached orbiting axes: orbit at radius proportional to host meteor size, do NOT hurt host,
	#    and generously slash ALL nearby OTHER enemies!
	var mark_mult := 1.0 + float(s.meta_trait("mech_mark_dmg"))
	for eid_v: Variant in enemy_marks.keys().duplicate():
		var host_id := int(eid_v)
		if not alive_ids.has(host_id): continue
		var host_e: Dictionary = alive_ids[host_id]
		if float(host_e.hp) <= 0.0: continue
		var cnt := int(enemy_marks.get(host_id, 0))
		if cnt <= 0: continue
		var hp_pos := Vector2(host_e.pos)
		var er := _enemy_orbit_radius(host_e)
		for k in cnt:
			var ang := -_enemy_orbit_angle + TAU * float(k) / float(cnt)
			var ax_pos := hp_pos + Vector2.from_angle(ang) * er
			for other: Dictionary in s.enemies.duplicate():
				var oid := int(other.id)
				if oid == host_id or float(other.hp) <= 0.0: continue
				var ekey := "%d_%d_%d" % [host_id, k, oid]
				if now < float(_enemy_axe_cd.get(ekey, -99.0)): continue
				if ax_pos.distance_to(Vector2(other.pos)) <= float(other.radius) + 28.0:
					_enemy_axe_cd[ekey] = now + hit_gap
					s.Effects.hit(s, "main", other, atk * ENEMY_AXE_DMG * mark_mult, true, false, "")

func save_from_death() -> bool:
	if float(s.stat("perk_valkyrie_30b")) <= 0.0 or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	_revive_due = true
	return true

func ultimate() -> void:
	_saved_player_axes = player_axes
	_saved_enemy_marks = enemy_marks.duplicate()
	ult_time = ult_total()
	_vortex_throw_cd = 0.0
	player_axes = _max_player_axes()
	var max_m := _max_enemy_marks()
	for eid_v: Variant in enemy_marks.keys():
		if int(enemy_marks[eid_v]) > 0:
			enemy_marks[eid_v] = max_m

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	if ult_time <= 0.0:
		player_axes = mini(player_axes, _saved_player_axes)
		for eid_v: Variant in enemy_marks.keys().duplicate():
			if _saved_enemy_marks.has(eid_v):
				enemy_marks[eid_v] = mini(int(enemy_marks[eid_v]), int(_saved_enemy_marks[eid_v]))
			else:
				enemy_marks[eid_v] = mini(int(enemy_marks[eid_v]), 1)
		_saved_enemy_marks.clear()

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	var base := 2.0 if _su("su_valkyrie_vortex") else ULT_TIME
	return base + float(s.meta_trait("ult_dur"))

func _draw_axe(canvas: Node2D, at: Vector2, rot: float, scale_k: float, col: Color) -> void:
	var f := Vector2.from_angle(rot)
	var side := Vector2(-f.y, f.x)
	canvas.draw_line(at - f * 10.0 * scale_k, at + f * 12.0 * scale_k, Color("ffd9a8"), 2.4 * scale_k, true)
	var blade := PackedVector2Array([
		at + f * 4.0 * scale_k,
		at + f * 12.0 * scale_k + side * 9.0 * scale_k,
		at + f * 2.0 * scale_k + side * 12.0 * scale_k,
		at - f * 2.0 * scale_k + side * 4.0 * scale_k,
	])
	canvas.draw_colored_polygon(blade, col)

func draw(canvas: Node2D, _glows: Array) -> void:
	var p := Vector2(s.player)
	var axe_col := Color("ffdf6b") if ult_time > 0.0 else Color("ff7898")
	# Cleave crescent arcs
	for sl: Dictionary in slashes:
		var u := clampf(float(sl.life) / maxf(0.01, float(sl.max_life)), 0.0, 1.0)
		var a := float(sl.angle)
		var span := PI if bool(sl.get("full", false)) else CLEAVE_HALF_ARC
		canvas.draw_arc(Vector2(sl.pos), float(sl.radius), a - span, a + span, 36 if bool(sl.get("full", false)) else 28, Color(axe_col, 0.85 * u), 8.0 * u, true)
		canvas.draw_arc(Vector2(sl.pos), float(sl.radius) * 0.78, a - span, a + span, 28, Color(1.0, 0.94, 0.96, 0.5 * u), 3.0 * u, true)
	# Player orbiting axes (larger during Ultimate!)
	var p_scale := _player_axe_scale()
	for i in player_axes:
		var ang := _orbit_angle + TAU * float(i) / float(maxi(1, player_axes))
		_draw_axe(canvas, p + Vector2.from_angle(ang) * PLAYER_ORBIT_R, ang + PI * 0.5, p_scale, axe_col)
	# Enemy-marked orbiting axes (radius scales dynamically with meteor radius, spinning fast!)
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0: continue
		var cnt := int(enemy_marks.get(int(e.id), 0))
		if cnt <= 0: continue
		var ep := Vector2(e.pos)
		var er := _enemy_orbit_radius(e)
		var escale := clampf(0.85 + float(e.radius) * 0.008, 0.85, 1.35)
		for k in cnt:
			var ang := -_enemy_orbit_angle + TAU * float(k) / float(cnt)
			_draw_axe(canvas, ep + Vector2.from_angle(ang) * er, ang - PI * 0.5, escale, Color("ff5c77"))
	# Thrown axes
	for t: Dictionary in thrown_axes:
		_draw_axe(canvas, Vector2(t.pos), float(t.spin), 1.35, Color("ffe885"))
