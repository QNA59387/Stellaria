extends "res://scripts/ships/ship_module.gd"
## 스웜 (drones, 소환 attribute, coins; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11). A weak main gun (WEAPONS.swarm) and three
## drones from the start (Ships mods "drone": 3, cards add more up to 7).
##   Trait 벌집: every kill makes a small drone for MINI_LIFE s (at most MINI_CAP; a kill at the cap renews the oldest), shooting at
##     MINI_SHARE of a drone's damage.
##   Start upgrades: 자폭 편대 (a drone dives at the target every DIVE_EVERY s: 300% to it, the blast leaves +15% damage taken for 4 s,
##     back after 1 s); 방어 드론 (three guards that fly into incoming shots, 3 blocks each, rebuilt 6 s after they fall); 여왕벌 (no
##     main gun, +2 drones, drone fire rate +30%).
##   Ultimate 군단 호출 ULT_TIME s: twice the drones (up to 14) firing 50% faster, then every drone charges an enemy for 300%.
##   Perks: 집중 사격 (+50% on an enemy the ship and a drone both hit within 1 s), 군집 가속 (+5% attack speed a drone),
##     레이저 드론 (two drones with an endless beam every 1 s, 1 s afterglow), 군단 희생 (a fatal hit is held off: the drones blow up
##     round the ship and it comes back at half health; the drones come back one every 4 s; every 120 s).

const CompanionArt = preload("res://scripts/ui/companion_art.gd")

const MINI_LIFE := 6.0
const MINI_CAP := 4
const MINI_SHARE := 0.5
const MINI_RING := 34.0

const DIVE_EVERY := 10.0
const DIVE_OUT := 0.35
const DIVE_AWAY := 1.0
const DIVE_DAMAGE := 3.0
const DIVE_SPLASH := 1.0
const DIVE_RADIUS := 70.0
const DIVE_VULN := 0.15
const DIVE_VULN_TIME := 4.0

const GUARDS := 3
const GUARD_BLOCKS := 3
const GUARD_REBUILD := 6.0
const GUARD_SPEED := 640.0
const GUARD_RING := 46.0
const GUARD_LOOKAHEAD := 1.3
const GUARD_CATCH := 9.0

const QUEEN_DRONES := 2
const QUEEN_RATE := 1.3

const ULT_TIME := 6.0
const ULT_RATE := 1.5
const ULT_CHARGE := 3.0

const FOCUS_BONUS := 0.5
const FOCUS_WINDOW := 1.0
const RATE_PER_DRONE := 0.05
const LASER_DRONES := 2
const LASER_EVERY := 1.0
const LASER_DAMAGE := 1.2
const LASER_LINGER := 1.0
const LASER_RING := 70.0
const SACRIFICE_DAMAGE := 3.0
const SACRIFICE_RADIUS := 160.0
const SACRIFICE_RECHARGE := 120.0
const SACRIFICE_REBUILD := 4.0

const BEE_SPEED := 560.0
const BEE_INJECT_TIME := 0.5
const BEE_POISON_TIME := 1.5
const BEE_POISON_TICK := 0.3
const BEE_POISON_SHARE := 0.05
const BEE_POISON_BOSS_SHARE := 0.001
const BEE_POISON_CD := 3.0
const HIVE_COOLDOWN_SHOTS := 10
const HIVE_RADIUS := 180.0
const HIVE_LIFE := 5.0
const HIVE_KILL_ULT := 2.0

var minis: Array = [] # {life, seed}
var mini_timer := 0.0
var dive: Dictionary = {} # {t, from, to, target_id}
var dive_timer := DIVE_EVERY
var guards: Array = [] # {pos, blocks, rebuild, task}
var bee_drones: Array[Dictionary] = [] # {pos, state, target_id, inject_t}
var hive_zones: Array[Dictionary] = [] # {pos, radius, life}
var _hive_shots := 0
var queen_applied := false
var ult_time := 0.0
var laser_timer := 0.0
var sacrifice_ready_at := 0.0
var rebuild_left := 0 # drones still to come back after 군단 희생
var rebuild_timer := 0.0

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

