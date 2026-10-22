extends RefCounted
## The player's companions (user request 2026-10-20: readable futuristic models in the language of
## the ships): the auto-aim drone, the orbiting blade satellite, the gravity orb, and the drone's
## shot. Drone shots are gold diamonds with a short dotted trail, so they read apart from the
## player's cyan bolts and the enemies' pink rounds without a big glow.

const GOLD := Color(1.0, 0.78, 0.30)
const DRONE_HULL := Color(0.86, 0.93, 1.0)
const DRONE_NEON := Color(0.45, 0.85, 1.0)

## The auto-aim drone: a small arrow hull with two swept fins, a lit sensor eye at the nose that
## faces its aim, a gun rail under it and a flickering engine. `size` is about its half length.
static func drone(c: CanvasItem, at: Vector2, facing: Vector2, time: float, glows: Array, size: float = 9.0) -> void:
	var f := facing.normalized() if facing.length_squared() > 0.001 else Vector2.UP
	var s := f.orthogonal()
	var flicker := 0.75 + 0.25 * sin(time * 31.0 + at.x)
	# Engine flame behind.
	c.draw_colored_polygon(PackedVector2Array([at - f * size * 0.6 + s * size * 0.22, at - f * size * (1.3 + 0.3 * flicker), at - f * size * 0.6 - s * size * 0.22]), Color(DRONE_NEON, 0.75))
	c.draw_line(at - f * size * 0.6, at - f * size * (1.0 + 0.2 * flicker), Color(1, 1, 1, 0.9), 1.4, false)
	# Fins.
	for k: float in [-1.0, 1.0]:
		var fin := PackedVector2Array([at + f * size * 0.1 + s * size * 0.30 * k, at - f * size * 0.75 + s * size * 0.95 * k, at - f * size * 0.55 + s * size * 0.30 * k])
		c.draw_colored_polygon(fin, DRONE_HULL.darkened(0.35))
		c.draw_polyline(fin + PackedVector2Array([fin[0]]), Color(DRONE_NEON, 0.95), 1.0, false)
	# Hull.
	var hull := PackedVector2Array([at + f * size, at + s * size * 0.36, at - f * size * 0.6, at - s * size * 0.36])
	c.draw_colored_polygon(hull, DRONE_HULL)
	c.draw_colored_polygon(PackedVector2Array([at + f * size, at + s * size * 0.36, at - f * size * 0.6]), DRONE_HULL.darkened(0.18))
	c.draw_polyline(hull + PackedVector2Array([hull[0]]), Color(DRONE_NEON, 1.0), 1.2, false)
	# Gun rail and sensor eye.
	c.draw_line(at + f * size * 0.2, at + f * size * 1.35, Color(0.2, 0.25, 0.35), 1.6, false)
	c.draw_circle(at + f * size * 0.35, size * 0.16, Color(GOLD, 0.95))
	glows.append([at, size * 1.8, Color(DRONE_NEON, 0.22)])

## The orbiting satellite (궤도 위성): a spinning three-bladed energy disc with a hot core.
static func satellite(c: CanvasItem, at: Vector2, time: float, glows: Array, radius: float = 16.0) -> void:
	var spin := time * 9.0
	c.draw_circle(at, radius * 0.95, Color(0.20, 0.12, 0.38, 0.85))
	for k in 3:
		var a := spin + float(k) * TAU / 3.0
		var blade := PackedVector2Array([at + Vector2.from_angle(a) * radius * 0.35, at + Vector2.from_angle(a + 0.55) * radius * 1.05, at + Vector2.from_angle(a + 0.95) * radius * 0.8, at + Vector2.from_angle(a + 0.3) * radius * 0.3])
		c.draw_colored_polygon(blade, Color(0.80, 0.66, 1.0))
		c.draw_polyline(blade + PackedVector2Array([blade[0]]), Color(1, 0.95, 1, 0.9), 1.0, false)
	c.draw_arc(at, radius * 1.05, spin * 0.5, spin * 0.5 + 2.4, 20, Color(0.85, 0.7, 1.0, 0.8), 1.6, false)
	c.draw_circle(at, radius * 0.28, Color(1, 0.95, 1))
	glows.append([at, radius * 1.9, Color(0.7, 0.5, 1.0, 0.30)])

## The gravity orb (중력 방벽): a small dark sphere with a lit rim and a ring of light pulled round it.
static func gravity_orb(c: CanvasItem, at: Vector2, time: float, glows: Array, radius: float = 22.0) -> void:
	c.draw_circle(at, radius * 0.45, Color(0.04, 0.02, 0.10, 0.95))
	c.draw_arc(at, radius * 0.45, 0.0, TAU, 28, Color(0.75, 0.6, 1.0, 0.95), 1.6, false)
	for k in 3:
		var a := -time * (2.0 + float(k)) + float(k) * 2.1
		c.draw_arc(at, radius * (0.7 + 0.14 * float(k)), a, a + 1.6, 18, Color(0.62, 0.48, 0.95, 0.8 - 0.2 * float(k)), 1.5, false)
	glows.append([at, radius * 1.4, Color(0.55, 0.4, 1.0, 0.22)])

## A drone's shot: a gold diamond pointing where it flies, with a short trail of fading dots.
static func drone_shot(c: CanvasItem, at: Vector2, velocity: Vector2, glows: Array) -> void:
	var f := velocity.normalized() if velocity.length_squared() > 1.0 else Vector2.UP
	var s := f.orthogonal()
	for k in 4:
		c.draw_circle(at - f * (6.0 + 5.0 * float(k)), 2.0 - 0.4 * float(k), Color(GOLD, 0.6 - 0.14 * float(k)))
	var diamond := PackedVector2Array([at + f * 6.0, at + s * 2.6, at - f * 4.0, at - s * 2.6])
	c.draw_colored_polygon(diamond, GOLD)
	c.draw_line(at - f * 2.0, at + f * 4.5, Color(1, 1, 0.92), 1.2, false)
	glows.append([at, 9.0, Color(GOLD, 0.35)])
