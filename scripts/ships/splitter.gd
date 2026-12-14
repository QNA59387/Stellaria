extends "res://scripts/ships/ship_module.gd"
## 스플리터's own perks, tiers 2 and 3 (user table 2026-12-11; numbers from docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md). The gun, its
## 분열 trait and its follow-up tap stay in RunState / ShipKits; this module adds the perks.
##   연쇄 번개탄: a main-gun shot's first hit leaps once as lightning to the nearest other enemy within LEAP_RANGE for LEAP_SHARE of
##     the shot (a full hit: the on-hit cards too); the shots of one tap fan over different neighbours.
##   과충전: 분열 comes every OVERCHARGE_EVERY-th pull instead of every 4th (삼중 분열 too: four a tap); that pull's shots do
##     OVERCHARGE_DAMAGE x, fly straight at the aim point without fanning and are 40% larger.
##   레일건: every tap fires one rail instead of its shots -- RAIL_SHARE x a shot for every shot it replaces, RAIL_SPEED x as fast,
##     through everything (the first RAIL_PROCS enemies take the on-hit cards).
##   비상 방전: a fatal hit is held off -- half health, the enemy shots within DISCHARGE_RADIUS gone, every enemy there takes
##     DISCHARGE_DAMAGE x the attack and is stunned STUN_TIME s (a boss: its attack is broken off and it is sealed); every 120 s.

const LEAP_RANGE := 240.0
const LEAP_SHARE := 0.70
const LEAP_MARK := 0.1

const OVERCHARGE_EVERY := 3
const OVERCHARGE_DAMAGE := 1.3
const OVERCHARGE_SIZE := 1.4

const RAIL_SHARE := 1.4
const RAIL_SPEED := 4.0
const RAIL_SPEED_MAX := 3000.0
const RAIL_RADIUS := 6.0
const RAIL_PROCS := 12

const DISCHARGE_RADIUS := 450.0
const DISCHARGE_DAMAGE := 6.0
const STUN_TIME := 2.0
const BOSS_SEAL := 2.0
const CLEAR_GAP := 60.0
const DISCHARGE_RECHARGE := 120.0
const DISCHARGE_HEALTH := 0.5

const RING_SHOTS := 20
const RING_ARC_DAMAGE := 0.75
const RING_ARC_STUN := 0.5
const RING_ARC_CD := 0.35
const SURGE_LIFE := 2.0
const SURGE_MAX_STACKS := 20
const SURGE_RATE_PER := 0.04
const SURGE_BOLT_PERIOD := 2.0
const SURGE_BOLT_TARGETS := 4
const SURGE_BOLT_DAMAGE := 2.20
const SURGE_BOLT_RANGE := 380.0

var charged := false # this pull is overcharged (set on its first tap, ShipKits.extra_shots)
var discharge_ready_at := 0.0
var discharge_due := false
var _before_shove := {} # enemy id -> its velocity before 비상 방전's revive shove (the stun keeps that; the throw is slid off)
var _leaps: Array = [] # [from, to, life] drawn a moment
var _muzzle := 0.0 # 과충전's flash at the nose, seconds left
var _ring_volley_fired := -1
var _rings: Array[Dictionary] = [] # [{bullets: Array[Dictionary], hit_cd: Dictionary}]
var _surge_stacks: Array[float] = []
var _surge_bolt_cd := 0.25
const MUZZLE_TIME := 0.2

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func rate_factor() -> float:
	if not _upgrade("su_splitter_surge") or _surge_stacks.is_empty(): return 1.0
	return 1.0 + SURGE_RATE_PER * float(_surge_stacks.size())

