extends "res://scripts/ships/ship_module.gd"
## 리퍼 (scythes, 흡수 attribute, an achievement ship; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11). Every attack throws a
## scythe (more with shot-count cards) at the target; it stays where it lands until called back (PC: right click; mobile: the ship
## button), at most CAP of them lying on the field: when a throw has landed and more than CAP lie there, the ones that would do least
## where they lie (fewest enemies in and coming in) fly back until CAP remain (user: 9 lying, 9 more thrown -> 8 come back as soon
## as they land). The throw, the landing and the way back each deal INSTANT of a scythe's hit at once to what they touch (a quick
## recall: 90% in instants alone), and every touch, and every moment in a lying scythe, sets the enemy bleeding: BLEED of the hit
## every BLEED_TICK s for BLEED_TIME s (refreshed, never longer; one bleed per enemy).
##   Trait 처형: a hit that leaves an enemy at or under the execution line kills it at once and heals the ship 1% of its maximum
##     health. The line is 10% (`exec_base` in ships.gd) plus the execution cards, up to 60%; bosses up to 10% (also the boss-like
##     차원 추격자 and 보물 운석): a boss's bar ends as if emptied (the final boss evolves into phase 3; the last bar is a kill).
##   Start upgrades: (1) 처형 집행자: lines up to 80% / bosses 20%; (2) 영혼 수확: every execution charges 1% of the ultimate;
##     (3) 숨통 끊기: +1.5% damage to a boss per 1% of its health it has lost (no cap).
##   Ultimate 처형의 시간 ULT_TIME s: left clicks throw big red execution scythes, one at a time (ULT_SCYTHES): every ordinary enemy
##     they touch is executed; a boss takes 10% of its maximum health once per scythe plus 300% of a scythe's instants and bleed. A
##     landed one fades after RED_STAY s; those not thrown when the time ends are gone.
##   Perks: 회전 낫 (lying scythes +30% area), 피의 계약 (an execution heals 3%, maximum health -10%), 낫 폭풍 (up to 15 lying, the
##     way back hits twice as hard), 죽음 회피 (a fatal hit: every enemy at its execution line is executed -- each heals -- and the
##     ship comes back at half health; every 120 s).

const HIT := 1.8 # x attack: a scythe's hit (the user's "원래 데미지"); the instants and the bleed are shares of it
const INSTANT := 0.3
const BLEED := 0.075
const BLEED_TICK := 0.2
const BLEED_TIME := 3.0
const THROW_RATE := 0.8 # read like ShipKits rates: 2 x this throws a second before cards
const THROW_SPEED := 820.0
const RETURN_SPEED := 1000.0
const FLIGHT_RADIUS := 16.0
const AREA := 40.0
const SPREAD := 46.0 # px between the scythes of one throw
const LIE_CHECK := 0.1 # a lying scythe looks at what is in it this often
const CAP := 10
const MAX_THROW := 10 # user: "9개를 한번에" -- up to the field's ten
const FOLLOW_GAP := 0.08 # 연속 사격: the next throw this much later, at the next enemy

const EXEC_CAP := 0.6
const EXEC_CAP_BOSS := 0.1
const EXEC_CAP_UP := 0.8
const EXEC_CAP_BOSS_UP := 0.2
const EXEC_HEAL := 0.01
const SOUL_CHARGE := 1.0
const BOSS_RAMP := 1.5
const BOSSLIKE := [24, 26] # 보물 운석, 차원 추격자: the boss line, never executed by the red scythe

const ULT_TIME := 10.0
const ULT_SCYTHES := 3
const ULT_SCYTHES_FEAST := 5
const RED_SPEED := 1150.0
const RED_FLIGHT := 28.0
const RED_AREA := 66.0
const RED_STAY := 1.0
const RED_FADE := 0.5
const RED_BOSS_CUT := 0.05 # user rework: 5% max HP per red scythe (was 10%)
const RED_SHARE := 3.0

