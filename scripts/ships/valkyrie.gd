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

const CLEAVE_RANGE := 215.0
const CLEAVE_HALF_ARC := PI * 0.5 # 180-degree frontal arc
const CLEAVE_COOLDOWN := 0.58
const CLEAVE_DMG := 1.45

const MAX_ENEMY_MARKS := 4
const MAX_PLAYER_AXES := 8
const PLAYER_ORBIT_R := 96.0
const ENEMY_ORBIT_R := 34.0
const ORBIT_TICK := 0.34
const PLAYER_AXE_DMG := 0.55
const ENEMY_AXE_DMG := 0.38

const THROW_CD := 0.65
const THROW_SPEED := 720.0
const THROW_RANGE := 520.0
const THROW_DMG := 1.85
const THROW_ASSIST := 115.0

const ULT_TIME := 3.0
const ULT_ORBIT_SPEED := 2.2
const ULT_THROW_SPEED := 1.75
const ARMOR_DR := 0.28 # intrinsic high-armor damage reduction (-28%)
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.5

const EXCLUDED := ["velocity", "rebound", "homing"]

var _cleave_cd := 0.0
var _cleave_count := 0
var _throw_cd := 0.0
var _orbit_angle := 0.0
var _orbit_tick := 0.0
var player_axes := 0
var enemy_marks: Dictionary = {} # enemy_id -> int (1..4)
var slashes: Array[Dictionary] = [] # [{pos, angle, life, max_life, radius, full}]
var thrown_axes: Array[Dictionary] = [] # [{pos, vel, life, hit, spin}]

var ult_time := 0.0
var _saved_player_axes := 0
var _saved_enemy_marks: Dictionary = {}
var _revive_ready_at := -999.0
var _revive_due := false

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func has_ultimate() -> bool:
	return true

func on_damage_taken_scale() -> float:
	return 1.0 - ARMOR_DR

func _apply_mark(enemy: Dictionary, add_player_axe: bool = true) -> void:
	var eid := int(enemy.id)
	if eid <= 0: return
	var cur := int(enemy_marks.get(eid, 0))
	var next := MAX_ENEMY_MARKS if ult_time > 0.0 else mini(MAX_ENEMY_MARKS, cur + 1)
	enemy_marks[eid] = next
	if add_player_axe:
		player_axes = MAX_PLAYER_AXES if ult_time > 0.0 else mini(MAX_PLAYER_AXES, player_axes + 1)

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
	var arc_angle := dir.angle()
	var full_360 := float(s.stat("perk_valkyrie_30a")) > 0.0
	var reach := CLEAVE_RANGE * (1.0 + float(s.meta_trait("mech_cleave_r")))
	slashes.append({"pos": p, "angle": arc_angle, "life": 0.22, "max_life": 0.22, "radius": reach, "full": full_360})
	s.event.emit("shoot")
	_cleave_count += 1
	if full_360 and _cleave_count % 3 == 0:
		_spawn_thrown_axe(Vector2(target.pos))

	var dmg_base := float(s.attack_damage()) * CLEAVE_DMG * (1.20 if full_360 else 1.0)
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

## Right-click / Ship action: Aim-assisted guaranteed-crit axe throw!
func ship_action(at: Vector2) -> bool:
	if _throw_cd > 0.0 or s.dying or s.over: return false
	var speed_mult := ULT_THROW_SPEED if ult_time > 0.0 else 1.0
	_throw_cd = (THROW_CD / maxf(0.4, float(s.rate_scale()))) / speed_mult
	_spawn_thrown_axe(at)
	s.event.emit("shoot")
	return true

func _spawn_thrown_axe(at: Vector2) -> void:
	var speed_mult := ULT_THROW_SPEED if ult_time > 0.0 else 1.0
	var p := Vector2(s.player)
	var aim_pos := at
	# Generous aim assist toward enemy nearest cursor
	var best_d := THROW_ASSIST
	for enemy: Dictionary in s.enemies:
		if float(enemy.hp) <= 0.0: continue
		var d := Vector2(enemy.pos).distance_to(at)
		if d < best_d:
			best_d = d
			aim_pos = Vector2(enemy.pos)
	var dir := p.direction_to(aim_pos)
	if dir.length_squared() < 0.001: dir = Vector2(s.aim)
	if dir.length_squared() < 0.001: dir = Vector2.UP
	dir = dir.normalized()
	var spd := THROW_SPEED * speed_mult
	thrown_axes.append({"pos": p + dir * 18.0, "vel": dir * spd, "life": THROW_RANGE / spd, "hit": {}, "spin": 0.0})