# --- the kit (P3-01: moved here from ShipKits / Ultimates / RunState, unchanged) ---------------------------------------------------
## extra_taps / full_taps / tap_gap: every pull is two taps, the follow-up tap a full one, 0.07 s apart. storm: 연쇄 폭풍 speeds the
## gun and the ship and every shot is a critical while it lasts. burst_cue: the 분열 pull has its own cue. double_pull: the previews
## and card values count two taps a pull.
const KIT := {"extra_taps": 1, "full_taps": 1, "tap_gap": 0.07, "storm": true, "burst_cue": true, "double_pull": true}

## 분열: three ordinary two-tap pulls, then one with four projectiles a tap (every 3rd with 과충전); 삼중 분열 makes every pull one
## more and drops the burst (과충전 with 삼중 분열: four a tap on its pull).
func extra_shots() -> int:
	s.volleys = int(s.volleys) + 1
	mark_pull(int(s.volleys)) # 과충전 marks its pull
	var base_count := 1 + int(s.stat("shots"))
	var every := int(burst_every())
	var burst_bonus := 3 + int(s.meta_trait("mech_1")) # Lv.15 다중 펄스: 4발 -> 5발 연발
	if s.StartUpgrades.active(s, "su_splitter_triple"):
		if every != 4 and int(s.volleys) % every == 0: return burst_bonus
		return maxi(0, int(s.StartUpgrades.find("su_splitter_triple").shots) - base_count)
	return burst_bonus if int(s.volleys) % every == 0 else 0

func charged_pull() -> bool:
	return charged

## 연쇄 폭풍.
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	s.ult_storm = s.Ultimates.STORM_TIME + s.meta_trait("ult_dur")
	s.ult_storm_tick = 0.0
	s.storm_kills = {}

func excluded(card: Dictionary) -> bool:
	# A rail pierces everything and flies straight.
	return _perk("perk_railgun") and String(card.get("effect", "")) in ["pierce", "homing"]

## 분열's pull: every 4th, every 3rd with 과충전 (ShipKits.extra_shots asks).
func burst_every() -> int:
	return OVERCHARGE_EVERY if _perk("perk_overcharge") else 4

## ShipKits.extra_shots marks every pull: overcharged or not (the follow-up taps keep it).
func mark_pull(volley: int) -> void:
	charged = _perk("perk_overcharge") and volley % OVERCHARGE_EVERY == 0
	if charged: _muzzle = MUZZLE_TIME # a white-green flash ring at the nose

# --- 과충전: the overcharged pull's shots --------------------------------------------------------------------------------------
func shaped(bullet: Dictionary) -> void:
	if not charged or bool(bullet.get("rail", false)): return
	bullet.damage = float(bullet.damage) * OVERCHARGE_DAMAGE
	bullet.radius = float(bullet.get("radius", 4.0)) * OVERCHARGE_SIZE
	bullet.charged = true
	bullet.style = "splitter_charged"
	# Straight at the aim point (no fan): the target, else along the aim.
	var target := _enemy(int(bullet.get("aim_id", s.target_id)))
	var from := Vector2(bullet.pos)
	var to: Vector2 = Vector2(target.pos) if not target.is_empty() else Vector2(s.player) + Vector2(s.aim) * 400.0
	if from.distance_to(to) > 48.0: bullet.velocity = from.direction_to(to) * Vector2(bullet.velocity).length()

# --- 연쇄 번개탄 --------------------------------------------------------------------------------------------------------------
func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if _upgrade("su_splitter_surge") and bool(bullet.get("crit", false)):
		var until := float(s.elapsed) + SURGE_LIFE
		if _surge_stacks.size() < SURGE_MAX_STACKS:
			_surge_stacks.append(until)
		else:
			_surge_stacks.sort()
			_surge_stacks[0] = until
	if not _perk("perk_chain_bolt") or bool(bullet.get("leapt", false)): return
	if bullet.has("src") or bool(bullet.get("drone", false)) or bullet.has("home_id"): return # the gun's own shots only
	bullet.leapt = true
	var target := _leap_target(bullet, enemy)
	if target.is_empty(): return
	target.leap_mark_until = float(s.elapsed) + LEAP_MARK
	# The leap counts as this shot's hit on that enemy, so a piercing shot flying on cannot hit it a second time; the pierce it
	# would use is given back.
	if bullet.has("hit"):
		bullet.hit[int(target.id)] = true
		bullet.pierce = int(bullet.get("pierce", 0)) + 1
	var leap := shot({"pos": Vector2(target.pos), "velocity": Vector2(enemy.pos).direction_to(target.pos) * 300.0, "damage": float(bullet.damage) * LEAP_SHARE,
		"radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": bool(bullet.get("crit", false)), "src": "perk_chain_bolt"})
	s.Effects.impact(s, leap, target)
	if _leaps.size() < 24: _leaps.append([Vector2(enemy.pos), Vector2(target.pos), 0.22])