const ORBIT_TIME := 1.2
const ORBIT_RADIUS := 78.0
const ORBIT_SPIN := 9.0
const ORBIT_HIT_GAP := 0.25
const FEAST_ULT_CHARGE := 1.30
const FEAST_DAMAGE_MULT := 1.35
const FEAST_SIZE_MULT := 1.30
const FEAST_SPEED_MULT := 1.40

const SPIN_AREA := 1.3
const BLOOD_HEAL := 0.03
const BLOOD_HP := 0.9
const STORM_CAP := 15
const STORM_RETURN := 2.0
const EVADE_RECHARGE := 120.0
const EVADE_HEALTH := 0.5

const EXCLUDED := ["homing", "pierce", "rebound", "knockback"]

const ALIVE_CHECK := 0.5
const NEAR_BAND := 90.0 # enemies this close to a lying scythe count a little toward its worth

const TONE := Color(0.74, 0.46, 1.0)
const RED_TONE := Color(1.0, 0.2, 0.3)

enum { OUT, LYING, ORBIT, BACK, FADING }

var scythes: Array = [] # {id, state, pos, to, hit, seen, volley, spin, red, share, life, cut, lay_at, check, gone}
var bleeding: Array = [] # the enemies with a bleed running
var follow_ups: Array = [] # 연속 사격's later throws: {at, from_id, share}
var throw_timer := 0.0
var ult_time := 0.0
var red_left := 0
var evade_ready_at := 0.0
var _serial := 0
var _volley := 0
var _recall_serial := 0
var _blood_cut := false
var _foes: Array = [] # this frame's enemies and boss cores
var _alive_clock := 0.0 # the bleed list drops enemies gone from the field (removed alive) every ALIVE_CHECK s

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func ult_charge_factor() -> float:
	return FEAST_ULT_CHARGE if _upgrade("su_reaper_feast") else 1.0

func _red_size_mult() -> float:
	return FEAST_SIZE_MULT if _upgrade("su_reaper_feast") else 1.0

func _red_speed_mult() -> float:
	return FEAST_SPEED_MULT if _upgrade("su_reaper_feast") else 1.0

func _red_dmg_mult() -> float:
	return FEAST_DAMAGE_MULT if _upgrade("su_reaper_feast") else 1.0

func own_gun() -> bool:
	return true

func excluded(card: Dictionary) -> bool:
	return String(card.get("effect", "")) in EXCLUDED

func cap_count() -> int:
	var base := STORM_CAP if _perk("perk_reaper_storm") else CAP
	return base + (2 if s.meta_trait("mech_1") > 0.0 else 0)

func throw_count() -> int:
	return mini(MAX_THROW, 1 + int(s.stat("shots")) + (2 if s.active_buffs.has("triple") else 0)) # 다중 사격 pickup: +2 as on a volley

func hit_damage() -> float:
	return float(s.attack_damage()) * HIT * (1.0 + 0.35 * s.stat("plasma"))

func area() -> float:
	return AREA * float(s.bullet_size_factor()) * (SPIN_AREA if _perk("perk_reaper_spin") else 1.0)

func flight_radius() -> float:
	return FLIGHT_RADIUS * float(s.bullet_size_factor())

func throw_interval() -> float:
	return 1.0 / (2.0 * float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)) * float(s.Synergy.focus_rate_factor(s)) * THROW_RATE * float(s.ShipKits.rate_factor(s)))

func lying_count() -> int:
	var count := 0
	for one: Dictionary in scythes:
		if int(one.state) == LYING and not bool(one.red): count += 1
	return count

func _field() -> Rect2:
	return s.bounce_box if s.bounce_box.has_area() else Rect2(s.field)

# --- throwing ---------------------------------------------------------------------------------------------------------
func fire(target: Dictionary, _dt: float) -> void:
	if throw_timer > 0.0: return
	throw_timer = throw_interval()
	_throw(Vector2(target.pos), 1.0)
	s.Hack.on_attack(s, target) # one attack for the hack (its duration, the 해킹 card's count)
	for k in int(s.stat("double_tap")):
		follow_ups.append({"at": float(s.elapsed) + FOLLOW_GAP * float(k + 1), "from_id": int(target.get("id", 0)), "share": float(s.double_tap_damage_factor())})

