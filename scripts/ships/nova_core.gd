extends "res://scripts/ships/ship_module.gd"
## 노바 코어 (Grid #3 exclusive unlock & level-up ship, 무속성):
## - Primary Weapon: Hold LMB to charge a penetrating plasma laser (or smart Auto-Fire).
##   • Beam width, hitbox radius, and damage scale continuously with charge (0.12..1.0).
##   • Attack speed directly accelerates charging.
##   • Full charge (100%) intercepts and vaporizes enemy projectiles along the laser corridor!
##   • Smart Auto-Fire judges target HP: usually charges to 100%, or releases early (>= 45%) if a partial shot cleanly one-shots a lone weak enemy.
## - Passive Trait (정지 과충전): Standing still ramps up attack/charge speed up to +45%.
## - Ultimate (붕괴 영역):
##   • Boundary shrinks from screen edges to ship over 3.0s (slow -> sharply accelerating).
##   • Enemies outside take 1% max HP tick at inverse-distance interval (10m -> 0.1s, 1m -> 1.0s) and steer inward toward the safe zone.
##   • After 3.0s, 1.0s dramatic blackout -> catastrophic screen-wide supernova explosion!
##   • High-Risk Penalty: Dash is BLOCKED during ultimate, and taking ANY hit cancels the ultimate immediately!

const CHARGE_TIME := 1.15
const MIN_RELEASE := 0.12
const MIN_WIDTH := 7.0
const MAX_WIDTH := 38.0
const MIN_DMG_MULT := 0.62
const MAX_DMG_MULT := 4.15
const BEAM_REACH := 1150.0
const STILL_RAMP := 2.4
const STILL_MAX_BONUS := 0.45

const ULT_SHRINK_TIME := 5.0
const ULT_BLACKOUT_TIME := 1.0
const ULT_START_RADIUS := 660.0
const ULT_PX_PER_METER := 40.0
const ULT_OUTSIDE_PCT := 0.01
const ULT_NUKE_ATK := 24.0
const ULT_NUKE_HP_PCT := 0.35
const ULT_NUKE_BOSS_PCT := 0.10
const REVIVE_RECHARGE := 120.0
const REVIVE_HEALTH := 0.5
const REVIVE_RADIUS := 300.0
const REVIVE_DAMAGE := 3.5

const EXCLUDED := ["velocity", "homing", "rebound", "double_tap", "pierce"]
const KIT := {"excluded_effects": EXCLUDED}

var charge := 0.0
var _was_holding := false
var _last_dir := Vector2.UP
var _still_time := 0.0
var _intercept_boost := 0.0
var _revive_ready_at := -999.0
var _revive_due := false
var beams: Array[Dictionary] = [] # [{from, to, width, life, max_life, full}]

# Ultimate state: 0 = idle, 1 = shrinking (3.0s or 1.5s), 2 = blackout (1.0s)
var ult_phase := 0
var ult_timer := 0.0
var ult_radius := ULT_START_RADIUS
var ult_flash := 0.0
var _ult_hit_shield := 0
var _ult_tick_map: Dictionary = {} # enemy_id -> cooldown