# --- the gun and the drones --------------------------------------------------------------------------------
func own_gun() -> bool:
	return _upgrade("su_swarm_queen") # 여왕벌: no main gun

func drone_count() -> int:
	var count := mini(7, int(s.stat("drone")))
	if ult_time > 0.0: count = mini(14, count * 2)
	if not dive.is_empty(): count = maxi(0, count - 1) # the diving one is away
	return count

func drone_rate() -> float:
	var rate := 1.0
	if _upgrade("su_swarm_queen"): rate *= QUEEN_RATE
	if ult_time > 0.0: rate *= ULT_RATE
	if s.meta_trait("mech_1") > 0.0: rate *= 1.20 # Lv.15 하이브 사령부: 드론 공속 +20%
	var m2: float = float(s.meta_trait("mech_2"))
	if m2 > 0.0: rate *= 1.0 + m2 # Lv.3 드론 화력 보강: 드론 공속 +15%
	if _perk("perk_swarm_rate"): rate *= 1.0 + RATE_PER_DRONE * float(drone_count())
	return rate

## The ship screen: the drones' shots on one target (Effects.skills: 60% of the attack each, every drone interval).
func preview_dps(dps: float) -> float:
	var crit: float = 1.0 + minf(1.0, 0.05 + s.stat("crit"))
	return dps + float(drone_count()) * float(s.attack_damage()) * 0.6 * float(s.Synergy.summon_scale(s)) / float(s.Synergy.drone_interval(s)) * crit

func rate_factor() -> float:
	return 1.0 + RATE_PER_DRONE * float(drone_count()) if _perk("perk_swarm_rate") else 1.0

func damage_factor(bullet: Dictionary, enemy: Dictionary) -> float:
	var factor := 1.0
	var from_drone := bool(bullet.get("drone", false))
	# 집중 사격 (user rework): drones ONLY — main gun does not participate.
	if _perk("perk_swarm_focus") and from_drone:
		var now := float(s.elapsed)
		var last := float(enemy.get("swarm_drone_at", -99.0))
		if now - last <= FOCUS_WINDOW: factor *= 1.0 + FOCUS_BONUS
	# 하이브 마인드: drones deal guaranteed crits against permanently marked enemies.
	if _upgrade("su_swarm_hive") and from_drone and bool(enemy.get("hive_marked", false)) and not bool(bullet.get("crit", false)):
		bullet.crit = true
		factor *= 2.0 + 0.01 * float(s.stat("crit_dmg"))
	return factor

func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	var from_drone := bool(bullet.get("drone", false))
	if from_drone: enemy.swarm_drone_at = float(s.elapsed)
	if _upgrade("su_swarm_hive") and int(enemy.get("id", 0)) > 0 and not s.Hack.is_hacked(enemy):
		var trigger := (not from_drone) or own_gun()
		if trigger:
			_hive_shots += 1
			if _hive_shots >= HIVE_COOLDOWN_SHOTS:
				_hive_shots = 0
				hive_zones.append({"pos": Vector2(enemy.pos), "radius": HIVE_RADIUS, "life": HIVE_LIFE})
				enemy.hive_marked = true
				s.effect.emit("blast", Vector2(enemy.pos), Vector2.ZERO, HIVE_RADIUS)

## The enemy the drones aim at: the ship's target, else the nearest.
func _target() -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		if int(enemy.id) == int(s.target_id): return enemy
		var d: float = Vector2(s.player).distance_squared_to(enemy.pos)
		if d < best_d:
			best_d = d
			best = enemy
	return best

