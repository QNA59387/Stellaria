extends "res://scripts/ships/ship_module.gd"
## 미러 (ricochet disc, 방벽 attribute, coins; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11). The ship never shoots: a disc that
## never goes away flies at the aimed enemy, then at the nearest other enemy, bouncing off the walls; attack speed (and shot speed)
## make it faster. Shot-count cards (발사 수, 연속 사격) add discs (user: no 미러-only cards).
##   Trait 반사 장갑: a shot the shield takes goes back at its shooter for 3x its damage; within PARRY_WINDOW s of a dash a shot or a
##     laser is parried (nothing lost, it goes back). Lasers are sent back as well.
##   Start upgrades: (1) parry window 0.5 s and a parry gives back the dash cell; (2) 프리즘 원반: an enemy hit splits two small
##     discs off that vanish after one hit; (3) the disc is 30% larger and stops one enemy shot every 10 s (a shield outline while
##     it is ready).
##   Ultimate 거울 결계 ULT_TIME s: every shot and laser that reaches the ship goes back homing at ULT_REFLECT x the usual return and
##     does it no harm (bodies still do: no full invulnerability, MASTER_PLAN_V2 3-2 #8), and a ghost disc copies the disc
##     point-symmetrically about the ship.
##   Perks: 분광 반사 (3 light shards at a wall bounce, 40% each), 가속 회전 (+4% speed a hit, up to +40%, gone after 2 s without a
##     hit), 거대 원반 (+50% size, +60% damage), 거울 부활 (a fatal hit is held off: the ship blinks to the disc and comes back at half
##     health; every 120 s).

const DISC_SPEED := 470.0
const DISC_RADIUS := 13.0
const DISC_DAMAGE := 1.0
const DISC_TURN := 9.0
const CHAIN_REACH := 380.0
const REHIT_GAP := 0.22 # with nothing else near, the disc may strike the same enemy again after this
const ORBIT := 46.0
const MAX_DISCS := 6

const RETURN_SHARE := 3.0
const PARRY_WINDOW := 0.2
const PARRY_WINDOW_UP := 0.5
const PRISM_RADIUS := 7.0
const PRISM_SHARE := 0.5
const PRISM_LIFE := 1.5
const GUARD_EVERY := 10.0
const GUARD_SIZE := 1.3

const ULT_TIME := 4.0
const ULT_REFLECT := 2.0
const ULT_GHOSTS_BASE := 3
const ULT_GHOSTS_HALL := 7
const ULT_GHOST_SHARE_BASE := 0.75
const ULT_GHOST_SHARE_HALL := 0.50
const HALL_ULT_CHARGE := 1.30
const KARMA_HP_CAP := 30.0
const KARMA_SHIELD_CAP := 50.0
const KARMA_CHARGES := 5
const KARMA_BOSS_CUT := 0.25
const SHARD_SHARE := 0.4
const SPIN_STEP := 0.04
const SPIN_MAX := 0.4
const SPIN_FADE := 2.0
const GIANT_SIZE := 1.5
const GIANT_DAMAGE := 1.6
const REVIVE_RECHARGE := 120.0

const EXCLUDED := ["homing", "pierce", "rebound"]

var discs: Array = [] # {pos, vel, target_id, last_id, last_at}
var prisms: Array = [] # {pos, vel, life}
var shards: Array = [] # {pos, vel, life}
var aim_id := 0
var _fired_at := -1.0
var dash_at := -100.0
var parry_refunded := false
var guard_ready_at := 0.0
var ult_time := 0.0
var spin := 0.0
var spin_at := -100.0
var revive_ready_at := 0.0
var karma_left := KARMA_CHARGES
var _laser_seen := {}

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func ult_charge_factor() -> float:
	return HALL_ULT_CHARGE if _upgrade("su_mirror_hall") else 1.0

func max_hp_cap() -> float:
	return KARMA_HP_CAP if _upgrade("su_mirror_karma") else -1.0

func max_shield_cap() -> float:
	return KARMA_SHIELD_CAP if _upgrade("su_mirror_karma") else -1.0

func strip_hp_from_cards() -> bool:
	return _upgrade("su_mirror_karma")