func _throw(at: Vector2, share: float, red: bool = false) -> void:
	_volley += 1
	var count: int = 1 if red else throw_count()
	var from := Vector2(s.player)
	var heading := from.direction_to(at)
	if heading == Vector2.ZERO: heading = Vector2.UP
	var side := heading.orthogonal()
	var box := _field()
	var ordinary: int = count - (0 if red else mini(count, int(s.barrel_bonus_shots()))) # 쌍열 포신's extra scythes at its share
	for k in count:
		var to: Vector2 = (at + side * (float(k) - float(count - 1) * 0.5) * SPREAD).clamp(box.position, box.end)
		_serial += 1
		scythes.append({"id": _serial, "state": OUT, "pos": from, "to": to, "hit": {}, "seen": {}, "volley": _volley,
			"spin": s.rng.randf() * TAU, "red": red, "share": share * (float(s.barrel_damage_factor()) if k >= ordinary else 1.0), "life": RED_STAY,
			"cut": {}, "lay_at": -1.0, "check": 0.0, "gone": false})
	s.event.emit("shoot")

## 연속 사격: each later throw goes for the enemy nearest the first target (spreading the field), or the first target again.
func _follow_ups() -> void:
	for k in range(follow_ups.size() - 1, -1, -1):
		var next: Dictionary = follow_ups[k]
		if float(next.at) > float(s.elapsed): continue
		follow_ups.remove_at(k)
		if s.dying: continue
		var first := _enemy(int(next.from_id))
		var at: Vector2 = Vector2(first.pos) if not first.is_empty() else Vector2(s.player) + Vector2(s.aim) * 300.0
		var other := _nearest(at, int(next.from_id), 260.0)
		if not other.is_empty(): at = Vector2(other.pos)
		_throw(at, float(next.share))

# --- every tick -------------------------------------------------------------------------------------------------------
func step(dt: float) -> void:
	if s.over: return
	throw_timer -= dt
	if not _blood_cut and _perk("perk_reaper_blood"): _blood_pact()
	_foes = s.enemies + s.boss_cores
	_follow_ups()
	var any_gone := false
	for one: Dictionary in scythes:
		match int(one.state):
			OUT: _fly_out(one, dt)
			LYING: _lie(one, dt)
			ORBIT: _orbit_step(one, dt)
			BACK: _fly_back(one, dt)
			FADING:
				one.life = float(one.life) - dt
				if float(one.life) <= 0.0: one.gone = true
		one.spin = float(one.spin) + dt * (2.2 if int(one.state) == LYING else 11.0)
		if bool(one.gone): any_gone = true
	if any_gone: scythes = scythes.filter(func(one: Dictionary) -> bool: return not bool(one.gone))
	# Safety: nothing in flight and still too many lying (a recall cut a throw short).
	if lying_count() > cap_count() and not scythes.any(func(one: Dictionary) -> bool: return int(one.state) == OUT and not bool(one.red)): _enforce_cap()
	_bleed_step(dt)

func _fly_out(one: Dictionary, dt: float) -> void:
	var from := Vector2(one.pos)
	var to := Vector2(one.to)
	var travel: float = (RED_SPEED * _red_speed_mult() if bool(one.red) else THROW_SPEED) * float(s.velocity_scale()) * dt
	var arrived := from.distance_to(to) <= travel
	var next: Vector2 = to if arrived else from + from.direction_to(to) * travel
	one.pos = next
	_sweep(one, from, next, RED_FLIGHT * _red_size_mult() if bool(one.red) else flight_radius())
	if arrived: _land(one)

