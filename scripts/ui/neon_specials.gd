extends RefCounted
## Neon crystal looks for three special meteors (user sample sheet 2026-10-14): 분열 (kind 3)
## is a lilac crystal with a smaller piece breaking off; 돌진 (kind 4) is an orange arrow
## crystal with flames and shards behind; 연쇄 돌진 (kind 5) is a long red crystal with glowing
## chevrons and shards along its sides. Hitboxes are untouched; only the drawing changes.
##
## The dash kinds are cut like gems: a flat top (the table) inside the rim, joined to it by
## sloping bevel faces. Every face is lit by the star in the upper right, the bevel that mirrors
## it flares white, the rim is a neon tube with a hot core, and flames, shards and chevrons
## glow in the shared additive pass.

const NeonGem = preload("res://scripts/ui/neon_gem.gd")

const SPLIT_COLOUR := Color(0.82, 0.56, 1.0)
const DASH_COLOUR := Color(1.0, 0.56, 0.20)
const CHAIN_COLOUR := Color(1.0, 0.34, 0.42)
## Direction to the star: upper right on screen and toward the viewer.
const LIGHT := Vector3(0.55, -0.55, 0.63)

## Unit shapes pointing along +x: rim corners, the table's centre and how far the table reaches
## toward the rim (0..1).
const DASH_RIM := [Vector2(1.15, 0.0), Vector2(0.40, 0.64), Vector2(-0.42, 0.60), Vector2(-0.80, 0.0), Vector2(-0.42, -0.60), Vector2(0.40, -0.64)]
const DASH_TABLE := [Vector2(0.10, -0.08), 0.50]
const CHAIN_RIM := [Vector2(1.35, 0.0), Vector2(0.60, 0.52), Vector2(-0.62, 0.62), Vector2(-1.05, 0.30), Vector2(-1.05, -0.30), Vector2(-0.62, -0.62), Vector2(0.60, -0.52)]
const CHAIN_TABLE := [Vector2(0.05, -0.04), 0.62]
## Chevrons on the chain crystal: tip x positions (they point forward).
const CHEVRONS := [-0.66, -0.32, 0.02]

## 분열: the main crystal and a smaller piece breaking away from it, both tumbling, with a few
## fragments in the crack between them.
static func split(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, turn: float, seed_value: int, hit: float) -> void:
	var away := Vector2.from_angle(float(seed_value % 8) * TAU / 8.0)
	NeonGem.draw(canvas, glow, center - away * radius * 0.25, radius * 0.78, turn, "large", seed_value, hit, SPLIT_COLOUR)
	NeonGem.draw(canvas, glow, center + away * radius * 0.98, radius * 0.42, turn * 1.4 + 1.0, "large", seed_value + 5, hit, SPLIT_COLOUR)
	for i in 3:
		var at := center + away * radius * (0.52 + 0.10 * float(i)) + away.orthogonal() * radius * (float(i) - 1.0) * 0.30
		_shard(canvas, glow, at, radius * (0.10 - 0.02 * float(i)), turn * 2.0 + float(i), SPLIT_COLOUR, 1.0)

