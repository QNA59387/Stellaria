extends "res://scripts/ships/ship_module.gd"
## 루멘 (continuous beam, 화염 attribute, coins; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11). No bullets: a beam on the target
## (the aim target when it is in reach, else the nearest within BEAM_RANGE), a hit every TICK s, ramping from +0% to +RAMP_MAX over
## RAMP_TIME s on the same target; a new target starts the ramp again. On-hit card effects fire every PROC_EVERY ticks.
##   Trait 과열: OVERHEAT s at full ramp sets the target burning for BURN s.
##   Start upgrades: 분광 (three beams on three targets, 45% each, ramp twice as fast; with fewer than three enemies in reach the
##     beams double up on the same ones -- one enemy takes all three, 2026-12-13 user); 집속 렌즈 (ramp up to +250%, a new target
##     keeps half the ramp, at full ramp +3% of the target's maximum health a second, bosses 0.5%); 연쇄 점화 (a kill passes the beam
##     to the nearest enemy with its ramp and the overkill, a full-ramp kill bursts r 80 for 100%).
##   Ultimate 태양 렌즈 ULT_TIME s: a thick beam to the edge of the field that pierces everything, full ramp, turning toward the
##     crowd; the ultimate charges 30% faster than the fastest other ship (Ultimates.charge_rate).
##   Perks: 광선 분기 (the beam forks from its target to the nearest other enemy for 50%), 반사 렌즈 (reach +40%, the beam goes on
##     past its target, bends once at the wall and hurts what is on that line for 50%), 초신성 (at full ramp the target bursts every
##     1 s, r 90 for 150%), 일식 (a fatal hit is held off: 3 s invulnerable with the beam doubled, then back at 40% health; 120 s).
##   Shot-count cards add beams on more targets at 50%; bullet-only cards are not offered (EXCLUDED).

const BEAM_RANGE := 420.0
const TICK := 0.1
const BEAM_DPS := 1.6 # x attack per second before the ramp
const RAMP_TIME := 1.5
const RAMP_MAX := 1.5
const PROC_EVERY := 4
const OVERHEAT := 1.0
const BURN := 3.0

const PRISM_BEAMS := 3
const PRISM_SHARE := 0.45
const EXTRA_SHARE := 0.5
const FOCUS_RAMP := 2.5
const FOCUS_KEEP := 0.5
const FOCUS_HP := 0.03
const FOCUS_HP_BOSS := 0.005
const CHAIN_RADIUS := 80.0
const CHAIN_DAMAGE := 1.0

const ULT_TIME := 5.0
const ULT_WIDTH := 44.0
const ULT_SHARE := 1.5
const ULT_TURN := 1.6 # rad/s toward the crowd

const BRANCH_SHARE := 0.5
const BRANCH_REACH := 220.0
const MIRROR_REACH := 1.4
const MIRROR_SHARE := 0.5
const NOVA_EVERY := 1.0
const NOVA_RADIUS := 90.0
const NOVA_DAMAGE := 1.5
const ECLIPSE_TIME := 3.0
const ECLIPSE_HEALTH := 0.4
const ECLIPSE_RECHARGE := 120.0

const SAT_COUNT := 2
const SAT_ORBIT := 58.0
const SAT_MAX_POWER := 1.0
const SAT_MIN_POWER := 0.25
const COLLAPSE_RAMP_TIME := 1.0
const COLLAPSE_SHARE := 0.05
const COLLAPSE_BOSS_SHARE := 0.01
const COLLAPSE_BURN := 1.0

const EXCLUDED := ["velocity", "homing", "pierce", "rebound", "knockback", "bullet_size", "double_tap"]

