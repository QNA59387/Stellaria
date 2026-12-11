extends RefCounted
## 패링 -- 스위프트's 빙결 반사탄 perk (2026-12-11 user: "우클로 패링 ... 튕겨낸 탄환과 레이저가 유도되어 발사한 적에게").
## Right click opens a WINDOW s parry. While it is open nothing hurts the ship (RunState.hurt). Every enemy shot within PRESS_REACH
## when it opens, and every shot that reaches the ship while it is open, turns into an ice shot that homes on the enemy that fired it
## (that enemy dead: on the living enemy nearest the spot where it died) and freezes what it hits for FREEZE_TIME s (Freeze: +100%,
## three hits break it). A laser that touches the ship in the window sends an ice lance back the same way. A parry that blocked
## nothing waits only FAIL_GAP s instead of COOLDOWN, so it cannot be held down (RunState.tick). A returned shot lands as an
## ordinary hit (on ice already there: +100% and a crack); then it freezes, unless that very hit broke the ice.

const WINDOW := 0.5
const COOLDOWN := 2.0
const FAIL_GAP := 0.5
const PRESS_REACH := 150.0
const CATCH_MARGIN := 30.0 # a shot this close to the ship's hit circle is caught while the window is open
const MAX_RETURNS := 12 # shots sent back per parry; more are only blocked
const SHOT_DAMAGE := 3.0 # x the ship's attack per returned shot
const LASER_DAMAGE := 6.0 # x the ship's attack per returned laser
const BOSS_SHARE := 0.5 # a boss takes half of it (a boss volley can return a dozen shots)
const SPEED := 820.0
const FREEZE_TIME := 1.0
const FALLEN_TIME := 16.0 # death spots are kept as long as an enemy shot can live (Effects.hostile_step drops shots at 16 s)
const FALLEN_CAP := 1024

static func available(s: RefCounted) -> bool:
	return s.stat("perk_frost_parry") > 0.0

## Right click. False when the perk is missing or the parry is still recharging.
static func try(s: RefCounted) -> bool:
	if not available(s) or float(s.parry_cd) > 0.0 or s.over or s.dying or s.paused or float(s.ice_stasis) > 0.0: return false
	s.parry_cd = COOLDOWN
	s.parry_time = WINDOW
	s.parry_landed = false
	s.parry_returns = 0
	s.parry_serial = int(s.parry_serial) + 1
	var centre: Vector2 = s.hit_center()
	for shot: Dictionary in s.hostile.duplicate():
		if Vector2(shot.pos).distance_to(centre) > PRESS_REACH: continue
		s.hostile.erase(shot)
		send_back(s, shot)
	s.event.emit("parry")
	s.effect.emit("parry_flash", s.player, Vector2.ZERO, PRESS_REACH)
	return true

## Called for each enemy shot as it moves (Effects.hostile_step): a shot reaching the ship while the window is open is sent back.
static func catch(s: RefCounted, shot: Dictionary, previous: Vector2) -> bool:
	if float(s.parry_time) <= 0.0 or s.dying: return false
	var reach: float = s.hit_radius() + float(shot.get("radius", 5.0)) + CATCH_MARGIN
	if not s.segment_hits(previous, shot.pos, s.hit_center(), reach): return false
	send_back(s, shot)
	return true

## An enemy shot caught by the parry: an ice shot from where it was, homing on its shooter.
static func send_back(s: RefCounted, shot: Dictionary) -> void:
	s.parry_landed = true
	if int(s.parry_returns) >= MAX_RETURNS: return # blocked only (the parry's own flash shows it)
	s.parry_returns = int(s.parry_returns) + 1
	_spawn(s, Vector2(shot.pos), int(shot.get("owner", -1)), SHOT_DAMAGE, false)

## A laser touched the ship: while the window is open it returns once per parry as an ice lance (the caller still calls hurt(),
## which the window blocks). `hazard` remembers the parry it was returned in. `cut`: the laser stops (a meteor's own beam).
static func laser(s: RefCounted, owner_id: int, hazard: Dictionary) -> bool:
	if float(s.parry_time) <= 0.0 or int(hazard.get("parry_serial", -1)) == int(s.parry_serial): return false
	hazard.parry_serial = int(s.parry_serial)
	s.parry_landed = true
	_spawn(s, Vector2(s.player), owner_id, LASER_DAMAGE, true)
	return true