# --- every tick ------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	if s.dying or s.over: return
	if not queen_applied and _upgrade("su_swarm_queen"):
		queen_applied = true
		s.stats["drone"] = s.stat("drone") + QUEEN_DRONES
	_step_minis(dt)
	if _upgrade("su_swarm_dive"): _step_dive(dt)
	if _upgrade("su_swarm_guard"): _step_guards(dt)
	if _upgrade("su_swarm_bee"): _step_bees(dt)
	if not hive_zones.is_empty(): _step_hive_zones(dt)
	if _perk("perk_swarm_lasers"): _step_lasers(dt)
	if rebuild_left > 0:
		rebuild_timer -= dt
		if rebuild_timer <= 0.0:
			rebuild_timer = SACRIFICE_REBUILD
			rebuild_left -= 1
			s.stats["drone"] = s.stat("drone") + 1.0

func on_kill(enemy: Dictionary) -> void:
	if _upgrade("su_swarm_hive") and bool(enemy.get("hive_marked", false)):
		s.add_ult(HIVE_KILL_ULT)
	# 벌집: a kill makes a small drone; at the cap the oldest is renewed.
	if minis.size() < MINI_CAP:
		minis.append({"life": MINI_LIFE, "seed": s.rng.randf() * TAU})
		return
	var oldest: Dictionary = minis[0]
	for one: Dictionary in minis:
		if float(one.life) < float(oldest.life): oldest = one
	oldest.life = MINI_LIFE

func mini_position(index: int) -> Vector2:
	var one: Dictionary = minis[index]
	return Vector2(s.player) + Vector2.from_angle(float(s.elapsed) * 1.9 + float(one.seed)) * MINI_RING

func _step_minis(dt: float) -> void:
	for k in range(minis.size() - 1, -1, -1):
		minis[k].life = float(minis[k].life) - dt
		if float(minis[k].life) <= 0.0: minis.remove_at(k)
	if minis.is_empty(): return
	mini_timer -= dt
	if mini_timer > 0.0: return
	var target := _target()
	if target.is_empty(): return
	mini_timer = s.Synergy.drone_interval(s)
	for k in minis.size():
		var at := mini_position(k)
		s.fire_bullet(at, at.direction_to(target.pos), s.attack_damage() * 0.6 * MINI_SHARE * s.Synergy.summon_scale(s), int(target.id), true)

# --- 자폭 편대 -------------------------------------------------------------------------------------------
func _step_dive(dt: float) -> void:
	if dive.is_empty():
		if mini(7, int(s.stat("drone"))) <= 0: return
		dive_timer -= dt
		if dive_timer > 0.0: return
		var target := _target()
		if target.is_empty(): return
		dive_timer = DIVE_EVERY
		dive = {"t": 0.0, "from": s.Effects.drone_position(s, 0, maxi(1, drone_count())), "to": Vector2(target.pos), "target_id": int(target.id), "struck": false}
		return
	dive.t = float(dive.t) + dt
	var target := _find(int(dive.target_id))
	if not target.is_empty() and not bool(dive.struck): dive.to = Vector2(target.pos)
	if float(dive.t) >= DIVE_OUT and not bool(dive.struck):
		dive.struck = true
		_dive_blast(Vector2(dive.to), target)
	if float(dive.t) >= DIVE_AWAY: dive = {}

func _dive_blast(at: Vector2, target: Dictionary) -> void:
	var attack: float = s.attack_damage() * s.Synergy.summon_scale(s)
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		if Vector2(enemy.pos).distance_to(at) > DIVE_RADIUS + float(enemy.radius): continue
		enemy.vuln = maxf(float(enemy.get("vuln", 0.0)) if float(enemy.get("vuln_until", -1.0)) > float(s.elapsed) else 0.0, DIVE_VULN)
		enemy.vuln_until = float(s.elapsed) + DIVE_VULN_TIME
		var share := DIVE_DAMAGE if not target.is_empty() and int(enemy.id) == int(target.id) else DIVE_SPLASH
		s.Effects.hit(s, "su_swarm_dive", enemy, attack * share, true, true, "blast")
	s.effect.emit("blast", at, Vector2.ZERO, DIVE_RADIUS)
	s.event.emit("blast")