var slots: Array = [] # one per beam: {target_id, ramp_time, full_time, nova_time, tick, ticks, to}
var sat_targets: Array[Vector2] = [Vector2.INF, Vector2.INF]
var _sat_tick := 0.0
var ult_time := 0.0
var ult_dir := Vector2.UP
var ult_tick := 0.0
var eclipse_time := 0.0
var eclipse_ready_at := 0.0
var _fired_at := -1.0 # the last tick the beam was on (it goes out when the ship stops shooting)
var _branch_to := Vector2.INF
var _mirror_line: Array = [] # [from, to] of the bent part, for drawing

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func reach() -> float:
	return BEAM_RANGE * (MIRROR_REACH if _perk("perk_lumen_mirror") else 1.0) * (1.18 if s.meta_trait("mech_1") > 0.0 else 1.0)

func ramp_max() -> float:
	var base: float = FOCUS_RAMP if _upgrade("su_lumen_focus") else RAMP_MAX
	return base + float(s.meta_trait("mech_3"))

func ramp_time() -> float:
	var base := COLLAPSE_RAMP_TIME if _upgrade("su_lumen_collapse") else RAMP_TIME
	return base * (0.75 if s.meta_trait("mech_2") > 0.0 else 1.0)

func sat_power_scale() -> float:
	var u := 0.0
	if not slots.is_empty():
		u = clampf(ramp_of(slots[0]) / maxf(0.001, ramp_max()), 0.0, 1.0)
	return lerpf(SAT_MAX_POWER, SAT_MIN_POWER, u)

func sat_position(index: int) -> Vector2:
	return Vector2(s.player) + Vector2.from_angle(float(s.elapsed) * 2.0 + float(index) * PI) * SAT_ORBIT

func muzzle() -> Vector2:
	return Vector2(s.player) + Vector2(s.aim) * 20.0

## How many beams: one, three with 분광; shot-count cards add one each (at EXTRA_SHARE).
func beam_count() -> int:
	return (PRISM_BEAMS if _upgrade("su_lumen_prism") else 1) + mini(4, int(s.stat("shots"))) + (2 if s.active_buffs.has("triple") else 0) # 다중 사격 pickup

func _share(index: int) -> float:
	var prism := PRISM_BEAMS if _upgrade("su_lumen_prism") else 1
	if index < prism: return PRISM_SHARE if prism > 1 else 1.0
	return EXTRA_SHARE

func _targets(primary: Dictionary, count: int) -> Array:
	var from := muzzle()
	var r := reach()
	var picked: Array = []
	if not primary.is_empty() and int(primary.get("id", 0)) != 0 and from.distance_to(primary.pos) <= r + float(primary.get("radius", 0.0)):
		picked.append(primary)
	var rest: Array = []
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		if picked.has(enemy) or from.distance_to(enemy.pos) > r + float(enemy.radius): continue
		rest.append(enemy)
	rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a.pos) < from.distance_squared_to(b.pos))
	for enemy: Dictionary in rest:
		if picked.size() >= count: break
		picked.append(enemy)
	return picked

## 분광 (2026-12-13 user: "같은 적에게 적용될 수도 있게"): with fewer enemies in reach than its three beams, the spare beams go to the
## enemies already lit, in turn (one enemy: all three on it, 3 x 45%; two: 2 + 1). Each beam keeps its own ramp. Card beams past the
## three still want an enemy of their own.
func _shared(foes: Array) -> Array:
	if not _upgrade("su_lumen_prism") or foes.is_empty() or foes.size() >= PRISM_BEAMS: return foes
	var out: Array = []
	for index in PRISM_BEAMS: out.append(foes[index % foes.size()])
	return out

