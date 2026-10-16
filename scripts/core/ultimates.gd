extends RefCounted
## Ultimates (user request 2026-10-16): the SYSTEM only. Every ship has one ultimate that charges while it plays and is fired with
## Space; what each one does has not been decided yet (to be designed together with the user), so `activate` runs a neutral
## placeholder: a ring of light and a short shake, no damage and no protection. To add a real ultimate, write a function here and
## route the ship id to it in `activate`.

const MAX := 100.0

## Charge gained per second just by flying.
const PASSIVE_RATE := 0.7
## Charge per kill (a boss gives much more).
const KILL_CHARGE := 1.4
const BOSS_CHARGE := 25.0

static func activate(s: RefCounted, ship_id: String) -> void:
	match ship_id:
		# Real effects go here, one case per ship, e.g. "titan": _titan(s)
		_: _placeholder(s)

static func _placeholder(s: RefCounted) -> void:
	s.effect.emit("ultimate", s.player, Vector2.ZERO, 260.0)
	s.shake.emit(4.0, 0.3)
