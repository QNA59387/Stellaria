extends RefCounted
## Neon crystal looks for three special meteors (user sample sheet 2026-10-14): 분열 (kind 3)
## is a lilac crystal with a smaller one breaking off; 돌진 (kind 4) is an orange arrow crystal
## with flame shards behind; 연쇄 돌진 (kind 5) is a long red crystal with chevrons and shards
## around it. Hitboxes are untouched; only the drawing changes. The dash kinds are flat cut
## gems that point where they fly: each face is a triangle from the centre to one rim edge,
## lit by the star in the upper right, with the rim glowing in the shared neon glow pass.

const NeonGem = preload("res://scripts/ui/neon_gem.gd")

const SPLIT_COLOUR := Color(0.82, 0.56, 1.0)
const DASH_COLOUR := Color(1.0, 0.56, 0.20)
const CHAIN_COLOUR := Color(1.0, 0.34, 0.42)
## Direction to the star on screen.
const LIGHT := Vector2(0.70710678, -0.70710678)

## Unit shapes pointing along +x: rim corners, the inner point the faces meet at, and extra
## inner lines ([from, to] pairs).
const DASH_RIM := [Vector2(1.10, 0.0), Vector2(0.35, 0.62), Vector2(-0.45, 0.56), Vector2(-0.78, 0.0), Vector2(-0.45, -0.56), Vector2(0.35, -0.62)]
const DASH_HUB := Vector2(0.12, -0.06)
const CHAIN_RIM := [Vector2(1.30, 0.0), Vector2(0.55, 0.50), Vector2(-0.60, 0.62), Vector2(-1.02, 0.28), Vector2(-1.02, -0.28), Vector2(-0.60, -0.62), Vector2(0.55, -0.50)]
const CHAIN_HUB := Vector2(0.30, -0.04)
## Chevrons inside the chain crystal: tip x positions; arms go back by 0.26 and out by 0.32.
const CHEVRONS := [-0.62, -0.30, 0.02]

## 분열: the main crystal and a smaller piece breaking away from it, both tumbling.
static func split(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, turn: float, seed_value: int, hit: float) -> void:
	var away := Vector2.from_angle(float(seed_value % 8) * TAU / 8.0)
	NeonGem.draw(canvas, glow, center - away * radius * 0.25, radius * 0.78, turn, "large", seed_value, hit, SPLIT_COLOUR)
	NeonGem.draw(canvas, glow, center + away * radius * 0.98, radius * 0.42, turn * 1.4 + 1.0, "large", seed_value + 5, hit, SPLIT_COLOUR)

## 돌진 and 연쇄 돌진: a flat cut gem pointing along `heading`, with shards behind it.
static func dash(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, chain: bool, elapsed: float, seed_value: int, hit: float) -> void:
	var colour := (CHAIN_COLOUR if chain else DASH_COLOUR).lerp(Color.WHITE, 0.6 * hit)
	var rim_shape: Array = CHAIN_RIM if chain else DASH_RIM
	var hub: Vector2 = center + ((CHAIN_HUB if chain else DASH_HUB) as Vector2).rotated(heading) * radius
	var rim := PackedVector2Array()
	for corner: Vector2 in rim_shape: rim.append(center + corner.rotated(heading) * radius)
	var width := clampf(radius * 0.06, 0.8, 2.2)
	_shards(canvas, center, radius, heading, colour, chain, elapsed, seed_value)
	# Faces: one triangle per rim edge, toward the hub, shaded by how it faces the star.
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var dark := colour.darkened(0.62).lerp(Color(0.22, 0.08, 0.36), 0.35)
	var bright := colour.lerp(Color.WHITE, 0.55)
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		var facing := (((a + b) * 0.5) - center).normalized()
		var lit := clampf(0.5 + 0.5 * facing.dot(LIGHT), 0.0, 1.0)
		var tone := dark.lerp(bright, pow(lit, 1.3))
		points.append(hub); points.append(a); points.append(b)
		for n in 3: colours.append(tone)
	var order := PackedInt32Array()
	order.resize(points.size())
	for i in points.size(): order[i] = i
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, colours)
	# Inner lines, opaque: from the hub to every rim corner on the dash crystal; on the chain
	# crystal only a keel line and the chevrons, so they stay readable.
	var inner := PackedVector2Array()
	if not chain:
		for corner: Vector2 in rim: inner.append(hub); inner.append(corner)
	else:
		inner.append(rim[0]); inner.append(center + Vector2(-0.95, 0.0).rotated(heading) * radius)
		for tip: float in CHEVRONS:
			var point := center + Vector2(tip + 0.26, 0.0).rotated(heading) * radius
			for side in [-1.0, 1.0]:
				inner.append(point); inner.append(center + Vector2(tip, 0.32 * side).rotated(heading) * radius)
	canvas.draw_multiline(inner, colour.lerp(Color.WHITE, 0.30), width * 0.8, true)
	var loop := PackedVector2Array(rim)
	loop.append(rim[0])
	canvas.draw_polyline(loop, colour.lerp(Color.WHITE, 0.35), width, true)
	(glow.loops as Array).append([loop, colour, clampf(radius / 30.0, 0.35, 1.2)])

## Small glowing shards: behind a dash crystal like sparks of a flame, around a chain crystal.
static func _shards(canvas: CanvasItem, center: Vector2, radius: float, heading: float, colour: Color, chain: bool, elapsed: float, seed_value: int) -> void:
	var count := 6 if chain else 5
	for i in count:
		var phase := fposmod(elapsed * 1.6 + float(i) / float(count) + float(seed_value % 7) * 0.13, 1.0)
		var spot: Vector2
		if chain:
			# Ring of shards drifting slowly back along the body.
			var side := 1.0 if i % 2 == 0 else -1.0
			spot = Vector2(0.9 - phase * 2.2, side * (0.80 + 0.12 * sin(float(i) * 2.1)))
		else:
			spot = Vector2(-0.95 - phase * 1.1, (float(i) - 2.0) * 0.22)
		var size := radius * (0.22 - 0.09 * phase) * (1.0 if i % 2 == 0 else 0.75)
		var at := center + spot.rotated(heading) * radius
		var tip := Vector2.from_angle(heading)
		var shard := PackedVector2Array([at + tip * size * 1.3, at + tip.orthogonal() * size * 0.55, at - tip * size, at - tip.orthogonal() * size * 0.55])
		canvas.draw_colored_polygon(shard, Color(colour.lerp(Color.WHITE, 0.25), 0.85 * (1.0 - phase)))
	if not chain:
		# Flame streaks behind the dash crystal.
		for i in 3:
			var y := (float(i) - 1.0) * 0.30
			canvas.draw_line(center + Vector2(-0.80, y).rotated(heading) * radius, center + Vector2(-1.9 + 0.2 * absf(y), y * 1.4).rotated(heading) * radius, Color(colour, 0.45), maxf(1.0, radius * 0.05), true)