# --- the beam -----------------------------------------------------------------------------------------------
func fire(target: Dictionary, dt: float) -> void:
	_fired_at = float(s.elapsed)
	if ult_time > 0.0: return # 태양 렌즈 takes over
	var count := beam_count()
	var foes := _shared(_targets(target, count))
	while slots.size() < count: slots.append({"target_id": 0, "ramp_time": 0.0, "full_time": 0.0, "nova_time": 0.0, "tick": 0.0, "ticks": 0, "to": Vector2.INF})
	while slots.size() > count: slots.pop_back()
	_branch_to = Vector2.INF
	_mirror_line = []
	for index in count:
		var slot: Dictionary = slots[index]
		if index >= foes.size():
			slot.to = Vector2.INF
			_lose(slot)
			continue
		var enemy: Dictionary = foes[index]
		if int(slot.target_id) != int(enemy.id): _retarget(slot, int(enemy.id))
		slot.to = Vector2(enemy.pos)
		var speed := 2.0 if _upgrade("su_lumen_prism") else 1.0
		slot.ramp_time = float(slot.ramp_time) + dt * speed
		var ramp := ramp_of(slot)
		if ramp >= ramp_max() - 0.0001: slot.full_time = float(slot.full_time) + dt
		else: slot.full_time = 0.0
		slot.tick = float(slot.tick) - dt
		if float(slot.tick) > 0.0: continue
		slot.tick = float(slot.tick) + TICK
		slot.ticks = int(slot.ticks) + 1
		_strike(slot, enemy, ramp, _share(index), index == 0)
	if _upgrade("su_lumen_mirror"):
		_step_satellites(target, dt)

func _step_satellites(primary: Dictionary, dt: float) -> void:
	var foes := _targets(primary, SAT_COUNT)
	if foes.is_empty():
		sat_targets = [Vector2.INF, Vector2.INF]
		return
	for k in SAT_COUNT:
		var t: Dictionary = foes[k % foes.size()] # can attack the same target as main beam
		sat_targets[k] = Vector2(t.pos)
	_sat_tick -= dt
	if _sat_tick > 0.0: return
	_sat_tick += TICK
	var scale := sat_power_scale()
	var dmg: float = float(s.attack_damage()) * BEAM_DPS * TICK * scale * 0.5 * (1.0 + 0.35 * float(s.stat("plasma")))
	if eclipse_time > 0.0: dmg *= 2.0
	for k in SAT_COUNT:
		var enemy: Dictionary = foes[k % foes.size()]
		if enemy.hp <= 0: continue
		if int(enemy.id) < 0: s.BossSpecial.hit_core(s, enemy, dmg)
		else: s.Effects.hit(s, "su_lumen_mirror", enemy, dmg, true, true, "")

func ramp_of(slot: Dictionary) -> float:
	return minf(ramp_max(), ramp_max() * float(slot.ramp_time) / ramp_time())

func _retarget(slot: Dictionary, id: int) -> void:
	slot.target_id = id
	# 집속 렌즈 keeps half of the ramp on a new target.
	slot.ramp_time = float(slot.ramp_time) * FOCUS_KEEP if _upgrade("su_lumen_focus") else 0.0
	slot.full_time = 0.0
	slot.nova_time = 0.0

func _lose(slot: Dictionary) -> void:
	slot.target_id = 0
	slot.ramp_time = float(slot.ramp_time) * FOCUS_KEEP if _upgrade("su_lumen_focus") else 0.0
	slot.full_time = 0.0

