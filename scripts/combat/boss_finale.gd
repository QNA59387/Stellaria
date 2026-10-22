extends RefCounted
## The final boss's last stand (docs/ai/BOSS_DESIGN.md v2 section 6, W7). When its second bar is
## empty the first time it does not die: health is held at 1 and it cannot be hurt, the world slows
## and flashes, it drifts to the centre of the screen with every hostile shot and hazard cleared,
## and five healing crystals appear round it, tied to it by light. Each living crystal heals 5% of
## the bar (750) every 2 s; the crystals last 10 s. A crystal's health is the player's damage of
## the last 10 s per second times 1.6 (at least 600), so breaking them in turn as fast as possible
## lets 10 heals through (about 50%). Breaking all of them stuns the boss for 3 s (1.5x damage);
## otherwise when they fade it fights on with what it has. Once only: the next empty bar kills it.

const CENTER := Vector2(640, 360)
const MOVE_TIME := 1.6
const CRYSTALS := 5
const RING := 230.0
const HEAL_EVERY := 2.0
const HEAL_SHARE := 0.05
const CRYSTAL_LIFE := 10.0
const CRYSTAL_DPS_FACTOR := 1.6
const CRYSTAL_MIN_HEALTH := 600.0
const STUN_TIME := 3.0
const STUN_MULTIPLIER := 1.5
## Damage history window for the crystal health (seconds) and its sampling step.
const DPS_WINDOW := 10.0
const DPS_STEP := 0.25

## Records the damage dealt so far, for the crystals' health (call every tick while the boss lives).
static func sample_damage(s: RefCounted, e: Dictionary) -> void:
	var history: Array = e.get("damage_log", [])
	if not history.is_empty() and s.elapsed - float(history.back()[0]) < DPS_STEP: return
	history.append([s.elapsed, s.total_damage])
	while not history.is_empty() and s.elapsed - float(history[0][0]) > DPS_WINDOW: history.pop_front()
	e.damage_log = history

## Damage per second over the last 10 s (or the part of it the fight has lasted).
static func recent_dps(s: RefCounted, e: Dictionary) -> float:
	var history: Array = e.get("damage_log", [])
	if history.is_empty(): return 0.0
	var span := maxf(1.0, s.elapsed - float(history[0][0]))
	return maxf(0.0, (s.total_damage - float(history[0][1])) / span)

static func crystal_health(s: RefCounted, e: Dictionary) -> float:
	return maxf(CRYSTAL_MIN_HEALTH, recent_dps(s, e) * CRYSTAL_DPS_FACTOR)

## True while the last stand runs (the boss cannot be hurt until the crystals are out).
static func active(e: Dictionary) -> bool:
	return bool(e.get("last_stand", false))

## Starts the last stand: called when the final boss's second bar first reaches 0.
static func begin(s: RefCounted, e: Dictionary) -> void:
	e.hp = 1.0
	# The crystals' health is set by the damage rate at the moment the bar empties.
	e.crystal_health = crystal_health(s, e)
	e.last_stand = true
	e.finale_done = true
	e.finale_from = e.pos
	e.finale_t = 0.0
	e.crystals_out = false
	e.velocity = Vector2.ZERO; e.dash = 0.0; e.warning = 0.0; e.move = 0; e.weak = 0.0
	s.BossFx.set_time(s, 0.6, 0.25)
	s.BossFx.flash(s, 0.45)
	s.BossFx.end_charge(s)
	s.BossFx.play(e, "last_stand", MOVE_TIME + CRYSTAL_LIFE)
	s.hostile.clear(); s.boss_hazards.clear(); s.pending_boss_volleys.clear(); s.corner_sweeps.clear()
	s.boss_shots.clear(); s.boss_zones.clear(); s.boss_fields.clear(); s.boss_safe.clear(); s.boss_clones.clear(); s.boss_marks.clear()
	s.boss_slashes.clear(); s.boss_cover.clear(); s.boss_waves.clear(); s.boss_rings.clear()
	s.boss_arena_radius = 730.0
	s.shake.emit(16.0, 1.0)
	s.event.emit("boss_roar")

## Runs the last stand each tick; returns true while it holds the boss (no patterns, no moving).
static func step(s: RefCounted, e: Dictionary, dt: float) -> bool:
	if not active(e): return false
	e.finale_t = float(e.finale_t) + dt
	if not bool(e.crystals_out):
		var t := clampf(float(e.finale_t) / MOVE_TIME, 0.0, 1.0)
		e.pos = Vector2(e.finale_from).lerp(CENTER, t * t * (3.0 - 2.0 * t))
		if t >= 1.0: _spawn_crystals(s, e)
		return true
	var living := crystals(s, e)
	for crystal: Dictionary in living:
		crystal.heal_t = float(crystal.heal_t) + dt
		crystal.life = float(crystal.life) - dt
		if float(crystal.heal_t) >= HEAL_EVERY:
			crystal.heal_t = float(crystal.heal_t) - HEAL_EVERY
			e.hp = minf(e.max_hp, float(e.hp) + e.max_hp * HEAL_SHARE)
			e.heal_flash = 0.4
			s.effect.emit("boss_heal", crystal.pos, e.pos, 30.0)
		if float(crystal.life) <= 0.0:
			s.enemies.erase(crystal)
			e.crystals_faded = int(e.get("crystals_faded", 0)) + 1
	e.heal_flash = maxf(0.0, float(e.get("heal_flash", 0.0)) - dt)
	if crystals(s, e).is_empty():
		# All broken = none faded out (a crystal at 0 health may not be counted as broken until the
		# end of this tick, so the faded ones are what is counted).
		_end(s, e, int(e.get("crystals_faded", 0)) == 0)
		return false
	return true

static func crystals(s: RefCounted, e: Dictionary) -> Array:
	return s.enemies.filter(func(x: Dictionary) -> bool: return x.get("heal_crystal", false) and int(x.crystal_owner) == int(e.id) and x.hp > 0)

static func _spawn_crystals(s: RefCounted, e: Dictionary) -> void:
	e.crystals_out = true
	e.crystals_broken = 0
	e.crystals_faded = 0
	var health := float(e.get("crystal_health", crystal_health(s, e)))
	for k in CRYSTALS:
		var at: Vector2 = CENTER + Vector2.from_angle(-PI * 0.5 + float(k) * TAU / float(CRYSTALS)) * RING
		var crystal: Dictionary = s.spawn_enemy(at, 0)
		crystal.heal_crystal = true; crystal.crystal_owner = int(e.id)
		crystal.speed = 0.0; crystal.velocity = Vector2.ZERO; crystal.radius = 26.0
		crystal.max_hp = health; crystal.hp = health
		crystal.heal_t = 0.0; crystal.life = CRYSTAL_LIFE
	s.event.emit("boss_skill")

## A crystal was destroyed (called from the kill loop; a crystal is not a kill).
static func broken(s: RefCounted, crystal: Dictionary) -> void:
	var e: Dictionary = s.BossSpecial.owner(s, int(crystal.crystal_owner))
	if not e.is_empty(): e.crystals_broken = int(e.get("crystals_broken", 0)) + 1
	s.effect.emit("blast", crystal.pos, Vector2.ZERO, 70.0)
	s.event.emit("kill")

static func _end(s: RefCounted, e: Dictionary, all_broken: bool) -> void:
	e.last_stand = false
	e.attack = 0.5
	if all_broken:
		e.weak = STUN_TIME; e.weak_mult = STUN_MULTIPLIER
		e.special_lock = STUN_TIME
		e.attack = STUN_TIME + 0.5
		s.BossFx.play(e, "p9", STUN_TIME)
