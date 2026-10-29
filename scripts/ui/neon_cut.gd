extends RefCounted
const TriBatch = preload("res://scripts/ui/tri_batch.gd")
## Shared renderer for neon cut gems of any silhouette (user direction 2026-10-14: each special
## meteor has its own body, not the ordinary crystal with parts added). A gem is a rim outline
## with a flat top (the table) inside it and sloping bevel faces between them, each face lit
## by the star in the upper right with a gentle gradient and a white flare on the face that
## mirrors the star; opaque facet lines; a rim light along the edges that face the star; a neon
## rim with a hot core and glow; twinkling glints on lit faces; an optional glowing core.

## Direction to the star: upper right on screen and toward the viewer.
const LIGHT := Vector3(0.55, -0.55, 0.63)
const LIGHT_2D := Vector2(0.70710678, -0.70710678)
const EnemyBars = preload("res://scripts/ui/enemy_bars.gd")
const RadialGradient = preload("res://scripts/ui/radial_gradient.gd")

## A regular outline with `count` corners; `inner` < 1 makes every other corner shorter (a
## star). `squash` stretches it (x, y).
static func polygon(count: int, inner: float = 1.0, squash: Vector2 = Vector2.ONE, turn: float = 0.0) -> Array:
	var corners := []
	for i in count:
		var reach := 1.0 if i % 2 == 0 else inner
		corners.append(Vector2.from_angle(turn + float(i) * TAU / float(count)) * reach * squash)
	return corners

## Draws a gem. `unit_rim` corners (unit size, pointing along +x) are scaled by `radius` and
## turned by `angle`. Options: "table" (0..1, how far the table reaches; default 0.5), "hub"
## (table centre offset, unit), "core" (radius of a glowing core, unit; 0 for none), "pulse"
## (0..1 core brightness), "elapsed", "seed", "hit", "line" (rim width multiplier), "part"
## (true for small attached parts: no bloom, no glints, a narrow glow).
## Returns the rim points (screen space) for decorations.
## While `capturing` (the world sets it for the aimed or just-hit meteor) every rim drawn is kept here, like NeonGem.captured.
static var capturing := false
static var captured: Array = []

static func gem(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, unit_rim: Array, angle: float, colour: Color, options: Dictionary = {}) -> PackedVector2Array:
	TriBatch.begin(canvas)
	var result = _gem_shapes(canvas, glow, center, radius, unit_rim, angle, colour, options)
	TriBatch.send(canvas)
	return result