func on_fatal_hit(attacker_id: int, _damage: float) -> bool:
	if not _upgrade("su_mirror_karma") or karma_left <= 0: return false
	karma_left -= 1
	s.hp = float(s.max_hp)
	s._revived(true)
	var attacker := _find_karma_attacker(attacker_id)
	if not attacker.is_empty():
		if int(attacker.kind) in [13, 14]:
			s.Effects.hit(s, "su_mirror_karma", attacker, float(attacker.max_hp) * KARMA_BOSS_CUT, false, true, "blast")
		else:
			# Ordinary enemies AND 차원 추격자 (kind == 26) die unconditionally.
			attacker.hp = 0.0
			attacker.last_damage_source = "su_mirror_karma"
			s.damaged.emit(attacker.pos, float(attacker.max_hp), "execute", int(attacker.id), true)
			s.Effects.visual(s, "execute", attacker.pos, minf(160.0, float(attacker.radius) * 2.0))
	s.event.emit("ultimate_mirror")
	return true

func _find_karma_attacker(attacker_id: int) -> Dictionary:
	if attacker_id != 0:
		for enemy: Dictionary in s.enemies:
			if int(enemy.id) == attacker_id and enemy.hp > 0: return enemy
	# Fallback: living boss first, else nearest living enemy
	for enemy: Dictionary in s.enemies:
		if int(enemy.kind) in [13, 14] and enemy.hp > 0: return enemy
	return _nearest(Vector2(s.player), -1, INF)

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func disc_count() -> int:
	return mini(MAX_DISCS, 1 + int(s.stat("shots")) + int(s.stat("double_tap")) + int(s.meta_trait("mech_disc_add")) + (2 if s.active_buffs.has("triple") else 0)) # 다중 사격 pickup: +2 while it lasts

func disc_radius() -> float:
	var size := DISC_RADIUS * (GUARD_SIZE if _upgrade("su_mirror_guard") else 1.0) * (GIANT_SIZE if _perk("perk_mirror_giant") else 1.0) * (1.0 + float(s.meta_trait("mech_disc_size")))
	return size * float(s.bullet_size_factor())

func disc_speed() -> float:
	return DISC_SPEED * float(s.rate_scale()) * float(s.velocity_scale()) * (1.0 + spin) * (1.0 + float(s.meta_trait("mech_disc_spd")))

func disc_damage() -> float:
	return float(s.attack_damage()) * DISC_DAMAGE * (GIANT_DAMAGE if _perk("perk_mirror_giant") else 1.0) * (1.0 + 0.35 * s.stat("plasma"))

func fire(target: Dictionary, _dt: float) -> void:
	_fired_at = float(s.elapsed)
	aim_id = int(target.get("id", 0))

func _field() -> Rect2:
	return s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)

# --- the discs --------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	if s.over: return
	while discs.size() < disc_count(): discs.append({"pos": Vector2(s.player), "vel": Vector2(s.aim) * DISC_SPEED, "target_id": 0, "last_id": 0, "last_at": -9.0})
	while discs.size() > disc_count(): discs.pop_back()
	if float(s.elapsed) - spin_at > SPIN_FADE: spin = 0.0
	var attacking: bool = float(s.elapsed) - _fired_at < 0.1 and not s.dying
	for index in discs.size():
		_step_disc(discs[index], index, attacking, dt)
	_step_small(prisms, dt, PRISM_SHARE, "su_mirror_prism")
	_step_small(shards, dt, SHARD_SHARE, "perk_mirror_spectrum")
	if ult_time > 0.0: _ghost_strikes()

func _step_disc(disc: Dictionary, index: int, attacking: bool, dt: float) -> void:
	var speed := disc_speed()
	var goal: Vector2
	if not attacking:
		# Nothing to fight: the disc circles the ship.
		goal = Vector2(s.player) + Vector2.from_angle(float(s.elapsed) * 2.4 + float(index) * TAU / float(maxi(1, discs.size()))) * ORBIT
	else:
		var target := _enemy(int(disc.target_id))
		if target.is_empty():
			target = _pick(disc, index)
			disc.target_id = int(target.get("id", 0))
		goal = Vector2(target.pos) if not target.is_empty() else Vector2(s.player)
	var wanted: Vector2 = Vector2(disc.pos).direction_to(goal) * speed
	disc.vel = Vector2(disc.vel).lerp(wanted, minf(1.0, dt * DISC_TURN))
	if Vector2(disc.vel).length() < speed * 0.6: disc.vel = Vector2(disc.vel).normalized() * speed * 0.6 if Vector2(disc.vel) != Vector2.ZERO else wanted
	disc.pos = Vector2(disc.pos) + Vector2(disc.vel) * dt
	# The walls.
	var box := _field()
	var bounced := false
	var p: Vector2 = disc.pos
	var v: Vector2 = disc.vel
	if p.x < box.position.x: p.x = box.position.x; v.x = absf(v.x); bounced = true
	elif p.x > box.end.x: p.x = box.end.x; v.x = -absf(v.x); bounced = true
	if p.y < box.position.y: p.y = box.position.y; v.y = absf(v.y); bounced = true
	elif p.y > box.end.y: p.y = box.end.y; v.y = -absf(v.y); bounced = true
	disc.pos = p
	disc.vel = v
	if bounced and attacking and _perk("perk_mirror_spectrum"):
		for k in 3: shards.append({"pos": p, "vel": v.normalized().rotated(float(k - 1) * 0.45) * speed * 1.2, "life": PRISM_LIFE})
	var radius := disc_radius()
	# 3: the disc stops one enemy shot every GUARD_EVERY s (fighting or not).
	if _upgrade("su_mirror_guard") and index == 0 and float(s.elapsed) >= guard_ready_at:
		for shot: Dictionary in s.hostile:
			if Vector2(shot.pos).distance_to(disc.pos) <= radius + float(shot.get("radius", 5.0)):
				s.hostile.erase(shot)
				guard_ready_at = float(s.elapsed) + GUARD_EVERY
				s.effect.emit("shard_block", disc.pos, Vector2.ZERO, radius + 8.0)
				break
	if not attacking: return
	# Strikes.
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)): continue
		if Vector2(enemy.pos).distance_to(disc.pos) > radius + float(enemy.radius): continue
		if int(enemy.id) == int(disc.last_id) and float(s.elapsed) - float(disc.last_at) < REHIT_GAP: continue
		_strike(disc, enemy, 1.0)
		break