## One tick of a beam on `enemy`.
func _strike(slot: Dictionary, enemy: Dictionary, ramp: float, share: float, main: bool) -> void:
	var amount: float = s.attack_damage() * BEAM_DPS * TICK * (1.0 + ramp) * share * (1.0 + 0.35 * s.stat("plasma"))
	if eclipse_time > 0.0: amount *= 2.0
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + s.stat("crit"))
	if crit: amount *= 2.0 + 0.01 * s.stat("crit_dmg")
	var full := ramp >= ramp_max() - 0.0001
	# 집속 렌즈: at full ramp, a share of the target's maximum health on top.
	if full and _upgrade("su_lumen_focus"):
		amount += float(enemy.max_hp) * (FOCUS_HP_BOSS if int(enemy.kind) in [13, 14] else FOCUS_HP) * TICK
	var hp_before := float(enemy.hp)
	if int(enemy.id) < 0: s.BossSpecial.hit_core(s, enemy, amount)
	elif int(slot.ticks) % PROC_EVERY == 0:
		# Every PROC_EVERY ticks the hit goes through Effects.impact, so on-hit cards fire at a sane rate.
		s.Effects.impact(s, shot({"pos": Vector2(enemy.pos), "velocity": muzzle().direction_to(enemy.pos) * 300.0, "damage": amount, "radius": 4.0,
			"hit": {}, "pierce": 0, "age": 0.0, "crit": crit, "src": "main"}), enemy)
		if main: s.Hack.on_attack(s, enemy) # one attack for the hack (its duration, the 해킹 card's count)
	else:
		s.Effects.hit(s, "main", enemy, amount, true, true, "crit" if crit else "")
	# 과열: OVERHEAT s at full ramp sets it burning.
	if float(slot.full_time) >= OVERHEAT: ignite(enemy, BURN)
	if main and full: _main_extras(slot, enemy, amount)
	if enemy.hp <= 0 and hp_before > 0: _killed(slot, enemy, amount - hp_before, full)

func _main_extras(slot: Dictionary, enemy: Dictionary, amount: float) -> void:
	# 초신성: at full ramp the target bursts every NOVA_EVERY s.
	if _perk("perk_lumen_nova"):
		slot.nova_time = float(slot.nova_time) + TICK
		if float(slot.nova_time) >= NOVA_EVERY:
			slot.nova_time = 0.0
			_burst(Vector2(enemy.pos), NOVA_RADIUS, s.attack_damage() * NOVA_DAMAGE, "perk_lumen_nova")
	# 광선 분기: a fork to the nearest other enemy.
	if _perk("perk_lumen_branch"):
		var other: Dictionary = {}
		var best := BRANCH_REACH
		for candidate: Dictionary in s.enemies:
			if candidate.hp <= 0 or candidate == enemy or bool(candidate.get("untargetable", false)) or s.Hack.is_hacked(candidate): continue
			var d: float = Vector2(enemy.pos).distance_to(candidate.pos)
			if d < best:
				best = d
				other = candidate
		if not other.is_empty():
			_branch_to = Vector2(other.pos)
			s.Effects.hit(s, "perk_lumen_branch", other, amount * BRANCH_SHARE, true, true, "")
	# 반사 렌즈: the beam goes on past its target and bends once at the wall.
	if _perk("perk_lumen_mirror"):
		var from := muzzle()
		var heading: Vector2 = from.direction_to(enemy.pos)
		var field: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
		var exit: Array = s.Synergy.ray_exit(field, from, heading)
		var corner: Vector2 = from + heading * float(exit[0])
		var bent := heading
		if bool(exit[1]): bent.x = -bent.x
		else: bent.y = -bent.y
		var end: Vector2 = corner + bent * float(s.Synergy.ray_exit(field, corner, bent)[0])
		_mirror_line = [corner, end]
		for other: Dictionary in s.enemies:
			if other.hp <= 0 or other == enemy or bool(other.get("untargetable", false)): continue
			if Geometry2D.get_closest_point_to_segment(other.pos, corner, end).distance_to(other.pos) < float(other.radius) + 6.0:
				s.Effects.hit(s, "perk_lumen_mirror", other, amount * MIRROR_SHARE, true, true, "")