func step(dt: float) -> void:
	if _revive_due and not s.dying and not s.over:
		_revive_due = false
		s.shield = float(s.stat("shield"))
		s.shield_lock = 0.0
		if ult_time <= 0.0: ultimate()
		else: ult_time = maxf(ult_time, ult_total())
	_throw_cd = maxf(0.0, _throw_cd - dt)
	var frenzy := float(s.stat("perk_valkyrie_20a")) > 0.0 and player_axes >= 4
	var orbit_mult := (ULT_ORBIT_SPEED if ult_time > 0.0 else 1.0) * (1.0 + float(s.meta_trait("mech_orbit_spd"))) * (1.40 if frenzy else 1.0)
	var orbit_spd := 4.4 * orbit_mult
	_orbit_angle = wrapf(_orbit_angle + orbit_spd * dt, 0.0, TAU)

	# Decay visual cleave arcs
	for i in range(slashes.size() - 1, -1, -1):
		slashes[i].life = float(slashes[i].life) - dt
		if float(slashes[i].life) <= 0.0: slashes.remove_at(i)

	# Step thrown axes (guaranteed CRIT + Mark!)
	for i in range(thrown_axes.size() - 1, -1, -1):
		var axe: Dictionary = thrown_axes[i]
		axe.life = float(axe.life) - dt
		axe.pos = Vector2(axe.pos) + Vector2(axe.vel) * dt
		axe.spin = float(axe.spin) + 18.0 * dt
		var hit_map: Dictionary = axe.hit
		for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
			if float(enemy.hp) <= 0.0: continue
			var eid := int(enemy.id)
			if hit_map.has(eid): continue
			if Vector2(axe.pos).distance_to(Vector2(enemy.pos)) <= float(enemy.radius) + 18.0:
				hit_map[eid] = true
				var max_marked := int(enemy_marks.get(eid, 0)) >= MAX_ENEMY_MARKS
				var exec_throw := max_marked and float(s.stat("perk_valkyrie_20b")) > 0.0
				var dmg := float(s.attack_damage()) * THROW_DMG * (1.0 + float(s.meta_trait("mech_throw_dmg"))) * (1.80 if exec_throw else 1.0) * (2.0 + 0.01 * float(s.stat("crit_dmg")))
				if eid < 0:
					s.BossSpecial.hit_core(s, enemy, dmg)
				else:
					s.Effects.impact(s, shot({"pos": Vector2(enemy.pos), "velocity": Vector2(axe.vel), "damage": dmg, "radius": 18.0,
						"hit": {}, "pierce": 99, "age": 0.0, "crit": true, "src": "main"}), enemy)
					if exec_throw:
						var epos := Vector2(enemy.pos)
						var bdmg := float(s.attack_damage()) * 1.50
						s.effect.emit("enemy_explosion", epos, Vector2.ZERO, 110.0)
						for other: Dictionary in s.enemies.duplicate():
							if float(other.hp) <= 0.0 or int(other.id) == eid: continue
							if epos.distance_to(Vector2(other.pos)) <= 110.0 + float(other.radius):
								s.Effects.hit(s, "perk_valkyrie_20b", other, bdmg, true, false, "blast")
					_apply_mark(enemy, true)
		if float(axe.life) <= 0.0:
			thrown_axes.remove_at(i)

	# Clean up dead enemy marks & tick orbiting axes
	var alive_ids := {}
	for e: Dictionary in s.enemies:
		if float(e.hp) > 0.0: alive_ids[int(e.id)] = e
	for k: Variant in enemy_marks.keys().duplicate():
		if not alive_ids.has(int(k)): enemy_marks.erase(k)

	_orbit_tick -= dt * orbit_mult
	if _orbit_tick <= 0.0:
		_orbit_tick += ORBIT_TICK
		var atk := float(s.attack_damage()) * (1.30 if frenzy else 1.0) * (1.0 + float(s.meta_trait("ult_power")))
		# Player orbiting axes
		if player_axes > 0:
			var p := Vector2(s.player)
			for idx in player_axes:
				var ang := _orbit_angle + TAU * float(idx) / float(player_axes)
				var ax_pos := p + Vector2.from_angle(ang) * PLAYER_ORBIT_R
				for e: Dictionary in s.enemies.duplicate():
					if float(e.hp) <= 0.0: continue
					if ax_pos.distance_to(Vector2(e.pos)) <= float(e.radius) + 20.0:
						s.Effects.hit(s, "main", e, atk * PLAYER_AXE_DMG, true, false, "")
		# Enemy-marked orbiting axes
		var mark_mult := 1.0 + float(s.meta_trait("mech_mark_dmg"))
		for eid_v: Variant in enemy_marks.keys().duplicate():
			var eid := int(eid_v)
			if not alive_ids.has(eid): continue
			var target_e: Dictionary = alive_ids[eid]
			if float(target_e.hp) <= 0.0: continue
			var cnt := int(enemy_marks.get(eid, 0))
			if cnt <= 0: continue
			s.Effects.hit(s, "main", target_e, atk * ENEMY_AXE_DMG * mark_mult * float(cnt), true, false, "")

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
	player_axes = MAX_PLAYER_AXES
	for eid_v: Variant in enemy_marks.keys():
		if int(enemy_marks[eid_v]) > 0:
			enemy_marks[eid_v] = MAX_ENEMY_MARKS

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
	return ULT_TIME + float(s.meta_trait("ult_dur"))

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
	# Player orbiting axes
	for i in player_axes:
		var ang := _orbit_angle + TAU * float(i) / float(maxi(1, player_axes))
		_draw_axe(canvas, p + Vector2.from_angle(ang) * PLAYER_ORBIT_R, ang + PI * 0.5, 1.05, axe_col)
	# Enemy-marked orbiting axes
	for e: Dictionary in s.enemies:
		if float(e.hp) <= 0.0: continue
		var cnt := int(enemy_marks.get(int(e.id), 0))
		if cnt <= 0: continue
		var ep := Vector2(e.pos)
		var er := float(e.radius) + ENEMY_ORBIT_R * 0.55
		for k in cnt:
			var ang := -_orbit_angle * 1.35 + TAU * float(k) / float(cnt)
			_draw_axe(canvas, ep + Vector2.from_angle(ang) * er, ang - PI * 0.5, 0.8, Color("ff5c77"))
	# Thrown axes
	for t: Dictionary in thrown_axes:
		_draw_axe(canvas, Vector2(t.pos), float(t.spin), 1.35, Color("ffe885"))
