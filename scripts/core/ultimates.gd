extends RefCounted
## Ultimates (user request 2026-10-16). Charge: 0.7 per second flying, 1.4 per kill, 25 per boss; fired with Space.
##   오리온  역행        : (2026-10-22, was 재정비) the ship flies back along its last 5 s in 0.6 s, like Tracer's Recall, and
##                         comes back with the health, shield, stamina and parry cooldown it had then (never worse than now);
##                         on arrival 1 s invincible, enemies close by pushed away and enemy shots close by wiped.
##   플레어  태양 폭발    : a huge blast hurts everything on screen and sets it burning for 8 s; the burning spread when one dies.
##   스플리터 번개 폭풍    : for 3 s lightning keeps striking random enemies (three every 0.15 s), stunning them.
##   타이탄  철벽 요새    : 6 s in which nothing can hurt the ship; the damage it would have taken is stored and goes out as a shockwave.
##   스위프트 절대영도    : 5 s in which every enemy, enemy shot and boss attack stands still (bosses too).
##   피어서  절대 균열    : a field at the ship's position (it stays there) that cuts enemies' maximum health by 5% every 0.25 s down to
##                         -50% (-25% for bosses) and returns 1 health to the ship for each enemy cut per tick.
## All timers live on the run state (`ult_*`) and are advanced by `step`.

const MAX := 100.0
const PASSIVE_RATE := 0.7
const KILL_CHARGE := 1.4
const BOSS_CHARGE := 25.0

const GUARD_TIME := 4.0
## 철벽 요새's charge (user request 2026-10-22): the stored damage as a share of the ship's maximum health; 100% = its max health.
## The shockwave grows with it up to FORTRESS_CAP (150%): it used to be unlimited (16,000 by tanking on purpose).
const FORTRESS_CAP := 1.5
const REWIND_TIME := 0.6
const REWIND_SPAN := 5.0
const REWIND_STEP := 0.05
const REWIND_PUSH := 260.0
const FIRE_TIME := 8.0
const STORM_TIME := 3.0
const FORTRESS_TIME := 6.0
const FREEZE_TIME := 5.0
const ZONE_TIME := 4.0
const ZONE_RADIUS := 300.0
const ZONE_TICK := 0.25
const ZONE_CUT := 0.05
const ZONE_CAP := 0.5

static func activate(s: RefCounted, ship_id: String) -> void:
	match ship_id:
		"flare": _flare(s)
		"splitter": s.ult_storm = STORM_TIME; s.ult_storm_tick = 0.0
		"titan": s.ult_fortress = FORTRESS_TIME; s.ult_absorbed = 0.0
		"swift": s.ult_freeze = FREEZE_TIME
		"piercer": s.ult_zone = {"pos": s.player, "radius": ZONE_RADIUS, "life": ZONE_TIME, "tick": 0.0}
		_: _orion(s)
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 300.0 if ship_id != "flare" else 700.0)
	s.shake.emit(8.0, 0.5)

## What the rewind brings back, sampled every REWIND_STEP while flying (RunState.tick).
static func snapshot(s: RefCounted) -> Dictionary:
	return {"pos": Vector2(s.player), "hp": float(s.hp), "shield": float(s.shield), "shield_lock": float(s.shield_lock), "stamina": float(s.stamina), "parry_cd": float(s.parry_cd)}

## Records the ship's state for the rewind (only the 오리온 needs it, but it is cheap).
static func record(s: RefCounted, dt: float) -> void:
	if s.dying or s.ult_rewind > 0.0: return
	s.rewind_clock += dt
	if s.rewind_clock < REWIND_STEP: return
	s.rewind_clock = 0.0
	s.rewind_log.append(snapshot(s))
	while s.rewind_log.size() > int(REWIND_SPAN / REWIND_STEP): s.rewind_log.pop_front()