## A shot sent back from `at` toward enemy `owner_id` (dead: the enemy nearest where it died). `scale` x the ship's attack, or
## `damage` itself when it is not negative. `homing` false: it flies straight at where the target is now (미러's shield outside its
## ultimate). `style` and `freezes` say how it looks and whether it freezes (미러's shards do not).
static func send(s: RefCounted, at: Vector2, owner_id: int, scale: float, lance: bool, style: String = "ice_return", freezes: float = FREEZE_TIME,
		damage: float = -1.0, homing: bool = true, source: String = "perk_frost_parry") -> void:
	var target := _enemy(s, owner_id)
	var home: Vector2 = Vector2(target.pos) if not target.is_empty() else Vector2((s.fallen.get(owner_id, {"pos": at}) as Dictionary).pos)
	if target.is_empty():
		target = nearest(s, home)
		if not target.is_empty(): owner_id = int(target.id)
	var heading: Vector2 = at.direction_to(target.pos) if not target.is_empty() else Vector2.from_angle(s.rng.randf() * TAU)
	if heading == Vector2.ZERO: heading = Vector2.UP
	var shot := {"pos": at, "velocity": heading * SPEED, "damage": damage if damage >= 0.0 else s.attack_damage() * scale, "radius": 9.0 if lance else 6.0,
		"age": 0.0, "hit": {}, "pierce": 0, "src": source, "style": style, "lance": lance, "boss_share": BOSS_SHARE}
	if homing:
		shot.home_id = owner_id
		shot.home_pos = home
	if freezes > 0.0: shot.freezes = freezes
	s.bullets.append(shot)
	s.effect.emit("parry_return", at, at + heading * 40.0, 9.0 if lance else 6.0)

static func _spawn(s: RefCounted, at: Vector2, owner_id: int, scale: float, lance: bool) -> void:
	send(s, at, owner_id, scale, lance)

## Steers a returned ice shot (RunState's bullet loop, instead of Effects.steer): always at its target; a target that died hands
## the shot on to the living enemy nearest the spot it died on; with nobody left the shot flies on and leaves.
static func steer(s: RefCounted, bullet: Dictionary, dt: float) -> void:
	var target := _enemy(s, int(bullet.home_id))
	if target.is_empty():
		target = nearest(s, Vector2(bullet.home_pos))
		if target.is_empty(): return
		bullet.home_id = int(target.id)
	bullet.home_pos = Vector2(target.pos)
	var desired: Vector2 = Vector2(bullet.pos).direction_to(target.pos) * SPEED
	bullet.velocity = Vector2(bullet.velocity).lerp(desired, minf(1.0, dt * 10.0))

## Only the shot's own target can stop it (it passes through every other enemy).
static func may_hit(bullet: Dictionary, enemy: Dictionary) -> bool:
	return not bullet.has("home_id") or int(bullet.home_id) == int(enemy.id)

## Remembers where an enemy died, so a shot returned to it later still knows where to go (RunState's kill loop). Spots older than
## any living enemy shot are dropped.
static func remember(s: RefCounted, enemy: Dictionary) -> void:
	var now := float(s.elapsed)
	s.fallen[int(enemy.id)] = {"pos": Vector2(enemy.pos), "at": now}
	if s.fallen.size() > 32 and int(s.fallen.size()) % 32 == 0:
		for id: int in s.fallen.keys():
			if now - float(s.fallen[id].at) > FALLEN_TIME: s.fallen.erase(id)
	while s.fallen.size() > FALLEN_CAP: s.fallen.erase(s.fallen.keys()[0])

## A shot goes back only to an enemy that fights the ship: never to a hacked meteor (it fights for the ship).
static func _enemy(s: RefCounted, id: int) -> Dictionary:
	if id < 0: return {}
	for enemy: Dictionary in s.enemies:
		if int(enemy.id) == id and enemy.hp > 0 and not bool(enemy.get("untargetable", false)) and not s.Hack.is_hacked(enemy): return enemy
	return {}

static func nearest(s: RefCounted, at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or bool(enemy.get("mine_dead", false)) or s.Hack.is_hacked(enemy): continue
		var d: float = at.distance_squared_to(enemy.pos)
		if d < best_d:
			best_d = d
			best = enemy
	return best