func _strike(disc: Dictionary, enemy: Dictionary, share: float) -> void:
	var amount := disc_damage() * share
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + s.stat("crit"))
	if crit: amount *= 2.0 + 0.01 * s.stat("crit_dmg")
	if int(enemy.id) < 0: s.BossSpecial.hit_core(s, enemy, amount)
	else:
		s.Effects.impact(s, shot({"pos": Vector2(disc.pos), "velocity": Vector2(disc.vel), "damage": amount, "radius": disc_radius(), "hit": {},
			"pierce": 0, "age": 0.0, "crit": crit, "src": "main"}), enemy)
		if not discs.is_empty() and is_same(disc, discs[0]): s.Hack.on_attack(s, enemy) # the first disc's strikes count as the ship's attacks for the hack
	disc.last_id = int(enemy.id)
	disc.last_at = float(s.elapsed)
	if _perk("perk_mirror_spin"):
		spin = minf(SPIN_MAX, spin + SPIN_STEP)
		spin_at = float(s.elapsed)
	# 프리즘 원반: two small discs split off at the hit.
	if _upgrade("su_mirror_prism"):
		for side: float in [-1.0, 1.0]:
			prisms.append({"pos": Vector2(disc.pos), "vel": Vector2(disc.vel).normalized().rotated(side * 0.7) * disc_speed() * 1.1, "life": PRISM_LIFE})
	# Off to the next: the nearest other enemy; with none near, it bounces off and comes back.
	var next := _nearest(Vector2(enemy.pos), int(enemy.id), CHAIN_REACH)
	if next.is_empty():
		disc.vel = -Vector2(disc.vel).rotated(s.rng.randf_range(-0.6, 0.6))
		disc.target_id = int(enemy.id)
	else:
		disc.target_id = int(next.id)
	s.event.emit("shard_block")

## The disc's next target: the first disc goes for the aimed enemy, the others for the nearest ones not taken.
func _pick(disc: Dictionary, index: int) -> Dictionary:
	if index == 0:
		var aimed := _enemy(aim_id)
		if not aimed.is_empty(): return aimed
	var taken := {}
	for other: Dictionary in discs:
		if other != disc: taken[int(other.target_id)] = true
	var best: Dictionary = {}
	var best_d := INF
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or taken.has(int(enemy.id)): continue
		var d: float = Vector2(disc.pos).distance_squared_to(enemy.pos)
		if d < best_d:
			best_d = d
			best = enemy
	return best if not best.is_empty() else _enemy(aim_id)

func _step_small(list: Array, dt: float, share: float, source: String) -> void:
	for k in range(list.size() - 1, -1, -1):
		var one: Dictionary = list[k]
		one.life = float(one.life) - dt
		one.pos = Vector2(one.pos) + Vector2(one.vel) * dt
		var gone := float(one.life) <= 0.0 or not _field().grow(20.0).has_point(one.pos)
		if not gone:
			for enemy: Dictionary in s.enemies:
				if enemy.hp <= 0 or bool(enemy.get("untargetable", false)): continue
				if Vector2(enemy.pos).distance_to(one.pos) <= PRISM_RADIUS + float(enemy.radius):
					s.Effects.hit(s, source, enemy, disc_damage() * share, true, true, "")
					gone = true
					break
		if gone: list.remove_at(k)