func _su(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _is_still() -> bool:
	return Vector2(s.velocity).length() < 18.0 and float(s.dash_time) <= 0.0

func _max_charge() -> float:
	if _su("su_nova_core_overcharge"): return 1.50
	if _su("su_nova_core_still") and _is_still(): return 1.25
	return 1.0

func _ult_shrink_time() -> float:
	return 2.5 if _su("su_nova_core_collapse") else ULT_SHRINK_TIME

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func has_ultimate() -> bool:
	return true

func block_dash() -> bool:
	return ult_phase > 0 and not _su("su_nova_core_collapse")

func on_damage_taken_scale() -> float:
	if _su("su_nova_core_still") and _is_still():
		return 0.70
	return 1.0

func on_player_hit(_amount: float) -> void:
	if ult_phase > 0:
		if _ult_hit_shield > 0:
			_ult_hit_shield -= 1
			s.feedback.emit("phase", s.player)
			return
		ult_phase = 0
		ult_timer = 0.0
		_ult_tick_map.clear()
		s.feedback.emit("ult_cancel", s.player)

func _still_bonus() -> float:
	var max_b := STILL_MAX_BONUS + float(s.meta_trait("mech_still"))
	var ratio := clampf(_still_time / STILL_RAMP, 0.0, 1.0)
	if _su("su_nova_core_still"):
		ratio = maxf(0.50, ratio)
	return 1.0 + max_b * ratio

func rate_factor() -> float:
	return _still_bonus()

func _charge_rate() -> float:
	var rate_s: float = float(s.rate_scale()) * _still_bonus() * float(s.Synergy.crisis_rate(s))
	rate_s *= 1.0 + float(s.meta_trait("mech_charge"))
	if _su("su_nova_core_fast"): rate_s *= 1.35
	if _intercept_boost > 0.0: rate_s *= 1.25
	return maxf(0.25, rate_s) / CHARGE_TIME

func _estimated_damage(u: float) -> float:
	var min_m := 1.00 if _su("su_nova_core_fast") else MIN_DMG_MULT
	var base_u := clampf(u, 0.0, 1.0)
	var mult := lerpf(min_m, MAX_DMG_MULT, base_u)
	if u > 1.0:
		# Smooth overcharge scaling: 1.0 -> 1.50 grants up to +55% final damage (1.25 -> +27.5%)
		var oc := clampf((u - 1.0) / 0.50, 0.0, 1.0)
		mult *= 1.0 + 0.55 * oc
	return float(s.attack_damage()) * mult * (1.0 + 0.30 * float(s.stat("plasma"))) * float(s.Synergy.gravity_charge_scale(s))

func fire_state(firing: bool, target: Dictionary, mouse: Vector2, dt: float) -> void:
	var dir := Vector2(s.aim)
	if not target.is_empty():
		var d := Vector2(s.player).direction_to(Vector2(target.pos))
		if d.length_squared() > 0.001: dir = d
	elif Vector2(s.player).distance_to(mouse) > 8.0:
		dir = Vector2(s.player).direction_to(mouse)
	if dir.length_squared() > 0.001:
		_last_dir = dir.normalized()
		s.aim = _last_dir

	var auto_mode := String(s.fire_mode) != "manual"
	var cap := _max_charge()
	if firing and (not auto_mode or not target.is_empty()):
		charge = minf(cap, charge + _charge_rate() * dt)
		_was_holding = true
		if auto_mode and not target.is_empty():
			# Smart Auto-Fire: usually charges to max cap, releases early (>= 0.45) if target is low HP & few enemies
			var release_now := charge >= cap - 0.001
			if not release_now and charge >= 0.45:
				var hp_t := float(target.get("hp", 999999.0))
				var is_boss := int(target.get("kind", 0)) in [13, 14, 26]
				if not is_boss and hp_t <= _estimated_damage(charge) * 0.92 and s.enemies.size() <= 4:
					release_now = true
			if release_now:
				_release_laser(_last_dir, charge)
				charge = 0.0
				_was_holding = false
	else:
		if _was_holding and charge >= MIN_RELEASE:
			_release_laser(_last_dir, charge)
		charge = maxf(0.0, charge - dt * 2.5) if not _was_holding else 0.0
		_was_holding = false

func _release_laser(dir: Vector2, u: float) -> void:
	var power := clampf(u, MIN_RELEASE, _max_charge())
	var full := power >= 0.985
	_fire_single_laser(dir, power, full, 1.0)
	# Tier 30 A perk (삼중 플라즈마): full charge fires 2 side beams at +/- 12 deg (55% dmg, intercepts bullets)
	if full and float(s.stat("perk_nova_core_30a")) > 0.0:
		for ang: float in [-0.21, 0.21]:
			_fire_single_laser(dir.rotated(ang), power, true, 0.55)
	s.event.emit("laser" if full else "shoot")
	if full: s.shake.emit(3.5, 0.14)

func _fire_single_laser(dir: Vector2, power: float, full: bool, share: float) -> void:
	var width_scale := (1.0 + float(s.meta_trait("mech_width"))) * float(s.Synergy.gravity_radius_scale(s))
	if full and _su("su_nova_core_intercept"): width_scale *= 1.20
	if power > 1.0:
		var oc := clampf((power - 1.0) / 0.50, 0.0, 1.0)
		width_scale *= 1.0 + 0.35 * oc
	var width := lerpf(MIN_WIDTH, MAX_WIDTH, clampf(power, 0.0, 1.0)) * width_scale * (0.72 if share < 1.0 else 1.0)
	var hit_r := width * 0.65
	var from := Vector2(s.player) + dir * 20.0
	var to := from + dir * BEAM_REACH
	var dmg_base := _estimated_damage(power) * share
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
	if crit: dmg_base *= 2.0 + 0.01 * float(s.stat("crit_dmg"))

	beams.append({"from": from, "to": to, "width": width, "life": 0.24 if full else 0.16, "max_life": 0.24 if full else 0.16, "full": full})

	# Full charge intercepts enemy bullets along the beam corridor!
	if full:
		var cleared := 0
		for i in range(s.hostile.size() - 1, -1, -1):
			var h: Dictionary = s.hostile[i]
			var hpos := Vector2(h.pos)
			if s.segment_hits(from, to, hpos, hit_r + float(h.get("radius", 6.0))):
				s.effect.emit("spark", hpos, Vector2.ZERO, 14.0)
				s.hostile.remove_at(i)
				cleared += 1
		if cleared > 0:
			s.feedback.emit("phase", from + dir * 60.0)
			if _su("su_nova_core_intercept"):
				s.add_ult(0.5 * float(cleared))
			# Tier 20 A perk (광자 방벽): +3 shield per intercepted shot + 3s charge speed boost
			if float(s.stat("perk_nova_core_20a")) > 0.0:
				var max_sh := float(s.stat("shield"))
				if max_sh > 0.0:
					s.shield = minf(max_sh, float(s.shield) + 3.0 * float(cleared))
				_intercept_boost = 3.0

	# Penetrating hit against every enemy & boss core on the line
	var hit_any := false
	for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
		if float(enemy.hp) <= 0.0: continue
		if not s.segment_hits(from, to, Vector2(enemy.pos), float(enemy.radius) + hit_r): continue
		hit_any = true
		var was_alive := float(enemy.hp) > 0.0
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, dmg_base)
		else:
			s.Effects.impact(s, shot({"pos": Vector2(enemy.pos), "velocity": dir * 500.0, "damage": dmg_base, "radius": hit_r,
				"hit": {}, "pierce": 99, "age": 0.0, "crit": crit, "src": "main"}), enemy)
			# Tier 20 B perk (항성 붕괴): full-charge kill triggers 115px supernova burst (140% atk)
			if full and was_alive and float(enemy.hp) <= 0.0 and float(s.stat("perk_nova_core_20b")) > 0.0:
				var epos := Vector2(enemy.pos)
				var bdmg := float(s.attack_damage()) * 1.40
				s.effect.emit("enemy_explosion", epos, Vector2.ZERO, 115.0)
				for other: Dictionary in s.enemies.duplicate():
					if float(other.hp) <= 0.0 or int(other.id) == int(enemy.id): continue
					if epos.distance_to(Vector2(other.pos)) <= 115.0 + float(other.radius):
						s.Effects.hit(s, "perk_nova_core_20b", other, bdmg, true, false, "blast")
	if hit_any and not s.enemies.is_empty():
		s.Hack.on_attack(s, s.enemies[0])

