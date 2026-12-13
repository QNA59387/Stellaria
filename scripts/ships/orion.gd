extends "res://scripts/ships/ship_module.gd"
## 오리온, the starting ship (P3-01, 2026-12-13: the original six ships moved into modules, behaviour unchanged). Its gun is
## RunState's plain volley; its trait 집중 (+30% attack, +15% speed, +30% maximum health after 3 s without a hit) lives in ShipKits and
## is switched on by KIT.focus; 역행 (the rewind) is Ultimates._orion. The perks are the shared laser / drone / dash sets
## (Synergy.SHIP_PERKS).

## What the shared code asks of the ship (ShipModules.kit). focus: 집중 (ShipKits.focused); rewind_preview: world.gd draws where the
## ready 역행 would end; twin_disrupt: 쌍열 교란 (su_orion_twin) marks every third main-gun shot of this ship.
const KIT := {
	"focus": true,
	"rewind_preview": true,
	"twin_disrupt": true,
}

func has_ultimate() -> bool:
	return true

## 역행: the ship flies back along the last five seconds (Ultimates._orion).
func ultimate() -> void:
	s.Ultimates._orion(s)

## The cast of the ultimate, this ship's own look over world.gd's common flash (P3-01: moved from world._draw_ult_cast unchanged).
func draw_ult_cast(canvas: Node2D, _glows: Array, cast: float, at: Vector2, reach: float, _col: Color, _view: Rect2) -> void:
	var fade: float = 1.0 - cast
	var quick: float = clampf(cast * 2.2, 0.0, 1.0)
	# 역행 starts: a clock face snaps open round the ship, its hands spinning backwards.
	var face: float = reach * 0.35 * (0.6 + 0.4 * quick)
	canvas.draw_arc(at, face, 0.0, TAU, 64, Color(0.55, 0.85, 1.0, 0.9 * fade), 3.0, false)
	for i in 12:
		var d := Vector2.from_angle(float(i) * TAU / 12.0)
		canvas.draw_line(at + d * face * 0.84, at + d * face * (0.98 if i % 3 == 0 else 0.92), Color(0.85, 0.95, 1.0, fade), 2.0 if i % 3 == 0 else 1.2, false)
	canvas.draw_line(at, at + Vector2.from_angle(-cast * TAU * 2.0 - PI * 0.5) * face * 0.8, Color(1, 1, 1, fade), 3.0, false)
	canvas.draw_line(at, at + Vector2.from_angle(-cast * TAU * 0.5 - PI * 0.5) * face * 0.5, Color(1, 1, 1, fade), 4.0, false)