## 돌진 and 연쇄 돌진: a gem pointing along `heading`, with flames or shards around it.
static func dash(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, chain: bool, elapsed: float, seed_value: int, hit: float) -> void:
	var colour := (CHAIN_COLOUR if chain else DASH_COLOUR).lerp(Color.WHITE, 0.6 * hit)
	var rim_shape: Array = CHAIN_RIM if chain else DASH_RIM
	var table_shape: Array = CHAIN_TABLE if chain else DASH_TABLE
	var hub: Vector2 = table_shape[0]
	var reach: float = table_shape[1]
	var place := func(unit: Vector2) -> Vector2: return center + unit.rotated(heading) * radius
	var rim := PackedVector2Array()
	var table := PackedVector2Array()
	for corner: Vector2 in rim_shape:
		rim.append(place.call(corner))
		table.append(place.call(hub.lerp(corner, reach)))
	var width := clampf(radius * 0.06, 0.8, 2.4)
	(glow.spots as Array).append([center, radius * 2.3, Color(colour, 0.22)])
	if chain: _side_shards(canvas, glow, center, radius, heading, colour, elapsed, seed_value)
	else: _flames(canvas, glow, center, radius, heading, colour, elapsed, seed_value)
	# Faces: the table looks almost straight at the viewer; each bevel slopes out toward its
	# rim edge. Corners nearer the rim are a little darker, so each face has a gentle gradient.
	var light := LIGHT.normalized()
	var dark := colour.darkened(0.68).lerp(Color(0.20, 0.06, 0.34), 0.40)
	var bright := colour.lerp(Color.WHITE, 0.30)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var table_tone := _tone(dark, bright, Vector3(0.12, -0.12, 1.0).normalized().dot(light))
	var middle: Vector2 = place.call(hub)
	for i in table.size():
		points.append(middle); points.append(table[i]); points.append(table[(i + 1) % table.size()])
		colours.append(table_tone.lightened(0.10)); colours.append(table_tone); colours.append(table_tone)
	for i in rim.size():
		var j := (i + 1) % rim.size()
		var out := (((rim[i] + rim[j]) * 0.5) - middle).normalized()
		var slope := Vector3(out.x, out.y, 0.55).normalized()
		var tone := _tone(dark, bright, slope.dot(light))
		var edge := tone.darkened(0.18)
		for corner: Vector2 in [table[i], table[j], rim[j], table[i], rim[j], rim[i]]:
			points.append(corner)
			colours.append(tone if corner == table[i] or corner == table[j] else edge)
	var order := PackedInt32Array()
	order.resize(points.size())
	for i in points.size(): order[i] = i
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, colours)
	# Facet lines, opaque so nothing doubles where they meet: the table edge and the spokes
	# from table corners to rim corners.
	var lines := PackedVector2Array()
	for i in table.size():
		lines.append(table[i]); lines.append(table[(i + 1) % table.size()])
		lines.append(table[i]); lines.append(rim[i])
	canvas.draw_multiline(lines, colour.lerp(Color.WHITE, 0.45), width * 0.6, true)
	if chain: _chevrons(canvas, glow, center, radius, heading, colour, elapsed)
	var loop := PackedVector2Array(rim)
	loop.append(rim[0])
	canvas.draw_polyline(loop, colour.lerp(Color.WHITE, 0.25), width * 1.3, true)
	canvas.draw_polyline(loop, colour.lerp(Color.WHITE, 0.80), maxf(0.6, width * 0.45), true)
	(glow.loops as Array).append([loop, colour, clampf(radius / 26.0, 0.4, 1.3)])

## Face colour for how directly a face looks at the star (`facing`, -1..1), with a white
## flare on the face that mirrors it.
static func _tone(dark: Color, bright: Color, facing: float) -> Color:
	var lit := clampf(facing, 0.0, 1.0)
	return dark.lerp(bright, pow(lit, 1.2)).lerp(Color.WHITE, pow(lit, 8.0) * 0.6)

## A small glowing crystal shard: a solid diamond and a larger faint copy in the glow pass.
static func _shard(canvas: CanvasItem, glow: Dictionary, at: Vector2, size: float, angle: float, colour: Color, strength: float) -> void:
	var along := Vector2.from_angle(angle)
	var across := along.orthogonal()
	var body := PackedVector2Array([at + along * size * 1.4, at + across * size * 0.6, at - along * size, at - across * size * 0.6])
	canvas.draw_colored_polygon(body, Color(colour.lerp(Color.WHITE, 0.45), strength))
	# Lit half: the side toward the upper right is brighter.
	var lit_side := 1.0 if across.dot(Vector2(0.7071, -0.7071)) > 0.0 else -1.0
	canvas.draw_colored_polygon(PackedVector2Array([at + along * size * 1.4, at + across * size * 0.6 * lit_side, at - along * size]), Color(colour.lerp(Color.WHITE, 0.8), strength))
	(glow.spots as Array).append([at, size * 3.2, Color(colour, 0.35 * strength)])