func _orbit_step(one: Dictionary, dt: float) -> void:
	one.orbit_left = float(one.get("orbit_left", 0.0)) - dt
	one.orbit_angle = float(one.get("orbit_angle", 0.0)) + ORBIT_SPIN * dt
	var from := Vector2(one.pos)
	var target_pos: Vector2 = Vector2(s.player) + Vector2.from_angle(float(one.orbit_angle)) * ORBIT_RADIUS
	one.pos = from.move_toward(target_pos, RETURN_SPEED * float(s.velocity_scale()) * dt)
	one.orbit_hit_t = float(one.get("orbit_hit_t", 0.0)) - dt
	if float(one.orbit_hit_t) <= 0.0:
		one.orbit_hit_t = ORBIT_HIT_GAP
		one.hit = {}
	_sweep(one, from, Vector2(one.pos), flight_radius())
	if float(one.orbit_left) <= 0.0:
		one.state = BACK
		one.hit = {}

func _fly_back(one: Dictionary, dt: float) -> void:
	var from := Vector2(one.pos)
	var home := Vector2(s.player)
	var travel: float = RETURN_SPEED * float(s.velocity_scale()) * dt
	var arrived := from.distance_to(home) <= travel + 14.0
	var next: Vector2 = home if arrived else from + from.direction_to(home) * travel
	one.pos = next
	_sweep(one, from, next, flight_radius())
	if arrived: one.gone = true

## The enemies (and boss cores) that may be near the segment `a`-`b` widened by `radius`: RunState's shot grid when it matches
## this frame's list (built last tick: GRID_SLACK covers a tick of movement), else all of them.
func _near(a: Vector2, b: Vector2, radius: float) -> Array:
	if s._grid.is_empty() or s._grid_list.size() != _foes.size(): return _foes
	return s._grid_near(a, b, radius)

## Everything the scythe's path from `a` to `b` touches, once a flight.
func _sweep(one: Dictionary, a: Vector2, b: Vector2, radius: float) -> void:
	var heading := a.direction_to(b)
	var hit: Dictionary = one.hit
	for enemy: Dictionary in _near(a, b, radius):
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)): continue
		var p := Vector2(enemy.pos)
		var id := int(enemy.id)
		if hit.has(id): continue
		var reach := radius + float(enemy.radius)
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_squared_to(p) > reach * reach: continue
		hit[id] = true
		_touch(one, enemy, heading)

func _land(one: Dictionary) -> void:
	one.state = LYING
	one.lay_at = float(s.elapsed)
	one.check = LIE_CHECK
	if bool(one.red): one.life = RED_STAY
	_lie_touch(one)
	if bool(one.red): return
	# The whole throw is down: now the scythes that would do least go back until CAP remain.
	var volley := int(one.volley)
	if not scythes.any(func(other: Dictionary) -> bool: return int(other.volley) == volley and int(other.state) == OUT): _enforce_cap()

func _lie(one: Dictionary, dt: float) -> void:
	if bool(one.red):
		one.life = float(one.life) - dt
		if float(one.life) <= 0.0:
			one.state = FADING
			one.life = RED_FADE
			return
	one.check = float(one.check) - dt
	if float(one.check) > 0.0: return
	one.check = LIE_CHECK
	_lie_touch(one)

## What lies in the scythe: the first time an enemy is in it, the landing instant (or the red scythe's touch); every look, its bleed
## is refreshed. The same look prices the scythe for the cap (`worth`): the enemies in it (a boss counts 3) and a little for those
## near it, more when they are heading in; on a tie the older one goes back first.
func _lie_touch(one: Dictionary) -> void:
	var at := Vector2(one.pos)
	var radius: float = RED_AREA * _red_size_mult() if bool(one.red) else area()
	var seen: Dictionary = one.seen
	var worth := float(one.lay_at) * 0.000001
	for enemy: Dictionary in _near(at, at, radius + NEAR_BAND):
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue # a hacked one gets its touch once freed
		var gap: float = at.distance_to(enemy.pos) - float(enemy.radius)
		if gap > radius:
			if gap <= radius + NEAR_BAND and int(enemy.id) > 0:
				var heading_in: bool = Vector2(enemy.get("velocity", Vector2.ZERO)).dot(at - Vector2(enemy.pos)) > 0.0
				worth += (3.0 if int(enemy.kind) in [13, 14] else 1.0) * (0.3 if heading_in else 0.1)
			continue
		if int(enemy.id) > 0: worth += 3.0 if int(enemy.kind) in [13, 14] else 1.0
		var id := int(enemy.id)
		if not seen.has(id):
			seen[id] = true
			_touch(one, enemy, at.direction_to(enemy.pos))
		else:
			_bleed(enemy, bool(one.red))
	one.worth = worth