func dive_position() -> Vector2:
	if dive.is_empty(): return Vector2.INF
	var t := float(dive.t)
	if t <= DIVE_OUT: return Vector2(dive.from).lerp(dive.to, t / DIVE_OUT)
	var back := clampf((t - DIVE_OUT) / (DIVE_AWAY - DIVE_OUT), 0.0, 1.0)
	return Vector2(dive.to).lerp(s.Effects.drone_position(s, 0, maxi(1, drone_count() + 1)), back)

# --- 방어 드론 -------------------------------------------------------------------------------------------
func _step_guards(dt: float) -> void:
	if guards.is_empty():
		for k in GUARDS: guards.append({"pos": Vector2(s.player), "blocks": GUARD_BLOCKS, "rebuild": 0.0, "task": -1})
	for guard: Dictionary in guards:
		if int(guard.blocks) <= 0:
			guard.rebuild = float(guard.rebuild) - dt
			if float(guard.rebuild) <= 0.0:
				guard.blocks = GUARD_BLOCKS
				guard.pos = Vector2(s.player)
		guard.task = -1
	# The threats: shots that pass the ship within the next GUARD_LOOKAHEAD s, the most urgent first.
	var centre: Vector2 = s.hit_center()
	var reach: float = s.hit_radius() + 14.0
	var threats: Array = []
	for index in s.hostile.size():
		var shot: Dictionary = s.hostile[index]
		var v := Vector2(shot.velocity)
		var speed_sq := v.length_squared()
		if speed_sq < 1.0: continue
		var rel: Vector2 = Vector2(shot.pos) - centre
		var t := clampf(-rel.dot(v) / speed_sq, 0.0, GUARD_LOOKAHEAD)
		if (rel + v * t).length() > reach + float(shot.get("radius", 5.0)) or rel.dot(v) >= 0.0: continue
		threats.append([t, index, float(shot.get("damage", 1.0))])
	threats.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	# One guard a shot: the one that gets in front of it soonest; a guard down to its last block keeps to the lesser shots while
	# another can take the big one.
	var heaviest := 0.0
	for threat: Array in threats: heaviest = maxf(heaviest, float(threat[2]))
	for threat: Array in threats:
		var shot: Dictionary = s.hostile[int(threat[1])]
		var meet: Vector2 = Vector2(shot.pos).lerp(centre, 0.45)
		var best: Dictionary = {}
		var best_cost := INF
		for guard: Dictionary in guards:
			if int(guard.blocks) <= 0 or int(guard.task) >= 0: continue
			var cost: float = Vector2(guard.pos).distance_to(meet) / GUARD_SPEED
			if int(guard.blocks) == 1 and float(threat[2]) >= heaviest * 0.99 and threats.size() > 1: cost += 0.5
			if cost < best_cost:
				best_cost = cost
				best = guard
		if best.is_empty(): break
		best.task = int(threat[1])
		best.goal = meet
	var free_slot := 0
	for guard: Dictionary in guards:
		if int(guard.blocks) <= 0: continue
		var goal: Vector2
		if int(guard.task) >= 0: goal = Vector2(guard.goal)
		else:
			goal = Vector2(s.player) + Vector2.from_angle(Vector2(s.aim).angle() + float(free_slot) * TAU / float(GUARDS)) * GUARD_RING
			free_slot += 1
		guard.pos = Vector2(guard.pos).move_toward(goal, GUARD_SPEED * dt)
	# A guard touching a shot takes it.
	for guard: Dictionary in guards:
		if int(guard.blocks) <= 0: continue
		for shot: Dictionary in s.hostile.duplicate():
			if Vector2(shot.pos).distance_to(guard.pos) > GUARD_CATCH + float(shot.get("radius", 5.0)): continue
			s.hostile.erase(shot)
			guard.blocks = int(guard.blocks) - 1
			s.effect.emit("shard_block", guard.pos, Vector2.ZERO, 16.0)
			if int(guard.blocks) <= 0:
				guard.rebuild = GUARD_REBUILD
				s.effect.emit("blast", guard.pos, Vector2.ZERO, 22.0)
				break