## Flames behind the dash crystal: tapered tongues that flicker and fade to nothing, and shards
## drifting back out of them.
static func _flames(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, colour: Color, elapsed: float, seed_value: int) -> void:
	var back := -Vector2.from_angle(heading)
	var side := back.orthogonal()
	var tris: PackedVector2Array = glow.tris
	var tri_colours: PackedColorArray = glow.tri_colors
	var hot := colour.lerp(Color(1.0, 0.92, 0.6), 0.5)
	for i in 5:
		var offset := (float(i) - 2.0) * 0.20
		var flicker := 0.75 + 0.25 * sin(elapsed * 17.0 + float(i) * 2.3 + float(seed_value))
		var length := radius * (2.3 - 0.70 * absf(offset) * 2.0) * flicker
		var root := center + back * radius * 0.55 + side * radius * offset
		var spread := radius * (0.26 - 0.06 * absf(offset))
		tris.append(root + side * spread); tris.append(root - side * spread); tris.append(root + back * length + side * offset * radius * 0.4)
		tri_colours.append(Color(hot, 0.80)); tri_colours.append(Color(hot, 0.80)); tri_colours.append(Color(colour, 0.0))
	glow.tris = tris
	glow.tri_colors = tri_colours
	for i in 4:
		var phase := fposmod(elapsed * 1.4 + float(i) * 0.25 + float(seed_value % 5) * 0.11, 1.0)
		var at := center + back * radius * (0.9 + phase * 1.3) + side * radius * (float(i) - 1.5) * 0.32 * (0.6 + phase)
		_shard(canvas, glow, at, radius * (0.13 - 0.06 * phase), heading, colour, 1.0 - phase)

## Shards streaming back along both sides of the chain crystal, tilted outward like spray.
static func _side_shards(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, colour: Color, elapsed: float, seed_value: int) -> void:
	for i in 8:
		var phase := fposmod(elapsed * 1.1 + float(i) * 0.125 + float(seed_value % 7) * 0.13, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var unit := Vector2(0.95 - phase * 2.3, side * (0.78 + 0.30 * phase))
		var at := center + unit.rotated(heading) * radius
		_shard(canvas, glow, at, radius * (0.15 - 0.07 * phase), heading + PI + side * 0.5, colour, 1.0 - phase * 0.9)

## Glowing chevrons on the chain crystal, pulsing from back to front like a charge.
static func _chevrons(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, colour: Color, elapsed: float) -> void:
	var tris: PackedVector2Array = glow.tris
	var tri_colours: PackedColorArray = glow.tri_colors
	for k in CHEVRONS.size():
		var tip: float = CHEVRONS[k]
		var pulse := 0.55 + 0.45 * maxf(0.0, sin(elapsed * 6.0 - float(k) * 1.2))
		var thick := 0.11
		var unit := [Vector2(tip + 0.30, 0.0), Vector2(tip, 0.34), Vector2(tip - thick, 0.34), Vector2(tip + 0.30 - thick, 0.0), Vector2(tip - thick, -0.34), Vector2(tip, -0.34)]
		var shape := PackedVector2Array()
		for point: Vector2 in unit: shape.append(center + point.rotated(heading) * radius)
		var fill := Color(colour.lerp(Color.WHITE, 0.55 * pulse), 1.0)
		# Two quads: upper arm and lower arm.
		for quad: Array in [[0, 1, 2, 3], [0, 3, 4, 5]]:
			canvas.draw_colored_polygon(PackedVector2Array([shape[quad[0]], shape[quad[1]], shape[quad[2]], shape[quad[3]]]), fill)
			for corner: int in [quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]]:
				tris.append(shape[corner]); tri_colours.append(Color(colour, 0.45 * pulse))
	glow.tris = tris
	glow.tri_colors = tri_colours