## One touch of a scythe: the instant and the bleed (the red scythe: an execution, or a boss's cut).
func _touch(one: Dictionary, enemy: Dictionary, heading: Vector2) -> void:
	if s.Hack.is_hacked(enemy): return # a hacked meteor fights for the ship
	if bool(one.red):
		_red_touch(one, enemy, heading)
		return
	var share: float = INSTANT * float(one.share)
	if int(one.state) == BACK:
		if _perk("perk_reaper_storm"): share *= STORM_RETURN
		share *= 1.0 + float(s.meta_trait("mech_recall"))
	_instant(enemy, Vector2(one.pos), heading, share, "main")
	_bleed(enemy, false)
	if _upgrade("su_reaper_orbit") and int(one.state) in [ORBIT, BACK]:
		var rs := int(one.get("recall_serial", 0))
		if rs > 0:
			if int(enemy.get("reap_recall_serial", -1)) != rs:
				enemy.reap_recall_serial = rs
				enemy.reap_recall_hits = 0
			enemy.reap_recall_hits = int(enemy.get("reap_recall_hits", 0)) + 1
			if int(enemy.reap_recall_hits) >= 2 and enemy.hp > 0:
				_detonate_bleed(enemy)

func _detonate_bleed(enemy: Dictionary) -> void:
	var rem_normal := float(enemy.get("reap_time", 0.0))
	var rem_red := float(enemy.get("reap_red", 0.0))
	if rem_normal <= 0.0 and rem_red <= 0.0: return
	var ticks_n := rem_normal / BLEED_TICK
	var ticks_r := rem_red / BLEED_TICK
	var total := hit_damage() * BLEED * (1.0 + float(s.meta_trait("mech_bleed"))) * (ticks_n + ticks_r * RED_SHARE * _red_dmg_mult()) * _boss_bonus(enemy)
	enemy.reap_time = 0.0
	enemy.reap_red = 0.0
	if total > 0.0 and enemy.hp > 0:
		var before := float(enemy.hp)
		s.Effects.hit(s, "su_reaper_orbit", enemy, total, true, true, "drain")
		_after(enemy, before, "su_reaper_orbit")

func _instant(enemy: Dictionary, at: Vector2, heading: Vector2, share: float, source: String) -> void:
	var amount: float = hit_damage() * share
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + s.stat("crit"))
	if crit: amount *= 2.0 + 0.01 * s.stat("crit_dmg")
	if int(enemy.id) < 0:
		s.BossSpecial.hit_core(s, enemy, amount)
		return
	var before := float(enemy.hp)
	if heading == Vector2.ZERO: heading = Vector2.UP
	s.Effects.impact(s, shot({"pos": at, "velocity": heading * 300.0, "damage": amount, "radius": FLIGHT_RADIUS, "hit": {}, "pierce": 0,
		"age": 0.0, "crit": crit, "src": source}), enemy)
	_after(enemy, before, source)

## After one of the ship's own hits (a scythe's instant, a bleed tick): an enemy left at or under its line is executed -- only when
## the hit really landed (a boss shield, a transformation or a hack holding the damage stop it).
func _after(enemy: Dictionary, before: float, source: String) -> void:
	if enemy.hp <= 0 or float(enemy.hp) >= before: return
	var line: float = s.Synergy.execute_line(s, s.stat("execute"), enemy)
	if line > 0.0 and float(enemy.hp) <= float(enemy.max_hp) * line: s.Effects.execute(s, enemy, source)