func _leap_target(bullet: Dictionary, victim: Dictionary) -> Dictionary:
	var reach: float = float(s.Synergy.chain_reach(s, LEAP_RANGE))
	var hit: Dictionary = bullet.get("hit", {})
	var now := float(s.elapsed)
	var best: Dictionary = {}
	var best_d := INF
	var marked: Dictionary = {}
	var marked_d := INF
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or enemy == victim or hit.has(int(enemy.id)) or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		if not s.field.has_point(enemy.pos): continue
		var d: float = Vector2(victim.pos).distance_to(enemy.pos)
		if d > reach: continue
		if float(enemy.get("leap_mark_until", -1.0)) > now:
			if d < marked_d:
				marked_d = d
				marked = enemy
		elif d < best_d:
			best_d = d
			best = enemy
	return best if not best.is_empty() else marked

# --- 레일건 ----------------------------------------------------------------------------------------------------------------
## RunState._volley: every tap fires one rail carrying the damage of the shots it replaces.
func volley(target: Dictionary, factor: float, count: int) -> bool:
	if _upgrade("su_splitter_ring") and not _perk("perk_railgun") and int(s.volleys) % int(burst_every()) == 0 and _ring_volley_fired != int(s.volleys):
		_ring_volley_fired = int(s.volleys)
		_fire_ring_volley(factor)
		return true
	if not _perk("perk_railgun"): return false
	var kit: Dictionary = s.ShipKits.weapon("splitter")
	var barrel: int = mini(count, int(s.barrel_bonus_shots()))
	var units: float = float(count - barrel) + float(barrel) * float(s.barrel_damage_factor())
	var amount: float = float(s.attack_damage()) * factor * float(kit.damage) * float(s.ShipKits.attack_factor(s)) * units * RAIL_SHARE * (1.0 + 0.35 * s.stat("plasma"))
	if charged: amount *= OVERCHARGE_DAMAGE
	var crit: bool = float(s.ult_storm) > 0.0 or s.rng.randf() < minf(1.0, 0.05 + s.stat("crit"))
	if crit: amount *= 2.0 + 0.01 * s.stat("crit_dmg")
	var from: Vector2 = Vector2(s.player) + Vector2(s.aim) * 20.0
	var to: Vector2 = Vector2(target.get("pos", from + Vector2(s.aim) * 400.0))
	var heading: Vector2 = from.direction_to(to) if from.distance_to(to) > 48.0 else Vector2(s.aim)
	if heading == Vector2.ZERO: heading = Vector2.UP
	var speed := minf(RAIL_SPEED_MAX, 304.75 * float(s.velocity_scale()) * float(kit.speed) * RAIL_SPEED)
	var rail := shot({"pos": from, "velocity": heading * speed, "damage": amount, "radius": RAIL_RADIUS * float(s.bullet_size_factor()), "pierce": 1000000,
		"hit": {}, "age": 0.0, "drone": false, "crit": crit, "style": "splitter_rail", "rail": true, "proc_cap": RAIL_PROCS, "aim_id": int(target.get("id", 0))})
	s.bullets.append(rail)
	s.shots_fired = int(s.shots_fired) + 1
	s.event.emit("laser")
	return true