static func _gem_shapes(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, unit_rim: Array, angle: float, colour: Color, options: Dictionary = {}) -> PackedVector2Array:
	var hit: float = options.get("hit", 0.0)
	colour = colour.lerp(Color.WHITE, 0.6 * hit)
	var reach: float = options.get("table", 0.5)
	var hub_unit: Vector2 = options.get("hub", Vector2(0.06, -0.06).rotated(-angle))
	var elapsed: float = options.get("elapsed", 0.0)
	var seed_value: int = options.get("seed", 0)
	var rim := PackedVector2Array()
	var table := PackedVector2Array()
	for corner: Vector2 in unit_rim:
		rim.append(center + corner.rotated(angle) * radius)
		table.append(center + hub_unit.lerp(corner, reach).rotated(angle) * radius)
	var middle := center + hub_unit.rotated(angle) * radius
	if capturing and not bool(options.get("part", false)): captured.append(rim.duplicate())
	var width := clampf(radius * 0.055, 0.8, 2.4) * float(options.get("line", 1.0))
	var light := LIGHT.normalized()
	var dark := colour.darkened(0.55).lerp(Color(0.18, 0.05, 0.30), 0.30)
	var bright := colour.lerp(Color.WHITE, 0.28)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var table_tone := _tone(dark, bright, Vector3(0.10, -0.10, 1.0).normalized().dot(light))
	for i in table.size():
		points.append(middle); points.append(table[i]); points.append(table[(i + 1) % table.size()])
		colours.append(table_tone.lightened(0.12)); colours.append(table_tone); colours.append(table_tone.darkened(0.05))
	var best_face := -1
	var best_lit := -2.0
	for i in rim.size():
		var j := (i + 1) % rim.size()
		var out := (((rim[i] + rim[j]) * 0.5) - middle).normalized()
		var facing := Vector3(out.x, out.y, 0.55).normalized().dot(light)
		if facing > best_lit:
			best_lit = facing
			best_face = i
		var tone := _tone(dark, bright, facing)
		var edge := tone.darkened(0.22)
		for corner: Vector2 in [table[i], table[j], rim[j], table[i], rim[j], rim[i]]:
			points.append(corner)
			colours.append(tone if corner == table[i] or corner == table[j] else edge)
	triangles(canvas, points, colours)
	# Facet lines: table edge and spokes, opaque so nothing doubles where they meet.
	var lines := PackedVector2Array()
	for i in table.size():
		lines.append(table[i]); lines.append(table[(i + 1) % table.size()])
		lines.append(table[i]); lines.append(rim[i])
	TriBatch.on(canvas).multiline(lines, colour.lerp(Color.WHITE, 0.42), width * 0.55, false)
	# Optional glowing core in the table.
	var core: float = options.get("core", 0.0)
	if core > 0.0:
		var pulse: float = options.get("pulse", 0.5)
		var core_points := PackedVector2Array()
		for corner: Vector2 in unit_rim: core_points.append(middle + corner.rotated(angle) * radius * core)
		TriBatch.on(canvas).polygon(core_points, colour.lerp(Color.WHITE, 0.45 + 0.45 * pulse))
		(glow.spots as Array).append([middle, radius * (0.9 + 0.6 * pulse) * core * 2.2, Color(colour, 0.45 + 0.3 * pulse)])
	# Rim: neon tube with a hot core, a rim light on edges that face the star, and its glow.
	var loop := PackedVector2Array(rim)
	loop.append(rim[0])
	TriBatch.on(canvas).polyline(loop, colour.lerp(Color.WHITE, 0.22), width * 1.3, false)
	TriBatch.on(canvas).polyline(loop, colour.lerp(Color.WHITE, 0.78), maxf(0.6, width * 0.42), false)
	var lit_edges := PackedVector2Array()
	for i in rim.size():
		var j := (i + 1) % rim.size()
		var out := (((rim[i] + rim[j]) * 0.5) - center).normalized()
		if out.dot(LIGHT_2D) > 0.35:
			lit_edges.append(rim[i]); lit_edges.append(rim[j])
	if not lit_edges.is_empty(): TriBatch.on(canvas).multiline(lit_edges, Color(1, 1, 1, 0.85), maxf(0.6, width * 0.55), false)
	var part: bool = options.get("part", false)
	(glow.loops as Array).append([loop, colour, 0.35 if part else clampf(radius / 26.0, 0.4, 1.4)])
	if part: return rim
	(glow.spots as Array).append([center, radius * 2.0, Color(colour, 0.16)])
	# Glints: a twinkling four-point star on the brightest bevel and one on the table.
	if best_face >= 0:
		var glint_at := (table[best_face] + rim[(best_face + 1) % rim.size()]) * 0.5
		sparkle(canvas, glow, glint_at, radius * 0.30 * (0.6 + 0.4 * sin(elapsed * 5.0 + float(seed_value))), colour)
	sparkle(canvas, glow, middle + Vector2(radius * 0.16, -radius * 0.14), radius * 0.16 * (0.5 + 0.5 * sin(elapsed * 3.7 + float(seed_value) * 1.7)), colour)
	return rim

## A small four-point star glint.
static func sparkle(canvas: CanvasItem, glow: Dictionary, at: Vector2, size: float, colour: Color) -> void:
	TriBatch.begin(canvas)
	_sparkle_shapes(canvas, glow, at, size, colour)
	TriBatch.send(canvas) # one draw call (2026-10-29)