# --- the bleed --------------------------------------------------------------------------------------------------------
func _bleed(enemy: Dictionary, red: bool) -> void:
	if enemy.hp <= 0 or int(enemy.id) < 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): return
	if not bool(enemy.get("reap_listed", false)):
		# The list holds each enemy once (a timer that just ran out does not count as "not listed").
		enemy.reap_listed = true
		enemy.reap_tick = 0.0
		bleeding.append(enemy)
	if red: enemy.reap_red = BLEED_TIME
	else: enemy.reap_time = BLEED_TIME

func _unlist(enemy: Dictionary, index: int) -> void:
	enemy.reap_listed = false
	enemy.reap_time = 0.0
	enemy.reap_red = 0.0
	bleeding.remove_at(index)

func _bleed_step(dt: float) -> void:
	if bleeding.is_empty(): return
	_alive_clock -= dt
	var alive := {}
	var check := _alive_clock <= 0.0
	if check:
		_alive_clock = ALIVE_CHECK
		for enemy: Dictionary in s.enemies: alive[int(enemy.id)] = true
	for k in range(bleeding.size() - 1, -1, -1):
		var enemy: Dictionary = bleeding[k]
		var normal := float(enemy.get("reap_time", 0.0))
		var red := float(enemy.get("reap_red", 0.0))
		# Gone, out of time, or hacked meanwhile (a hacked meteor fights for the ship: its bleed stops, as a touch would not start one).
		if enemy.hp <= 0 or (check and not alive.has(int(enemy.id))) or (normal <= 0.0 and red <= 0.0) or s.Hack.is_hacked(enemy):
			_unlist(enemy, k)
			continue
		enemy.reap_time = maxf(0.0, normal - dt)
		enemy.reap_red = maxf(0.0, red - dt)
		enemy.reap_tick = float(enemy.get("reap_tick", 0.0)) + dt
		if float(enemy.reap_tick) >= BLEED_TICK:
			enemy.reap_tick = float(enemy.reap_tick) - BLEED_TICK
			var share: float = (1.0 if normal > 0.0 else 0.0) + (RED_SHARE * _red_dmg_mult() if red > 0.0 else 0.0)
			var amount: float = hit_damage() * BLEED * (1.0 + float(s.meta_trait("mech_bleed"))) * share * _boss_bonus(enemy)
			if s.rng.randf() < minf(1.0, 0.05 + s.stat("crit")): amount *= 2.0 + 0.01 * s.stat("crit_dmg")
			var before := float(enemy.hp)
			s.Effects.hit(s, "ult" if red > 0.0 and normal <= 0.0 else "main", enemy, amount, true, true, "drain")
			_after(enemy, before, "main")
		if k < bleeding.size() and is_same(bleeding[k], enemy) and float(enemy.reap_time) <= 0.0 and float(enemy.reap_red) <= 0.0: _unlist(enemy, k)

## Bosses: the 보스 card, and 숨통 끊기 (Effects.impact adds the card itself; damage_factor gives it the rest).
func _boss_bonus(enemy: Dictionary) -> float:
	if not int(enemy.kind) in [13, 14]: return 1.0
	return (1.0 + s.stat("boss")) * _finish(enemy)

func _finish(enemy: Dictionary) -> float:
	if not _upgrade("su_reaper_finish") or not int(enemy.kind) in [13, 14]: return 1.0
	return 1.0 + BOSS_RAMP * clampf(1.0 - float(enemy.hp) / maxf(1.0, float(enemy.max_hp)), 0.0, 1.0)

func damage_factor(_bullet: Dictionary, enemy: Dictionary) -> float:
	return _finish(enemy)

# --- too many lying: the least useful come back --------------------------------------------------------------------------
func _enforce_cap() -> void:
	var lying: Array = []
	for one: Dictionary in scythes:
		if int(one.state) == LYING and not bool(one.red): lying.append(one)
	var extra := lying.size() - cap_count()
	if extra <= 0: return
	# `worth` comes from each scythe's last look (_lie_touch, at most LIE_CHECK s old; a scythe that just landed looked now).
	lying.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("worth", 0.0)) < float(b.get("worth", 0.0)))
	for k in extra: _recall(lying[k])