func _fire_ring_volley(factor: float) -> void:
	var kit: Dictionary = s.ShipKits.weapon("splitter")
	var base_amount: float = float(s.attack_damage()) * factor * float(kit.damage) * float(s.ShipKits.attack_factor(s))
	var base_angle := Vector2(s.aim).angle() if Vector2(s.aim).length_squared() > 0.0 else -PI * 0.5
	var ring_bullets: Array[Dictionary] = []
	for k in RING_SHOTS:
		var ang := base_angle + float(k) * TAU / float(RING_SHOTS)
		var dir := Vector2.from_angle(ang)
		var crit: bool = float(s.ult_storm) > 0.0 or s.rng.randf() < minf(1.0, 0.05 + float(s.stat("crit")))
		var dmg := base_amount * ((2.0 + 0.01 * float(s.stat("crit_dmg"))) if crit else 1.0)
		var before_n: int = s.bullets.size()
		s.fire_bullet(Vector2(s.player) + dir * 18.0, dir, dmg, 0, false, crit)
		if s.bullets.size() > before_n:
			var b: Dictionary = s.bullets[s.bullets.size() - 1]
			b.ring_arc = true
			ring_bullets.append(b)
	if not ring_bullets.is_empty():
		_rings.append({"bullets": ring_bullets, "hit_cd": {}})
	s.event.emit("splitter_burst")

# --- 비상 방전 --------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_discharge") or float(s.elapsed) < discharge_ready_at: return false
	discharge_ready_at = float(s.elapsed) + DISCHARGE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * DISCHARGE_HEALTH)
	_before_shove.clear()
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0: _before_shove[int(enemy.id)] = Vector2(enemy.get("velocity", Vector2.ZERO))
	s._revived() # the shove stays (P1-04: every revive pushes); the stunned meteors slide off on it while held (RunState stun_hold)
	discharge_due = true # the blast comes on the next tick (not inside hurt(), which runs inside the hazard, shot and body loops)
	return true

func step(_dt: float) -> void:
	if discharge_due and not s.dying and not s.over:
		discharge_due = false
		_discharge()
	_muzzle = maxf(0.0, _muzzle - _dt)
	for leap: Array in _leaps: leap[2] = float(leap[2]) - _dt
	if not _leaps.is_empty(): _leaps = _leaps.filter(func(leap: Array) -> bool: return float(leap[2]) > 0.0)
	if not _rings.is_empty(): _step_rings(_dt)
	if _upgrade("su_splitter_surge"): _step_surge(_dt)

func _step_rings(_dt: float) -> void:
	var now := float(s.elapsed)
	var live_set := {}
	for b: Dictionary in s.bullets: live_set[b] = true
	var arc_dmg: float = float(s.attack_damage()) * RING_ARC_DAMAGE
	for i in range(_rings.size() - 1, -1, -1):
		var ring: Dictionary = _rings[i]
		var rbullets: Array = ring.bullets
		var any_alive := false
		for b: Dictionary in rbullets:
			if live_set.has(b): any_alive = true; break
		if not any_alive:
			_rings.remove_at(i)
			continue
		var hit_cd: Dictionary = ring.hit_cd
		var n := rbullets.size()
		for k in n:
			var a: Dictionary = rbullets[k]
			var b: Dictionary = rbullets[(k + 1) % n]
			if not live_set.has(a) or not live_set.has(b): continue
			var pa := Vector2(a.pos)
			var pb := Vector2(b.pos)
			for enemy: Dictionary in s.enemies:
				if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
				var eid := int(enemy.id)
				if now < float(hit_cd.get(eid, -1.0)): continue
				if s.segment_hits(pa, pb, Vector2(enemy.pos), float(enemy.radius) + 6.0):
					hit_cd[eid] = now + RING_ARC_CD
					s.Effects.hit(s, "su_splitter_ring", enemy, arc_dmg, true, true, "shock")
					if int(enemy.kind) not in [13, 14, 26] and enemy.hp > 0:
						enemy.stun_time = maxf(float(enemy.get("stun_time", 0.0)), RING_ARC_STUN)