static func _sparkle_shapes(canvas: CanvasItem, glow: Dictionary, at: Vector2, size: float, colour: Color) -> void:
	if size < 0.8: return
	var thin := size * 0.18
	var star := PackedVector2Array([at + Vector2(0, -size), at + Vector2(thin, -thin), at + Vector2(size, 0), at + Vector2(thin, thin), at + Vector2(0, size), at + Vector2(-thin, thin), at + Vector2(-size, 0), at + Vector2(-thin, -thin)])
	TriBatch.on(canvas).polygon(star, Color(1, 1, 1, 0.95))
	(glow.spots as Array).append([at, size * 1.6, Color(colour.lerp(Color.WHITE, 0.5), 0.55)])

## Face colour for how directly a face looks at the star (`facing`, -1..1).
static func _tone(dark: Color, bright: Color, facing: float) -> Color:
	var lit := clampf(facing, 0.0, 1.0)
	return dark.lerp(bright, pow(lit, 1.2)).lerp(Color.WHITE, pow(lit, 8.0) * 0.6)

static func triangles(canvas: CanvasItem, points: PackedVector2Array, colours: PackedColorArray) -> void:
	TriBatch.begin(canvas)
	_triangles_shapes(canvas, points, colours)
	TriBatch.send(canvas) # one draw call (2026-10-29)

static func _triangles_shapes(canvas: CanvasItem, points: PackedVector2Array, colours: PackedColorArray) -> void:
	if points.is_empty(): return
	TriBatch.on(canvas).add_tris(points, colours)

## A closed neon line with a hot core and glow.
static func neon_loop(canvas: CanvasItem, glow: Dictionary, loop: PackedVector2Array, colour: Color, width: float, glow_scale: float = 0.6) -> void:
	TriBatch.begin(canvas)
	_neon_loop_shapes(canvas, glow, loop, colour, width, glow_scale)
	TriBatch.send(canvas) # one draw call (2026-10-29)

static func _neon_loop_shapes(canvas: CanvasItem, glow: Dictionary, loop: PackedVector2Array, colour: Color, width: float, glow_scale: float = 0.6) -> void:
	TriBatch.on(canvas).polyline(loop, colour.lerp(Color.WHITE, 0.2), width, false)
	TriBatch.on(canvas).polyline(loop, colour.lerp(Color.WHITE, 0.75), maxf(0.6, width * 0.4), false)
	(glow.loops as Array).append([loop, colour, glow_scale])

static func circle(center: Vector2, radius: float, points: int = 40, from: float = 0.0, to: float = TAU) -> PackedVector2Array:
	if from == 0.0 and to == TAU:
		return Transform2D(Vector2(radius, 0.0), Vector2(0.0, radius), center) * RadialGradient.unit_circle(points)
	var result := PackedVector2Array()
	for i in points + 1: result.append(center + Vector2.from_angle(lerpf(from, to, float(i) / float(points))) * radius)
	return result

static func dotted(canvas: CanvasItem, ring: PackedVector2Array, colour: Color, width: float) -> void:
	TriBatch.begin(canvas)
	_dotted_shapes(canvas, ring, colour, width)
	TriBatch.send(canvas) # one draw call (2026-10-29)

static func _dotted_shapes(canvas: CanvasItem, ring: PackedVector2Array, colour: Color, width: float) -> void:
	var dashes := PackedVector2Array()
	for i in range(0, ring.size() - 1, 2):
		dashes.append(ring[i]); dashes.append(ring[i + 1])
	TriBatch.on(canvas).multiline(dashes, colour, width, false)

## Rising or orbiting motes: small bright dots with a soft glow.
static func mote(canvas: CanvasItem, glow: Dictionary, at: Vector2, size: float, colour: Color, strength: float) -> void:
	TriBatch.begin(canvas)
	_mote_shapes(canvas, glow, at, size, colour, strength)
	TriBatch.send(canvas) # one draw call (2026-10-29)

static func _mote_shapes(canvas: CanvasItem, glow: Dictionary, at: Vector2, size: float, colour: Color, strength: float) -> void:
	if strength <= 0.02: return
	TriBatch.on(canvas).circle(at, size, Color(colour.lerp(Color.WHITE, 0.7), strength))
	(glow.spots as Array).append([at, size * 4.0, Color(colour, 0.45 * strength)])