func step(dt: float) -> void:
	if _revive_due and not s.dying and not s.over:
		_revive_due = false
		s.hostile.clear()
		var rdmg := float(s.attack_damage()) * REVIVE_DAMAGE
		s.effect.emit("ultimate", s.player, Vector2.ZERO, REVIVE_RADIUS)
		for enemy: Dictionary in s.enemies.duplicate():
			if float(enemy.hp) <= 0.0: continue
			if Vector2(s.player).distance_to(Vector2(enemy.pos)) <= REVIVE_RADIUS + float(enemy.radius):
				s.Effects.hit(s, "perk_nova_core_30b", enemy, rdmg, true, true, "blast")
	_intercept_boost = maxf(0.0, _intercept_boost - dt)
	if _is_still():
		_still_time = minf(STILL_RAMP, _still_time + dt)
	else:
		# su_nova_core_still: decays smoothly over 2.0s instead of dropping immediately
		var decay := (STILL_RAMP / 2.0) if _su("su_nova_core_still") else 2.2
		_still_time = maxf(0.0, _still_time - dt * decay)
	for i in range(beams.size() - 1, -1, -1):
		beams[i].life = float(beams[i].life) - dt
		if float(beams[i].life) <= 0.0: beams.remove_at(i)
	ult_flash = maxf(0.0, ult_flash - dt * 2.0)