func _step_surge(dt: float) -> void:
	var now := float(s.elapsed)
	if not _surge_stacks.is_empty():
		var kept: Array[float] = []
		for t: float in _surge_stacks:
			if t > now: kept.append(t)
		_surge_stacks = kept
	if _surge_stacks.size() < SURGE_MAX_STACKS:
		_surge_bolt_cd = minf(_surge_bolt_cd, 0.25)
		return
	_surge_bolt_cd -= dt
	if _surge_bolt_cd > 0.0: return
	_surge_bolt_cd = SURGE_BOLT_PERIOD
	var near_list: Array = s.Effects.nearby(s, Vector2(s.player), SURGE_BOLT_RANGE)
	var dmg: float = float(s.attack_damage()) * SURGE_BOLT_DAMAGE
	var prev_pos := Vector2(s.player)
	var struck := 0
	for enemy: Dictionary in near_list:
		if struck >= SURGE_BOLT_TARGETS: break
		if s.Hack.is_hacked(enemy): continue
		s.Effects.hit(s, "su_splitter_surge", enemy, dmg, true, true, "shock")
		if _leaps.size() < 24: _leaps.append([prev_pos, Vector2(enemy.pos), 0.25])
		prev_pos = Vector2(enemy.pos)
		struck += 1

func _discharge() -> void:
	var at: Vector2 = s.player
	for shot_left: Dictionary in s.hostile.duplicate():
		if at.distance_to(shot_left.pos) <= DISCHARGE_RADIUS: s.hostile.erase(shot_left)
	var amount: float = float(s.attack_damage()) * DISCHARGE_DAMAGE
	for enemy: Dictionary in s.enemies.duplicate():
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var offset: Vector2 = Vector2(enemy.pos) - at
		if offset.length() > DISCHARGE_RADIUS + float(enemy.radius): continue
		s.Effects.hit(s, "perk_discharge", enemy, amount, true, true, "shock")
		if enemy.hp <= 0: continue
		var kind := int(enemy.kind)
		if kind == 26:
			# A 차원 추격자 gives up its run (zeroing its warning would make it dash at once).
			enemy.rush_stage = "exit"; enemy.dash = 0.0; enemy.warning = 0.0
			enemy.velocity = offset.normalized() * float(s.SpecialEnemies.RUSH_SPEED) if offset.length() > 0.5 else Vector2.UP * float(s.SpecialEnemies.RUSH_SPEED)
		elif kind in [13, 14]:
			s.ShipKits._interrupt_attacks(s, enemy)
			enemy.seal_until = maxf(float(enemy.get("seal_until", 0.0)), float(s.elapsed) + BOSS_SEAL)
			enemy.seal_length = float(enemy.seal_until) - float(s.elapsed)
		else:
			s.ShipKits._interrupt_attacks(s, enemy)
			enemy.stun_time = maxf(float(enemy.get("stun_time", 0.0)), STUN_TIME)
			enemy.stun_hold = true
			# The revive's throw becomes its slide while held; its own motion (a treasure meteor's path) waits for the stun's end.
			var before: Vector2 = _before_shove.get(int(enemy.id), Vector2(enemy.velocity))
			enemy.stun_slide = Vector2(enemy.velocity) - before
			enemy.velocity = before
			enemy.shoved_until = -1.0; enemy.shove_left = 0.0 # the throw is spent in the slide, never against a wall later
			var keep := CLEAR_GAP + float(enemy.radius)
			if offset.length() < keep: enemy.pos = at + (offset.normalized() if offset.length() > 0.5 else Vector2.UP) * keep
			enemy.previous_pos = enemy.pos # its contact starts where it is held, not on the line it was dashing along
			enemy.swept_contact = false
		if _leaps.size() < 24: _leaps.append([at, Vector2(enemy.pos), 0.35])
	_before_shove.clear()
	s.effect.emit("blast", at, Vector2.ZERO, DISCHARGE_RADIUS)
	s.event.emit("ultimate_splitter")

