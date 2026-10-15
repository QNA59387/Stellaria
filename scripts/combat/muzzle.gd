extends RefCounted
## Where the drawn cannon of a shooter ends, so hostile shots leave the barrel the player sees
## (user request 2026-10-15: the firing animation and the real bullet were separate). The numbers
## mirror the barrels in `neon_kinds.gd` (`_single`, `_rapid`, `_shotgun`, `_sniper`): the barrel's
## axis is the facing direction lifted by a fixed height `z`, so on screen it is shortened by
## 1 / sqrt(1 + z^2). Change a barrel there and change it here.

const NeonGem = preload("res://scripts/ui/neon_gem.gd")

## The meteors are drawn this much larger than their collision radius (`world.gd` DRAW_SCALE).
const DRAW_SCALE := 1.18
const KINDS := [6, 7, 8, 22]

## Screen offset from the meteor centre to the barrel tip of `kind` when it faces `facing`.
## `radius` is the collision radius. Kinds without a cannon give a zero offset.
static func offset(kind: int, radius: float, facing: Vector2) -> Vector2:
	if kind not in KINDS or facing.length_squared() < 0.0001: return Vector2.ZERO
	var body := radius * DRAW_SCALE
	var reach := NeonGem.face_reach()
	var lift := 0.30
	var length := 0.0
	match kind:
		6:
			var r := body * 0.90
			length = r * (reach - 0.05 + 0.70)
		7:
			lift = 0.50
			var r := body * 0.82
			length = r * (1.6 * 0.9 - 0.30 + 0.58)
		8:
			lift = 0.75
			var r := body * 0.95
			length = r * (1.5 * reach - 0.05) - body * 0.10 + body * 0.50
		22:
			lift = 0.25
			var r := body * 0.78
			length = r * (1.6 * 0.95 - 0.25) + body * 1.9
	return facing.normalized() * length / sqrt(1.0 + lift * lift)

static func origin(kind: int, pos: Vector2, radius: float, toward: Vector2) -> Vector2:
	return pos + offset(kind, radius, toward - pos)