## The beam's target died on this tick.
func _killed(slot: Dictionary, enemy: Dictionary, overkill: float, full: bool) -> void:
	if _upgrade("su_lumen_collapse") and full:
		for other: Dictionary in s.enemies.duplicate():
			if other.hp <= 0 or other == enemy or bool(other.get("untargetable", false)) or s.Hack.is_hacked(other): continue
			if not s.field.has_point(other.pos): continue
			var boss := int(other.kind) in [13, 14, 24, 26]
			var share := COLLAPSE_BOSS_SHARE if boss else COLLAPSE_SHARE
			s.Effects.hit(s, "su_lumen_collapse", other, float(other.max_hp) * share, false, true, "blast")
			if other.hp > 0: ignite(other, COLLAPSE_BURN)
		s.effect.emit("ultimate", Vector2(enemy.pos), Vector2.ZERO, 600.0)
	if not _upgrade("su_lumen_chain"): return
	# 연쇄 점화: the beam jumps to the nearest enemy with its ramp; the overkill goes with it; a full-ramp kill bursts.
	if full: _burst(Vector2(enemy.pos), CHAIN_RADIUS, s.attack_damage() * CHAIN_DAMAGE, "su_lumen_chain")
	var next: Dictionary = {}
	var best := INF
	for candidate: Dictionary in s.enemies:
		if candidate.hp <= 0 or bool(candidate.get("untargetable", false)) or s.Hack.is_hacked(candidate): continue
		var d: float = Vector2(enemy.pos).distance_squared_to(candidate.pos)
		if d < best:
			best = d
			next = candidate
	if next.is_empty(): return
	slot.target_id = int(next.id) # the ramp stays
	if overkill > 0.0: s.Effects.hit(s, "su_lumen_chain", next, overkill, true, true, "")

## Sets `enemy` burning for at least `seconds` (the burn tick reads `burn`, the card share, which a beam alone never set).
func ignite(enemy: Dictionary, seconds: float) -> void:
	if enemy.hp <= 0 or bool(enemy.get("untargetable", false)): return
	if not enemy.has("burn"): enemy.burn = 0.0
	enemy.burn_time = maxf(float(enemy.get("burn_time", 0.0)), seconds)

func _burst(at: Vector2, radius: float, amount: float, source: String) -> void:
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and not bool(enemy.get("untargetable", false)) and Vector2(enemy.pos).distance_to(at) < radius + float(enemy.radius):
			s.Effects.hit(s, source, enemy, amount, true, true, "blast")
	s.effect.emit("blast", at, Vector2.ZERO, radius)

# --- 태양 렌즈 -----------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	ult_time = ULT_TIME + s.meta_trait("ult_dur")
	ult_dir = Vector2(s.aim)
	ult_tick = 0.0

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	# It turns toward the crowd: the middle of the enemies in front, weighted by closeness.
	var pull := Vector2.ZERO
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var offset: Vector2 = Vector2(enemy.pos) - Vector2(s.player)
		pull += offset.normalized() / maxf(80.0, offset.length())
	if pull.length_squared() > 0.0:
		var wanted := pull.angle()
		ult_dir = Vector2.from_angle(rotate_toward(ult_dir.angle(), wanted, ULT_TURN * dt))
	ult_tick -= dt
	if ult_tick > 0.0: return
	ult_tick += TICK
	var from := muzzle()
	var to := ult_end()
	var amount: float = s.attack_damage() * BEAM_DPS * TICK * (1.0 + ramp_max()) * ULT_SHARE * (1.0 + 0.35 * s.stat("plasma")) * (1.0 + s.meta_trait("ult_power"))
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)): continue
		if Geometry2D.get_closest_point_to_segment(enemy.pos, from, to).distance_to(enemy.pos) > float(enemy.radius) + ULT_WIDTH * 0.5: continue
		if int(enemy.id) < 0: s.BossSpecial.hit_core(s, enemy, amount)
		else:
			s.Effects.hit(s, "ult", enemy, amount, true, true, "")
			ignite(enemy, BURN)

func ult_end() -> Vector2:
	var field: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
	return muzzle() + ult_dir * float(s.Synergy.ray_exit(field, muzzle(), ult_dir)[0])

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ULT_TIME

# --- 일식 -----------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	if eclipse_time > 0.0:
		eclipse_time = maxf(0.0, eclipse_time - dt)
		if eclipse_time <= 0.0 and not s.dying and not s.over:
			s.hp = maxf(float(s.hp), float(s.max_hp) * ECLIPSE_HEALTH) # health healed meanwhile stays
			s._revived()
	if float(s.elapsed) - _fired_at > 0.05:
		for slot: Dictionary in slots: _lose(slot); slot.to = Vector2.INF
		sat_targets = [Vector2.INF, Vector2.INF]