static func _orion(s: RefCounted) -> void:
	if s.rewind_log.is_empty(): s.rewind_log.append(snapshot(s))
	var path: Array = [Vector2(s.player)]
	for i in range(s.rewind_log.size() - 1, -1, -1): path.append(Vector2(s.rewind_log[i].pos))
	s.rewind_path = path
	s.ult_rewind = REWIND_TIME
	s.invincible = maxf(s.invincible, REWIND_TIME + 0.05)
	s.dash_time = 0.0
	s.destination = Vector2.INF
	s.velocity = Vector2.ZERO

## The flight back: the ship follows its recorded path from now to 5 s ago, faster at the start and slowing into the end.
static func _rewind_step(s: RefCounted, dt: float) -> void:
	s.ult_rewind = maxf(0.0, s.ult_rewind - dt)
	var path: Array = s.rewind_path
	if path.size() > 1:
		var u: float = 1.0 - float(s.ult_rewind) / REWIND_TIME
		var eased: float = 1.0 - pow(1.0 - u, 2.0)
		var f: float = eased * float(path.size() - 1)
		var i := mini(int(f), path.size() - 2)
		s.player = Vector2(path[i]).lerp(Vector2(path[i + 1]), f - float(i))
	s.invincible = maxf(s.invincible, 0.05)
	if s.ult_rewind <= 0.0: _rewind_arrive(s)

static func _rewind_arrive(s: RefCounted) -> void:
	var back: Dictionary = s.rewind_log[0] if not s.rewind_log.is_empty() else snapshot(s)
	var bounds: Rect2 = s.player_bounds()
	s.player = Vector2(back.pos).clamp(bounds.position, bounds.end) # the field may have changed since
	s.BossSpecial.constrain_player(s)
	s.hp = clampf(maxf(s.hp, float(back.hp)), 0.0, s.max_hp)
	s.shield = clampf(maxf(s.shield, float(back.shield)), 0.0, s.stat("shield"))
	s.shield_lock = minf(s.shield_lock, float(back.shield_lock))
	s.stamina = clampf(maxf(s.stamina, float(back.stamina)), 0.0, s.max_stamina())
	s.parry_cd = minf(s.parry_cd, float(back.parry_cd))
	s.invincible = maxf(s.invincible, 1.0)
	# Enemies close by are pushed out of the way (bosses stand), enemy shots close by are gone.
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or int(enemy.kind) in [13, 14]: continue
		var offset: Vector2 = Vector2(enemy.pos) - Vector2(s.player)
		var distance: float = offset.length()
		if distance > REWIND_PUSH + float(enemy.radius): continue
		var away := offset.normalized() if distance > 0.01 else Vector2.UP
		enemy.pos = Vector2(enemy.pos) + away * (REWIND_PUSH + float(enemy.radius) - distance) * 0.7
		enemy.velocity = Vector2(enemy.get("velocity", Vector2.ZERO)) + away * 260.0
	for bullet: Dictionary in s.hostile.duplicate():
		if s.player.distance_to(bullet.pos) < REWIND_PUSH * 0.85: s.hostile.erase(bullet)
	s.rewind_log.clear()
	s.rewind_path = []
	s.effect.emit("rewind_arrive", s.player, Vector2.ZERO, REWIND_PUSH)
	s.shake.emit(5.0, 0.3)

static func _flare(s: RefCounted) -> void:
	s.ult_fire = FIRE_TIME
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0: continue
		var boss: bool = int(enemy.kind) in [13, 14]
		s.Effects.hit(s, "ult", enemy, s.attack_damage() * (6.0 if boss else 20.0), true, true, "burn")
		enemy.burn = maxf(float(enemy.get("burn", 0.0)), float(enemy.max_hp) * (0.01 if boss else 0.03))
		enemy.burn_time = FIRE_TIME