func save_from_death() -> bool:
	if float(s.stat("perk_nova_core_30b")) <= 0.0 or float(s.elapsed) < _revive_ready_at: return false
	_revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * REVIVE_HEALTH)
	s._revived()
	_revive_due = true
	return true

func ultimate() -> void:
	ult_phase = 1
	ult_timer = _ult_shrink_time()
	ult_radius = ULT_START_RADIUS
	_ult_hit_shield = 1 if _su("su_nova_core_collapse") else 0
	_ult_tick_map.clear()

func step_ultimate(dt: float) -> void:
	if ult_phase == 0: return
	if ult_phase == 1:
		ult_timer = maxf(0.0, ult_timer - dt)
		var prog := 1.0 - ult_timer / _ult_shrink_time()
		# Slowly at first, then sharply accelerating toward ship center (prog^2.2)
		ult_radius = lerpf(ULT_START_RADIUS, 26.0, pow(clampf(prog, 0.0, 1.0), 2.2))
		var center := Vector2(s.player)
		for enemy: Dictionary in s.enemies.duplicate():
			if float(enemy.hp) <= 0.0: continue
			var eid := int(enemy.id)
			var epos := Vector2(enemy.pos)
			var dist := center.distance_to(epos)
			if dist > ult_radius:
				var outside_px := dist - ult_radius
				var dist_m := maxf(1.0, outside_px / ULT_PX_PER_METER)
				var interval := clampf(1.0 / dist_m, 0.08, 1.0) # 10m -> 0.1s, 1m -> 1.0s
				var cd := float(_ult_tick_map.get(eid, 0.0)) - dt
				if cd <= 0.0:
					cd = interval
					var pct := 0.004 if int(enemy.kind) in [13, 14] else ULT_OUTSIDE_PCT
					var dmg := maxf(2.0, float(enemy.max_hp) * pct * (1.0 + float(s.meta_trait("mech_zone_tick"))))
					s.Effects.hit(s, "ult", enemy, dmg, true, false, "")
				_ult_tick_map[eid] = cd
				# Meteors outside actively try to move inward into the safe zone
				if int(enemy.kind) not in [13, 14]:
					var inward := epos.direction_to(center)
					enemy.pos = epos + inward * minf(outside_px, 145.0 * float(s.Synergy.gravity_pull_scale(s)) * dt)
		if ult_timer <= 0.0:
			ult_phase = 2
			ult_timer = ULT_BLACKOUT_TIME
			ult_radius = 22.0
			_ult_tick_map.clear()
	elif ult_phase == 2:
		ult_timer = maxf(0.0, ult_timer - dt)
		if ult_timer <= 0.0:
			_detonate_supernova()
			ult_phase = 0