# --- 반사 장갑 and the parry ---------------------------------------------------------------------------------------
func on_dash(_direction: Vector2) -> void:
	dash_at = float(s.elapsed)
	parry_refunded = false
	# The parry window: nothing hurts the ship in it (shots and lasers that touch it go back).
	s.invincible = maxf(float(s.invincible), parry_window())

func parry_window() -> float:
	var base := PARRY_WINDOW_UP if _upgrade("su_mirror_parry") else PARRY_WINDOW
	return base + (0.15 if s.meta_trait("mech_2") > 0.0 else 0.0)

func parry_open() -> bool:
	return float(s.elapsed) - dash_at <= parry_window()

func catch_shot(shot: Dictionary, previous: Vector2) -> bool:
	if s.dying or bool(shot.get("mirror_sent", false)): return false
	var reach: float = s.hit_radius() + float(shot.get("radius", 5.0)) + 4.0
	if not s.segment_hits(previous, shot.pos, s.hit_center(), reach): return false
	var damage := _shot_damage(shot)
	if ult_time > 0.0:
		# 거울 결계: every shot goes back, homing, at twice the return, and does no harm.
		_send(shot, damage * ULT_REFLECT, true)
		return true
	if parry_open():
		_send(shot, damage, true)
		_parried()
		return true
	if s.shield_up() and float(s.shield) > 0.0:
		# The shield still takes the hit (the caller's collision), and the shot goes back at 3x -- once (`mirror_sent`).
		shot.mirror_sent = true
		_send(shot, damage, false)
	return false

## A laser touched the ship (the laser sites, after Parry.laser): it goes back while the parry is open, the ultimate runs or
## the shield is up -- once per laser per dash.
func on_laser(owner_id: int, hazard: Dictionary) -> bool:
	if not (ult_time > 0.0 or parry_open() or (s.shield_up() and float(s.shield) > 0.0)): return false
	var key := "%d:%d" % [hash(hazard), int(dash_at * 10.0)]
	if not _laser_seen.has(key):
		_laser_seen[key] = true
		if _laser_seen.size() > 64: _laser_seen.clear()
		s.Parry.send(s, Vector2(s.player), owner_id, s.Parry.LASER_DAMAGE * (ULT_REFLECT if ult_time > 0.0 else 1.0), true, "mirror_return", 0.0, -1.0, true, "su_mirror_reflect")
		if parry_open(): _parried()
	return ult_time > 0.0 # 거울 결계: the laser does no harm

func _shot_damage(shot: Dictionary) -> float:
	var raw := float(shot.get("damage", 1.0))
	if is_inf(raw) or bool(shot.get("boundless", false)): return float(s.attack_damage()) * 5.0
	var scale: float = 1.0 if int(shot.get("source", -1)) in [13, 14] else float(s.Effects.HOSTILE_SCALE)
	var refl_bonus: float = (0.35 if s.meta_trait("mech_1") > 0.0 else 0.0) + float(s.meta_trait("mech_reflect_2"))
	return raw * scale * RETURN_SHARE * (1.0 + refl_bonus)

func _send(shot: Dictionary, damage: float, homing: bool) -> void:
	s.Parry.send(s, Vector2(shot.pos), int(shot.get("owner", -1)), 0.0, false, "mirror_return", 0.0, damage, homing or ult_time > 0.0, "su_mirror_reflect")

func _parried() -> void:
	# (1): a parry gives the dash cell back (once a dash).
	if _upgrade("su_mirror_parry") and not parry_refunded:
		parry_refunded = true
		s.stamina = minf(float(s.max_stamina()), float(s.stamina) + float(s.DASH_COST))
	s.feedback.emit("phase", s.player)

# --- 거울 결계 ----------------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	ult_time = ULT_TIME + s.meta_trait("ult_dur")

func step_ultimate(dt: float) -> void:
	ult_time = maxf(0.0, ult_time - dt)

func ghost_count() -> int:
	var base := ULT_GHOSTS_HALL if _upgrade("su_mirror_hall") else ULT_GHOSTS_BASE
	return base + int(s.meta_trait("mech_3"))

func ghost_position(disc: Dictionary) -> Vector2:
	return Vector2(s.player) * 2.0 - Vector2(disc.pos)

func ghost_positions(disc: Dictionary) -> Array[Vector2]:
	var count := ghost_count()
	var total := count + 1
	var p := Vector2(s.player)
	var offset := Vector2(disc.pos) - p
	var out: Array[Vector2] = []
	for k in range(1, total):
		var ang := float(k) * TAU / float(total)
		out.append(p + offset.rotated(ang))
	return out