func save_from_death() -> bool:
	if not _perk("perk_lumen_eclipse") or float(s.elapsed) < eclipse_ready_at or eclipse_time > 0.0: return false
	eclipse_ready_at = float(s.elapsed) + ECLIPSE_RECHARGE
	eclipse_time = ECLIPSE_TIME
	s.hp = 1.0
	s.invincible = maxf(float(s.invincible), ECLIPSE_TIME + 0.05)
	s.effect.emit("revive_burst", s.player, Vector2.ZERO, 200.0)
	return true

# --- drawing ----------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	var from := muzzle()
	var flicker := 0.8 + 0.2 * sin(float(Time.get_ticks_msec()) * 0.04)
	if ult_time > 0.0:
		var to := ult_end()
		canvas.draw_line(from, to, Color(1.0, 0.55, 0.15, 0.35), ULT_WIDTH * 1.6, false)
		canvas.draw_line(from, to, Color(1.0, 0.8, 0.35, 0.8), ULT_WIDTH, false)
		canvas.draw_line(from, to, Color(1.0, 1.0, 0.9, 0.95 * flicker), ULT_WIDTH * 0.35, false)
		glows.append([from, 60.0, Color(1.0, 0.7, 0.3, 0.6)])
		return
	var lit := {} # target id -> beams drawn on it so far (분광's doubled beams fan out a little at the muzzle)
	var side := Vector2(s.aim).orthogonal()
	for slot: Dictionary in slots:
		var to := Vector2(slot.to)
		if to == Vector2.INF: continue
		var shared := int(lit.get(int(slot.target_id), 0))
		lit[int(slot.target_id)] = shared + 1
		var start: Vector2 = from + side * (float((shared + 1) / 2) * 7.0 * (1.0 if shared % 2 == 1 else -1.0))
		var heat: float = clampf(ramp_of(slot) / ramp_max(), 0.0, 1.0)
		var tone := Color(1.0, 0.45, 0.12).lerp(Color(1.0, 0.95, 0.75), heat)
		var width := 3.0 + 5.0 * heat
		canvas.draw_line(start, to, Color(tone, 0.25), width * 2.4, false)
		canvas.draw_line(start, to, Color(tone, 0.9), width, false)
		canvas.draw_line(start, to, Color(1, 1, 1, 0.85 * flicker), maxf(1.2, width * 0.3), false)
		canvas.draw_circle(to, 4.0 + 4.0 * heat, Color(1.0, 0.85, 0.5, 0.85))
		glows.append([to, 18.0 + 16.0 * heat, Color(1.0, 0.6, 0.2, 0.5)])
	if _branch_to != Vector2.INF and not slots.is_empty() and Vector2(slots[0].to) != Vector2.INF:
		canvas.draw_line(slots[0].to, _branch_to, Color(1.0, 0.7, 0.3, 0.75), 2.5, false)
	if _mirror_line.size() == 2:
		canvas.draw_line(_mirror_line[0], _mirror_line[1], Color(1.0, 0.6, 0.25, 0.4), 3.0, false)
	if _upgrade("su_lumen_mirror"):
		for k in SAT_COUNT:
			var sp := sat_position(k)
			canvas.draw_circle(sp, 5.5, Color(1.0, 0.85, 0.45, 0.9))
			if sat_targets[k] != Vector2.INF:
				canvas.draw_line(sp, sat_targets[k], Color(1.0, 0.78, 0.32, 0.7), 2.5, true)
			glows.append([sp, 14.0, Color(1.0, 0.75, 0.3, 0.4)])
	glows.append([from, 14.0, Color(1.0, 0.6, 0.2, 0.5)])