# --- 비드론 (BeeDrone, SU 4) & 하이브 마인드 (SU 5) -----------------------------------------------------------
func bee_target_count() -> int:
	return maxi(1, roundi(float(drone_count()) * 0.5))

func _step_bees(dt: float) -> void:
	var want := bee_target_count()
	while bee_drones.size() < want:
		bee_drones.append({"pos": Vector2(s.player), "state": "seek", "target_id": 0, "inject_t": 0.0})
	while bee_drones.size() > want:
		bee_drones.pop_back()
	var now := float(s.elapsed)
	# Advance active bee poison on enemies
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0: continue
		var left := float(enemy.get("bee_poison_left", 0.0))
		if left <= 0.0: continue
		enemy.bee_poison_left = maxf(0.0, left - dt)
		var t := float(enemy.get("bee_poison_tick", 0.0)) + dt
		while t >= BEE_POISON_TICK and enemy.hp > 0:
			t -= BEE_POISON_TICK
			var boss := int(enemy.kind) in [13, 14, 24, 26]
			var share := BEE_POISON_BOSS_SHARE if boss else BEE_POISON_SHARE
			s.Effects.hit(s, "su_swarm_bee", enemy, float(enemy.max_hp) * share, false, true, "burn")
		enemy.bee_poison_tick = t
	# Move each BeeDrone
	for k in bee_drones.size():
		var bee: Dictionary = bee_drones[k]
		var target := _find(int(bee.target_id))
		if target.is_empty() or now < float(target.get("bee_poison_cd_until", -1.0)):
			bee.state = "seek"
			bee.inject_t = 0.0
			target = _pick_bee_target(Vector2(bee.pos), now)
			bee.target_id = int(target.get("id", 0)) if not target.is_empty() else 0
		if target.is_empty():
			var orbit: Vector2 = Vector2(s.player) + Vector2.from_angle(now * 2.2 + float(k) * TAU / float(maxi(1, bee_drones.size()))) * 42.0
			bee.pos = Vector2(bee.pos).move_toward(orbit, BEE_SPEED * dt)
			continue
		var tpos := Vector2(target.pos)
		if String(bee.state) == "inject":
			bee.pos = tpos + Vector2.from_angle(now * 8.0 + float(k)) * (float(target.radius) + 6.0)
			bee.inject_t = float(bee.inject_t) + dt
			if float(bee.inject_t) >= BEE_INJECT_TIME:
				_apply_bee_poison(target, now)
				bee.state = "seek"
				bee.target_id = 0
				bee.inject_t = 0.0
		else:
			bee.pos = Vector2(bee.pos).move_toward(tpos, BEE_SPEED * dt)
			if Vector2(bee.pos).distance_to(tpos) <= float(target.radius) + 12.0:
				bee.state = "inject"
				bee.inject_t = 0.0