func _recall(one: Dictionary) -> void:
	if bool(one.red) or int(one.state) == BACK: return
	one.state = BACK
	one.hit = {}

## The ship's button (right click): every scythe out comes back, hitting what it passes.
func ship_action(_at: Vector2) -> bool:
	if s.dying: return false
	var any := false
	_recall_serial += 1
	var orbit_mode := _upgrade("su_reaper_orbit")
	var k := 0
	for one: Dictionary in scythes:
		if bool(one.red) or not int(one.state) in [OUT, LYING]: continue
		one.recall_serial = _recall_serial
		if orbit_mode:
			one.state = ORBIT
			one.orbit_left = ORBIT_TIME
			one.orbit_angle = Vector2(s.player).angle_to_point(Vector2(one.pos)) + float(k) * 0.25
			one.orbit_hit_t = 0.0
			one.hit = {}
			k += 1
		else:
			_recall(one)
		any = true
	if any: s.event.emit("reaper_recall")
	return any

# --- 처형 ----------------------------------------------------------------------------------------------------------------
func execute_cap(boss: bool) -> float:
	if _upgrade("su_reaper_executioner"): return EXEC_CAP_BOSS_UP if boss else EXEC_CAP_UP
	return EXEC_CAP_BOSS if boss else EXEC_CAP

func bosslike(enemy: Dictionary) -> bool:
	return int(enemy.kind) in BOSSLIKE

func on_execute(_enemy: Dictionary) -> void:
	if s.dying: return # the death has begun: no heal into it
	s.heal(float(s.max_hp) * (BLOOD_HEAL if _perk("perk_reaper_blood") else EXEC_HEAL))
	if _upgrade("su_reaper_soul"): s.add_ult(SOUL_CHARGE)

## 피의 계약: maximum health -10%, once, when the perk is taken.
func _blood_pact() -> void:
	_blood_cut = true
	s.max_hp = float(s.max_hp) * BLOOD_HP
	s.hp = minf(float(s.hp), float(s.max_hp))

# --- 처형의 시간 ------------------------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	ult_time = ULT_TIME
	var base_reds := ULT_SCYTHES_FEAST if _upgrade("su_reaper_feast") else ULT_SCYTHES
	red_left = base_reds + int(s.meta_trait("mech_3"))

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	ult_time = maxf(0.0, ult_time - dt)
	if ult_time <= 0.0: red_left = 0 # not thrown in time: gone
	elif red_left <= 0 and not scythes.any(func(one: Dictionary) -> bool: return bool(one.red)): ult_time = 0.0

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ULT_TIME

## A left click while the ultimate runs: one red scythe at the click.
func field_click(at: Vector2) -> bool:
	if ult_time <= 0.0 or red_left <= 0 or s.dying or s.over: return false
	red_left -= 1
	var box := _field()
	_throw(at.clamp(box.position, box.end), 1.0, true)
	return true

func _red_touch(one: Dictionary, enemy: Dictionary, heading: Vector2) -> void:
	if int(enemy.id) < 0:
		s.BossSpecial.hit_core(s, enemy, hit_damage() * INSTANT * RED_SHARE)
		return
	if not (int(enemy.kind) in [13, 14] or bosslike(enemy)):
		s.Effects.execute(s, enemy, "ult")
		return
	# A boss: 10% of its maximum health once per scythe, then a scythe's instant and bleed at 300%.
	var cut: Dictionary = one.cut
	if int(enemy.kind) in [13, 14] and not cut.has(int(enemy.id)):
		cut[int(enemy.id)] = true
		var before := float(enemy.hp)
		var cut_pct := RED_BOSS_CUT + (0.02 if s.meta_trait("mech_3") > 0.0 else 0.0)
		s.Effects.hit(s, "ult", enemy, float(enemy.max_hp) * cut_pct, false, true, "blast") # no burning bonus: the cut is the 5% (+2% Lv.30)
		_after(enemy, before, "ult")
		if enemy.hp <= 0: return
	_instant(enemy, Vector2(one.pos), heading, INSTANT * RED_SHARE * _red_dmg_mult(), "ult")
	_bleed(enemy, true)