func _ghost_strikes() -> void:
	if discs.is_empty(): return
	var ghosts := ghost_positions(discs[0])
	var share := ULT_GHOST_SHARE_HALL if _upgrade("su_mirror_hall") else ULT_GHOST_SHARE_BASE
	var rad := disc_radius()
	var dmg := disc_damage() * share
	var now := float(s.elapsed)
	for g_idx in ghosts.size():
		var ghost: Vector2 = ghosts[g_idx]
		var key := "ghost_hit_%d" % g_idx
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or bool(enemy.get("untargetable", false)): continue
			if Vector2(enemy.pos).distance_to(ghost) > rad + float(enemy.radius): continue
			if float(enemy.get(key, -9.0)) > now - REHIT_GAP: continue
			enemy[key] = now
			s.Effects.hit(s, "ult", enemy, dmg, true, true, "")

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ULT_TIME

# --- 거울 부활 ----------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_mirror_revive") or float(s.elapsed) < revive_ready_at or discs.is_empty(): return false
	revive_ready_at = float(s.elapsed) + REVIVE_RECHARGE
	var bounds: Rect2 = s.player_bounds()
	s.effect.emit("rewind_arrive", s.player, Vector2.ZERO, 40.0)
	s.player = Vector2(discs[0].pos).clamp(bounds.position, bounds.end)
	s.hp = maxf(1.0, float(s.max_hp) * 0.5)
	s._revived()
	return true

# --- helpers --------------------------------------------------------------------------------------------------------
func _enemy(id: int) -> Dictionary:
	if id == 0: return {}
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if int(enemy.id) == id and enemy.hp > 0 and not bool(enemy.get("untargetable", false)): return enemy
	return {}

func _nearest(at: Vector2, skip: int, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := reach * reach
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or int(enemy.id) == skip or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var d: float = at.distance_squared_to(enemy.pos)
		if d < best_d:
			best_d = d
			best = enemy
	return best

# --- drawing --------------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	var time := float(Time.get_ticks_msec()) * 0.001
	var radius := disc_radius()
	for index in discs.size():
		var disc: Dictionary = discs[index]
		_disc(canvas, Vector2(disc.pos), radius, time + float(index), 1.0, glows)
		if index == 0 and _upgrade("su_mirror_guard") and float(s.elapsed) >= guard_ready_at:
			canvas.draw_arc(disc.pos, radius + 6.0, 0.0, TAU, 28, Color(0.55, 0.95, 1.0, 0.85), 2.0, true) # ready to stop a shot
		if ult_time > 0.0 and index == 0:
			for gp: Vector2 in ghost_positions(disc): _disc(canvas, gp, radius, time + 2.0, 0.45, glows)
	for one: Dictionary in prisms: _disc(canvas, Vector2(one.pos), PRISM_RADIUS, time, 0.8, glows)
	for one: Dictionary in shards:
		var at := Vector2(one.pos)
		var heading := Vector2(one.vel).normalized()
		canvas.draw_line(at - heading * 10.0, at + heading * 4.0, Color(0.85, 0.95, 1.0, 0.9), 2.0, false)
	if parry_open():
		var go := clampf((float(s.elapsed) - dash_at) / parry_window(), 0.0, 1.0)
		canvas.draw_arc(s.player, 30.0 + 10.0 * go, 0.0, TAU, 32, Color(0.7, 0.95, 1.0, 0.8 * (1.0 - go)), 2.5, true)
	if ult_time > 0.0:
		canvas.draw_arc(s.player, 40.0, 0.0, TAU, 40, Color(0.75, 0.95, 1.0, 0.55), 3.0, true)

func _disc(canvas: Node2D, at: Vector2, radius: float, time: float, alpha: float, glows: Array) -> void:
	canvas.draw_circle(at, radius, Color(0.75, 0.88, 1.0, 0.35 * alpha))
	canvas.draw_arc(at, radius, 0.0, TAU, 28, Color(0.92, 0.98, 1.0, 0.95 * alpha), 2.4, true)
	for k in 3:
		var arm := Vector2.from_angle(time * 9.0 + float(k) * TAU / 3.0) * radius * 0.85
		canvas.draw_line(at, at + arm, Color(0.7, 0.9, 1.0, 0.85 * alpha), 2.0, false)
	canvas.draw_circle(at, radius * 0.28, Color(1, 1, 1, 0.95 * alpha))
	glows.append([at, radius * 2.2, Color(0.6, 0.85, 1.0, 0.35 * alpha)])