## Advances every running ultimate (called each tick).
static func step(s: RefCounted, dt: float) -> void:
	if s.ult_rewind > 0.0: _rewind_step(s, dt)
	record(s, dt)
	s.ult_guard = maxf(0.0, s.ult_guard - dt)
	s.ult_fire = maxf(0.0, s.ult_fire - dt)
	s.ult_freeze = maxf(0.0, s.ult_freeze - dt)
	if s.ult_storm > 0.0:
		s.ult_storm -= dt
		s.ult_storm_tick -= dt
		if s.ult_storm_tick <= 0.0:
			s.ult_storm_tick = 0.15
			_strike(s)
	if s.ult_fortress > 0.0:
		s.ult_fortress -= dt
		if s.ult_fortress <= 0.0: _fortress_burst(s)
	if not s.ult_zone.is_empty():
		var zone: Dictionary = s.ult_zone
		zone.life = float(zone.life) - dt
		zone.tick = float(zone.tick) - dt
		if zone.tick <= 0.0:
			zone.tick = ZONE_TICK
			_cut(s, zone)
		if zone.life <= 0.0: s.ult_zone = {}

## 번개 폭풍: three random enemies on screen are struck.
static func _strike(s: RefCounted) -> void:
	var targets: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and Rect2(0, 78, 1280, 642).has_point(enemy.pos): targets.append(enemy)
	for i in mini(3, targets.size()):
		var pick: int = s.rng.randi_range(0, targets.size() - 1)
		var enemy: Dictionary = targets[pick]
		targets.remove_at(pick)
		var boss: bool = int(enemy.kind) in [13, 14]
		s.Effects.hit(s, "ult", enemy, s.attack_damage() * (2.0 if boss else 4.5), true, true, "shock")
		if not boss: enemy.stun_time = maxf(float(enemy.get("stun_time", 0.0)), 0.7)
		s.effect.emit("chain", Vector2(enemy.pos.x + s.rng.randf_range(-60.0, 60.0), 70.0), enemy.pos, 0.0)
	if not targets.is_empty() or s.ult_storm_tick > 0.0: s.shake.emit(2.5, 0.12)

## 0.. FORTRESS_CAP: the stored damage over the ship's maximum health.
static func fortress_charge(s: RefCounted) -> float:
	return minf(FORTRESS_CAP, float(s.ult_absorbed) / maxf(1.0, float(s.max_hp)))

## The shockwave's damage per enemy: 10x attack, plus up to 1.5x max health x2 of what was held off (so the cap follows the ship's
## health, the 타이탄's strength, instead of whatever it soaked).
static func fortress_power(s: RefCounted) -> float:
	return s.attack_damage() * 10.0 + fortress_charge(s) * float(s.max_hp) * 2.0

## 철벽 요새 ends: the damage it held off goes out as a shockwave.
static func _fortress_burst(s: RefCounted) -> void:
	var power: float = fortress_power(s)
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and s.player.distance_to(enemy.pos) < 480.0 + float(enemy.radius):
			s.Effects.hit(s, "ult", enemy, power * (0.3 if int(enemy.kind) in [13, 14] else 1.0), true, true, "blast")
	s.hostile.clear()
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 480.0)
	s.shake.emit(10.0, 0.6)
	s.ult_absorbed = 0.0

## 절대 균열: every tick cuts the maximum health of the enemies inside by 5% of their original, down to -50% (-25% for bosses), and gives
## the ship 1 health for each enemy cut.
static func _cut(s: RefCounted, zone: Dictionary) -> void:
	var healed := 0
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0: continue
		if enemy.pos.distance_to(zone.pos) > float(zone.radius) + float(enemy.radius): continue
		var boss: bool = int(enemy.kind) in [13, 14]
		var cap: float = ZONE_CAP * (0.5 if boss else 1.0)
		var origin: float = float(enemy.get("ult_origin", enemy.max_hp))
		enemy.ult_origin = origin
		var cut: float = float(enemy.get("ult_cut", 0.0))
		if cut >= cap - 0.0001: continue
		var step: float = minf(ZONE_CUT, cap - cut)
		var amount: float = origin * step
		enemy.ult_cut = cut + step
		enemy.max_hp = maxf(1.0, float(enemy.max_hp) - amount)
		enemy.hp = float(enemy.hp) - amount
		enemy.ghost = float(enemy.hp)
		s.damaged.emit(enemy.pos, amount, "drain", int(enemy.id), enemy.hp <= 0)
		healed += 1
	if healed > 0: s.heal(float(healed))