# --- 죽음 회피 ------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_reaper_evade") or float(s.elapsed) < evade_ready_at: return false
	evade_ready_at = float(s.elapsed) + EVADE_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * EVADE_HEALTH)
	for enemy: Dictionary in s.enemies.duplicate():
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or not _open(enemy): continue
		var line: float = s.Synergy.execute_line(s, s.stat("execute"), enemy)
		if line > 0.0 and float(enemy.hp) <= float(enemy.max_hp) * line: s.Effects.execute(s, enemy, "perk_reaper_evade")
	s._revived()
	return true

## Whether a boss can be hurt now (not shielded, transforming, in its last stand or awakened).
func _open(enemy: Dictionary) -> bool:
	if not int(enemy.kind) in [13, 14]: return true
	return not (s.BossSpecial.shielded(s, enemy) or s.BossFx.transforming(enemy) or s.BossFinale.active(enemy) or bool(enemy.get("awakened", false)))

# --- helpers ----------------------------------------------------------------------------------------------------------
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

# --- drawing ----------------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	var radius := area()
	for one: Dictionary in scythes:
		var at := Vector2(one.pos)
		var red := bool(one.red)
		var tone: Color = RED_TONE if red else TONE
		var alpha := 1.0
		if int(one.state) == FADING: alpha = clampf(float(one.life) / RED_FADE, 0.0, 1.0)
		if int(one.state) == LYING or int(one.state) == FADING:
			var ring: float = RED_AREA if red else radius
			canvas.draw_circle(at, ring, Color(tone, 0.08 * alpha))
			canvas.draw_arc(at, ring, 0.0, TAU, 36, Color(tone, 0.4 * alpha), 1.5, true)
		var size: float = (34.0 if red else 19.0) * (1.0 if int(one.state) != OUT else 0.9)
		_scythe(canvas, at, float(one.spin), size, tone, alpha, glows)
	if ult_time > 0.0:
		# The red scythes not thrown yet circle the ship.
		var time := float(s.elapsed)
		for k in red_left:
			var at: Vector2 = Vector2(s.player) + Vector2.from_angle(time * 2.4 + float(k) * TAU / float(maxi(1, red_left))) * 38.0
			_scythe(canvas, at, time * 6.0 + float(k), 11.0, RED_TONE, 1.0, glows)

## A crescent blade on a short handle, turning about its middle.
func _scythe(canvas: Node2D, at: Vector2, angle: float, size: float, tone: Color, alpha: float, glows: Array) -> void:
	var points := PackedVector2Array()
	var edge := PackedVector2Array()
	var span := 2.3
	var steps := 10
	for i in steps + 1:
		var t := float(i) / float(steps)
		var a := angle + span * t
		var outer := at + Vector2.from_angle(a) * size
		points.append(outer)
		edge.append(outer)
	for i in range(steps, -1, -1):
		var t := float(i) / float(steps)
		var a := angle + span * t
		var width := size * (0.05 + 0.32 * sin(PI * t))
		points.append(at + Vector2.from_angle(a) * (size - width))
	canvas.draw_line(at + Vector2.from_angle(angle) * size * 0.95, at - Vector2.from_angle(angle) * size * 0.75, Color(0.16, 0.1, 0.22, alpha), maxf(2.0, size * 0.13), true)
	canvas.draw_colored_polygon(points, Color(tone, 0.92 * alpha))
	canvas.draw_polyline(edge, Color(1.0, 0.95, 1.0, 0.85 * alpha), maxf(1.0, size * 0.07), true)
	glows.append([at, size * 2.0, Color(tone, 0.32 * alpha)])