# --- helpers and drawing ----------------------------------------------------------------------------------------------------
func _enemy(id: int) -> Dictionary:
	if id == 0: return {}
	for enemy: Dictionary in s.enemies:
		if int(enemy.id) == id and enemy.hp > 0: return enemy
	return {}

func draw(canvas: Node2D, glows: Array) -> void:
	if _muzzle > 0.0:
		var fade := _muzzle / MUZZLE_TIME
		var nose: Vector2 = Vector2(s.player) + Vector2(s.aim) * 20.0
		canvas.draw_arc(nose, 16.0 * (1.5 - 0.5 * fade), 0.0, TAU, 24, Color(0.85, 1.0, 0.9, 0.9 * fade), 2.0, true)
		glows.append([nose, 26.0, Color(0.5, 1.0, 0.65, 0.5 * fade)])
	for leap: Array in _leaps:
		var life: float = clampf(float(leap[2]) / 0.22, 0.0, 1.0)
		var a: Vector2 = leap[0]
		var b: Vector2 = leap[1]
		var points := PackedVector2Array([a])
		var side := a.direction_to(b).orthogonal()
		for i in range(1, 6):
			var t := float(i) / 6.0
			points.append(a.lerp(b, t) + side * sin(float(i) * 2.7 + float(Time.get_ticks_msec()) * 0.03) * 9.0)
		points.append(b)
		canvas.draw_polyline(points, Color(0.65, 1.0, 0.75, 0.85 * life), 2.2, true)
		glows.append([b, 22.0, Color(0.4, 1.0, 0.6, 0.45 * life)])
	if not _rings.is_empty():
		var live_set := {}
		for b: Dictionary in s.bullets: live_set[b] = true
		for ring: Dictionary in _rings:
			var rbullets: Array = ring.bullets
			var n := rbullets.size()
			for k in n:
				var ba: Dictionary = rbullets[k]
				var bb: Dictionary = rbullets[(k + 1) % n]
				if not live_set.has(ba) or not live_set.has(bb): continue
				canvas.draw_line(Vector2(ba.pos), Vector2(bb.pos), Color(0.55, 1.0, 0.82, 0.85), 2.2, true)

## The cast of the ultimate, this ship's own look over world.gd's common flash (P3-01: moved from world._draw_ult_cast unchanged).
func draw_ult_cast(canvas: Node2D, glows: Array, cast: float, at: Vector2, reach: float, _col: Color, _view: Rect2) -> void:
	var fade: float = 1.0 - cast
	for i in 9:
		if cast > 0.55 + float(i % 3) * 0.1: continue
		var x: float = fposmod(at.x + (float(i) - 4.0) * 150.0 + sin(float(i) * 7.1) * 60.0, 1280.0)
		var end := Vector2(x, 160.0 + fposmod(float(i) * 97.0, 440.0))
		var prev := Vector2(x + sin(float(i)) * 40.0, 70.0)
		var seg := 9
		for j in seg:
			var t: float = float(j + 1) / float(seg)
			var next: Vector2 = end if j == seg - 1 else prev.lerp(end, 1.0 / float(seg - j))
			if j < seg - 1: next.x += sin(float(i * 13 + j) * 4.7) * 26.0 * (1.0 - t)
			canvas.draw_line(prev, next, Color(1.0, 0.96, 0.6, fade), 5.0 * fade + 1.5, false)
			canvas.draw_line(prev, next, Color(1, 1, 1, fade), 1.8, false)
			prev = next
		glows.append([end, 90.0, Color(1.0, 0.9, 0.4, 0.5 * fade)])