func _detonate_supernova() -> void:
	ult_flash = 1.0
	s.shake.emit(14.0, 0.65)
	s.event.emit("ultimate")
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 900.0)
	s.hostile.clear()
	var atk := float(s.attack_damage())
	var upow := (1.0 + float(s.meta_trait("ult_power"))) * float(s.Synergy.gravity_charge_scale(s))
	for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
		if float(enemy.hp) <= 0.0: continue
		var is_boss := int(enemy.kind) in [13, 14]
		var dmg := (atk * ULT_NUKE_ATK + float(enemy.max_hp) * (ULT_NUKE_BOSS_PCT if is_boss else ULT_NUKE_HP_PCT)) * upow
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, dmg)
		else:
			s.Effects.hit(s, "ult", enemy, dmg, true, true, "crit")

func ult_left() -> float:
	if ult_phase == 1: return ult_timer + ULT_BLACKOUT_TIME
	if ult_phase == 2: return ult_timer
	return 0.0

func ult_total() -> float:
	return _ult_shrink_time() + ULT_BLACKOUT_TIME

func cancel_ultimate() -> bool:
	if ult_phase == 0: return false
	ult_phase = 0
	ult_timer = 0.0
	_ult_tick_map.clear()
	s.feedback.emit("ult_cancel", s.player)
	return true

func draw_ground(canvas: Node2D) -> void:
	if ult_phase == 1:
		var c := Vector2(s.player)
		canvas.draw_arc(c, ult_radius, 0.0, TAU, 72, Color(1.0, 0.45, 0.28, 0.85), 4.0, true)
		canvas.draw_arc(c, ult_radius + 8.0, 0.0, TAU, 72, Color(1.0, 0.82, 0.35, 0.35), 10.0, true)
	elif ult_phase == 2:
		# Dramatic blackout veil before supernova detonation
		var alpha := clampf(1.0 - ult_timer / ULT_BLACKOUT_TIME, 0.0, 1.0) * 0.72 + 0.15
		canvas.draw_rect(Rect2(s.field.position - Vector2(200, 200), s.field.size + Vector2(400, 400)), Color(0.01, 0.01, 0.03, alpha))
		canvas.draw_circle(Vector2(s.player), 28.0 + (1.0 - ult_timer) * 40.0, Color(1.0, 0.94, 0.72, 0.85))

func draw(canvas: Node2D, _glows: Array) -> void:
	var p := Vector2(s.player)
	# Charge aura around ship muzzle
	if charge > 0.02:
		var muzzle := p + _last_dir * 24.0
		var r := lerpf(4.0, 19.0, charge)
		var col := Color("ffe875") if charge >= 0.985 else Color("7ce8ff")
		canvas.draw_circle(muzzle, r * 1.45, Color(col, 0.25))
		canvas.draw_circle(muzzle, r, Color(col, 0.78))
		canvas.draw_circle(muzzle, r * 0.45, Color.WHITE)
		# Aim telegraph line
		canvas.draw_line(muzzle, muzzle + _last_dir * 420.0, Color(col, 0.22 + 0.35 * charge), 1.5 + charge * 2.5, true)
	# Fired plasma laser beams
	for b: Dictionary in beams:
		var u := clampf(float(b.life) / maxf(0.01, float(b.max_life)), 0.0, 1.0)
		var w := float(b.width) * (0.4 + 0.6 * u)
		var col := Color("ffdf6b") if bool(b.full) else Color("6be4ff")
		canvas.draw_line(Vector2(b.from), Vector2(b.to), Color(col, 0.28 * u), w * 1.9, true)
		canvas.draw_line(Vector2(b.from), Vector2(b.to), Color(col, 0.85 * u), w, true)
		canvas.draw_line(Vector2(b.from), Vector2(b.to), Color(1.0, 1.0, 1.0, 0.95 * u), w * 0.42, true)
	if ult_flash > 0.0:
		canvas.draw_rect(Rect2(s.field.position - Vector2(200, 200), s.field.size + Vector2(400, 400)), Color(1.0, 0.95, 0.82, ult_flash * 0.55))