func _pick_bee_target(from: Vector2, now: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		if now < float(enemy.get("bee_poison_cd_until", -1.0)): continue
		if not s.field.has_point(enemy.pos): continue
		var d := from.distance_squared_to(Vector2(enemy.pos))
		if d < best_d:
			best_d = d
			best = enemy
	return best

func _apply_bee_poison(enemy: Dictionary, now: float) -> void:
	enemy.bee_poison_left = BEE_POISON_TIME
	enemy.bee_poison_tick = 0.0
	enemy.bee_poison_cd_until = now + BEE_POISON_CD
	var boss := int(enemy.kind) in [13, 14, 24, 26]
	if not boss:
		enemy.bee_poison_until = now + BEE_POISON_TIME
		enemy.seal_until = maxf(float(enemy.get("seal_until", -1.0)), now + BEE_POISON_TIME)
		enemy.seal_length = maxf(float(enemy.get("seal_length", 0.0)), BEE_POISON_TIME)
		s.ShipKits._interrupt_attacks(s, enemy)
	s.effect.emit("blast", Vector2(enemy.pos), Vector2.ZERO, float(enemy.radius) + 18.0)

func _step_hive_zones(dt: float) -> void:
	for i in range(hive_zones.size() - 1, -1, -1):
		var z: Dictionary = hive_zones[i]
		z.life = float(z.life) - dt
		if float(z.life) <= 0.0:
			hive_zones.remove_at(i)
			continue
		var zp := Vector2(z.pos)
		var zr := float(z.radius)
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or bool(enemy.get("hive_marked", false)) or s.Hack.is_hacked(enemy): continue
			if zp.distance_to(Vector2(enemy.pos)) <= zr + float(enemy.radius):
				enemy.hive_marked = true

# --- 레이저 드론 -----------------------------------------------------------------------------------------
func laser_position(index: int) -> Vector2:
	return Vector2(s.player) + Vector2.from_angle(float(s.elapsed) * 0.9 + float(index) * PI) * LASER_RING

func _step_lasers(dt: float) -> void:
	laser_timer -= dt
	if laser_timer > 0.0: return
	var target := _target()
	if target.is_empty(): return
	laser_timer = LASER_EVERY / maxf(0.1, drone_rate())
	for k in LASER_DRONES:
		var from := laser_position(k)
		var direction: Vector2 = from.direction_to(target.pos)
		var field: Rect2 = s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)
		var length: float = float(s.Synergy.ray_exit(field, from, direction)[0])
		var shot := {"crit": false, "damage": 0.0, "radius": 4.0, "hit": {}, "pierce": 999, "age": 0.0, "velocity": direction * 300.0, "beam_hit": {}, "drone": true, "src": "perk_swarm_lasers"}
		var amount: float = s.attack_damage() * LASER_DAMAGE * s.Synergy.summon_scale(s)
		s.Synergy._beam_segment(s, from, direction, length, amount, shot, [0])
		s.Synergy._add_beam(s, from, from + direction * length, amount, shot, LASER_LINGER)
	s.event.emit("laser")

# --- 군단 희생 -------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_swarm_sacrifice") or float(s.elapsed) < sacrifice_ready_at: return false
	var count := mini(7, int(s.stat("drone")))
	if count <= 0: return false
	sacrifice_ready_at = float(s.elapsed) + SACRIFICE_RECHARGE
	var attack: float = s.attack_damage() * SACRIFICE_DAMAGE * s.Synergy.summon_scale(s)
	for k in count:
		var at: Vector2 = s.Effects.drone_position(s, k, count)
		for enemy: Dictionary in s.enemies:
			if enemy.hp > 0 and not bool(enemy.get("untargetable", false)) and Vector2(enemy.pos).distance_to(at) < SACRIFICE_RADIUS + float(enemy.radius):
				s.Effects.hit(s, "perk_swarm_sacrifice", enemy, attack, true, true, "blast")
		s.effect.emit("enemy_explosion", at, Vector2.ZERO, SACRIFICE_RADIUS * 0.6)
	s.stats["drone"] = s.stat("drone") - float(count)
	rebuild_left = count
	rebuild_timer = SACRIFICE_REBUILD
	s.hp = maxf(1.0, float(s.max_hp) * 0.5)
	s._revived()
	return true

