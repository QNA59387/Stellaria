extends RefCounted
## A new ship's own rules (2026-12-12, the eight new ships; docs/ai/MOBILE_PLAN.md "Agreed ship designs"). RunState.apply_ship makes
## one for the run (ShipModules.make) and calls these hooks; every default leaves the game as it is, so a ship overrides only what is
## its own. Numbers live in the ship's file next to the rule that uses them.

var s: RefCounted # the RunState

func _init(state: RefCounted) -> void:
	s = state

## True: the ship does not fire RunState's bullet volley; `fire` runs every tick it may shoot instead.
func own_gun() -> bool:
	return false

## Every tick the ship may shoot (firing, a target, not dying): `target` is RunState's aim target.
func fire(_target: Dictionary, _dt: float) -> void:
	pass

## Every tick, firing or not: the ship's timers, summons and zones.
func step(_dt: float) -> void:
	pass

## How many drones circle the ship and shoot (Effects.skills, world.gd).
func drone_count() -> int:
	return mini(7, int(s.stat("drone")))

## Drone fire rate multiplier (Synergy.drone_interval divides by it).
func drone_rate() -> float:
	return 1.0

## Main-gun fire rate multiplier.
func rate_factor() -> float:
	return 1.0

## A bullet RunState just made: the ship may change it (look, pierce, homing ...).
func shaped(_bullet: Dictionary) -> void:
	pass

## Multiplier on one of the ship's hits (Effects.impact) before it lands.
func damage_factor(_bullet: Dictionary, _enemy: Dictionary) -> float:
	return 1.0

## One of the ship's bullets hit `enemy` (after the damage).
func on_hit(_bullet: Dictionary, _enemy: Dictionary) -> void:
	pass

## An enemy died.
func on_kill(_enemy: Dictionary) -> void:
	pass

## The ship dashed toward `direction`.
func on_dash(_direction: Vector2) -> void:
	pass

## An enemy shot is about to reach the ship (Effects.hostile_step, before it hits): true when the ship took it its own way (the shot
## is then removed and does no damage).
func catch_shot(_shot: Dictionary, _previous: Vector2) -> bool:
	return false

## A laser touched the ship (the laser sites call it after Parry.laser; the hit itself still goes through RunState.hurt).
func on_laser(_owner_id: int, _hazard: Dictionary) -> void:
	pass

## A fatal hit: true when the ship's own rule held it off (a tier 3 B revive perk).
func save_from_death() -> bool:
	return false

## The ship's ultimate: true when this module has one (Ultimates.activate calls `ultimate`, Ultimates.step calls `step_ultimate`).
func has_ultimate() -> bool:
	return false

func ultimate() -> void:
	pass

func step_ultimate(_dt: float) -> void:
	pass

## Seconds left of the running ultimate and its full length (the HUD's ultimate icon); 0 when it is not running.
func ult_left() -> float:
	return 0.0

func ult_total() -> float:
	return 1.0

## Cards this ship is never offered.
func excluded(_card: Dictionary) -> bool:
	return false

## world.gd hands its canvas (the World node) over to draw the ship's own things (beams, discs, scythes, drones ...).
func draw(_canvas: Node2D, _glows: Array) -> void:
	pass
