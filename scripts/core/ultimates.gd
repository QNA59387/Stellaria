extends RefCounted
## Ultimates (user request 2026-10-16). Charge: 0.7 per second flying, 1.4 per kill, 25 per boss; fired with Space.
##   오리온  재정비      : every enemy shot is wiped, 40% health and the shield come back, 4 s of half damage taken.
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

static func _orion(s: RefCounted) -> void:
	s.hostile.clear()
	s.heal(s.max_hp * 0.4)
	s.shield_lock = 0.0
	s.shield = s.stat("shield")
	s.ult_guard = GUARD_TIME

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

## 철벽 요새 ends: the damage it held off goes out as a shockwave.
static func _fortress_burst(s: RefCounted) -> void:
	var power: float = s.attack_damage() * 10.0 + s.ult_absorbed * 2.0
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