# --- 군단 호출 -------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	ult_time = ULT_TIME + s.meta_trait("ult_dur")

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	if ult_time > 0.0: return
	# The final charge: every drone of the swarm (doubled) hits an enemy, the nearest first.
	var count := mini(14, mini(7, int(s.stat("drone"))) * 2)
	var foes: Array = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and not bool(enemy.get("untargetable", false)) and not s.Hack.is_hacked(enemy): foes.append(enemy)
	if foes.is_empty(): return
	foes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(s.player).distance_squared_to(a.pos) < Vector2(s.player).distance_squared_to(b.pos))
	var attack: float = s.attack_damage() * ULT_CHARGE * s.Synergy.summon_scale(s) * (1.0 + s.meta_trait("ult_power"))
	for k in count:
		var enemy: Dictionary = foes[k % foes.size()]
		if enemy.hp <= 0: continue
		var from: Vector2 = s.Effects.drone_position(s, k, count)
		s.Effects.hit(s, "ult", enemy, attack, true, true, "blast")
		s.effect.emit("swarm_charge", from, Vector2(enemy.pos), 8.0)
	s.shake.emit(5.0, 0.3)

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ULT_TIME

func _find(id: int) -> Dictionary:
	for enemy: Dictionary in s.enemies:
		if int(enemy.id) == id and enemy.hp > 0: return enemy
	return {}

# --- drawing -------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	var time := float(s.elapsed)
	for k in minis.size():
		var at := mini_position(k)
		var fade: float = clampf(float(minis[k].life) / 1.0, 0.3, 1.0)
		CompanionArt.drone(canvas, at, Vector2.from_angle(time * 1.9 + float(minis[k].seed) + PI * 0.5), time + float(k), glows, 6.0 * fade)
	if not dive.is_empty():
		var at := dive_position()
		var heading: Vector2 = Vector2(dive.from).direction_to(dive.to) if float(dive.t) <= DIVE_OUT else at.direction_to(s.player)
		canvas.draw_line(at - heading * 22.0, at, Color(1.0, 0.75, 0.35, 0.7), 4.0, false)
		CompanionArt.drone(canvas, at, heading, time, glows, 10.0)
	for k in guards.size():
		var guard: Dictionary = guards[k]
		if int(guard.blocks) <= 0: continue
		var at := Vector2(guard.pos)
		# A guard drone: a small hexagonal shield plate, one bar of light a block left.
		var plate := PackedVector2Array()
		for i in 6: plate.append(at + Vector2.from_angle(float(i) * TAU / 6.0 + time) * 8.0)
		canvas.draw_colored_polygon(plate, Color(0.35, 0.75, 1.0, 0.55))
		plate.append(plate[0])
		canvas.draw_polyline(plate, Color(0.85, 0.97, 1.0, 0.95), 1.4, false)
		for b in int(guard.blocks): canvas.draw_line(at + Vector2(-5.0 + 5.0 * float(b), 11.0), at + Vector2(-3.0 + 5.0 * float(b), 11.0), Color(0.6, 1.0, 0.8, 0.95), 2.0, false)
		glows.append([at, 16.0, Color(0.4, 0.8, 1.0, 0.25)])
	if _perk("perk_swarm_lasers"):
		for k in LASER_DRONES:
			var at := laser_position(k)
			CompanionArt.drone(canvas, at, Vector2(s.aim), time + 0.5 * float(k), glows, 11.0)
			canvas.draw_circle(at, 3.0, Color(1.0, 0.4, 0.5, 0.95))
	for bee: Dictionary in bee_drones:
		var bp := Vector2(bee.pos)
		canvas.draw_circle(bp, 6.0, Color(0.95, 0.85, 0.15, 0.92))
		canvas.draw_circle(bp, 3.0, Color(0.2, 0.95, 0.35, 0.95))
		glows.append([bp, 14.0, Color(0.55, 1.0, 0.25, 0.35)])
	for z: Dictionary in hive_zones:
		var fade := clampf(float(z.life) / 0.8, 0.0, 1.0)
		canvas.draw_circle(Vector2(z.pos), float(z.radius), Color(0.95, 0.72, 0.12, 0.10 * fade))
		canvas.draw_arc(Vector2(z.pos), float(z.radius), 0.0, TAU, 36, Color(1.0, 0.82, 0.2, 0.7 * fade), 2.0, true)
