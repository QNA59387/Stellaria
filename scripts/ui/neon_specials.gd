extends RefCounted
## Neon crystal looks for three special meteors (user sample sheet 2026-10-14): 분열 (kind 3)
## is a lilac crystal with a smaller piece breaking off; 돌진 (kind 4) is an orange arrow
## crystal trailing one continuous flame; 연쇄 돌진 (kind 5) is a long red crystal with bold
## glowing chevrons and shards along its sides. Hitboxes are untouched; only drawing changes.
##
## The dash kinds are cut like gems: a flat top (the table) inside the rim, joined to it by
## sloping bevel faces, lit per face by the star in the upper right; the rim is a neon tube with
## a hot core. They also show what they are doing: while charging (warning) sparks rush inward
## and the crystal brightens and trembles; while dashing the flame stretches and afterimages
## trail behind; while drifting the flame idles. The charge warning is the source game's
## danger lane (bordered corridor, chevrons down the middle, pulsing diamond at the start),
## drawn in neon.

const NeonGem = preload("res://scripts/ui/neon_gem.gd")

const SPLIT_COLOUR := Color(0.82, 0.56, 1.0)
const DASH_COLOUR := Color(1.0, 0.56, 0.20)
const CHAIN_COLOUR := Color(1.0, 0.30, 0.40)
## Direction to the star: upper right on screen and toward the viewer.
const LIGHT := Vector3(0.55, -0.55, 0.63)

## Unit shapes pointing along +x: rim corners, the table's centre and how far the table reaches
## toward the rim (0..1).
const DASH_RIM := [Vector2(1.15, 0.0), Vector2(0.40, 0.64), Vector2(-0.42, 0.60), Vector2(-0.80, 0.0), Vector2(-0.42, -0.60), Vector2(0.40, -0.64)]
const DASH_TABLE := [Vector2(0.10, -0.08), 0.50]
const CHAIN_RIM := [Vector2(1.35, 0.0), Vector2(0.62, 0.54), Vector2(-0.62, 0.64), Vector2(-1.05, 0.30), Vector2(-1.05, -0.30), Vector2(-0.62, -0.64), Vector2(0.62, -0.54)]
const CHAIN_TABLE := [Vector2(0.05, -0.04), 0.66]
## Chevrons on the chain crystal: tip x positions (they point forward).
const CHEVRONS := [-0.50, -0.24, 0.02]

## 분열: the main crystal and a smaller piece breaking away from it, both tumbling, with a few
## fragments in the crack between them.
static func split(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, turn: float, seed_value: int, hit: float) -> void:
	var away := Vector2.from_angle(float(seed_value % 8) * TAU / 8.0)
	NeonGem.draw(canvas, glow, center - away * radius * 0.25, radius * 0.78, turn, "large", seed_value, hit, SPLIT_COLOUR)
	NeonGem.draw(canvas, glow, center + away * radius * 0.98, radius * 0.42, turn * 1.4 + 1.0, "large", seed_value + 5, hit, SPLIT_COLOUR)
	for i in 3:
		var at := center + away * radius * (0.52 + 0.10 * float(i)) + away.orthogonal() * radius * (float(i) - 1.0) * 0.30
		_shard(canvas, glow, at, radius * (0.10 - 0.02 * float(i)), turn * 2.0 + float(i), SPLIT_COLOUR, 1.0)

static func colour_of(chain: bool) -> Color:
	return CHAIN_COLOUR if chain else DASH_COLOUR

## 돌진 and 연쇄 돌진: a gem pointing along `heading`. `charging` and `dashing` are the
## meteor's warning and dash states.
static func dash(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, chain: bool, elapsed: float, seed_value: int, hit: float, charging: bool = false, dashing: bool = false) -> void:
	var colour := colour_of(chain).lerp(Color.WHITE, 0.6 * hit)
	var forward := Vector2.from_angle(heading)
	if charging:
		# Trembling while it gathers itself.
		center += Vector2(sin(elapsed * 61.0 + float(seed_value)), cos(elapsed * 53.0)) * radius * 0.04
		colour = colour.lerp(Color.WHITE, 0.18 + 0.12 * sin(elapsed * 18.0))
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
	(glow.spots as Array).append([center, radius * (3.0 if charging else 2.3), Color(colour, 0.30 if charging else 0.22)])
	var tail := -0.80 if not chain else -1.05
	if dashing:
		_afterimages(canvas, glow, rim, -forward, radius, colour)
	if chain:
		_flame(glow, place.call(Vector2(tail + 0.55, 0.0)), -forward, radius * (3.2 if dashing else 1.4), radius * 0.62, colour, elapsed, seed_value)
		_side_shards(canvas, glow, center, radius, heading, colour, elapsed, seed_value, 2.0 if dashing else 1.0)
	else:
		_flame(glow, place.call(Vector2(tail + 0.55, 0.0)), -forward, radius * (3.6 if dashing else 1.9), radius * 0.70, colour, elapsed, seed_value)
		_sparks(canvas, glow, center, radius, -forward, colour, elapsed, seed_value, 2.0 if dashing else 1.0)
	if charging: _gathering(canvas, glow, center, radius, colour, elapsed, seed_value)
	# Faces: the table looks almost straight at the viewer; each bevel slopes out toward its
	# rim edge. Corners on the rim are a little darker, so each face has a gentle gradient.
	var light := LIGHT.normalized()
	var dark := colour.darkened(0.50).lerp(Color(0.24, 0.06, 0.30), 0.30)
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
	_triangles(canvas, points, colours)
	# Facet lines, opaque so nothing doubles where they meet.
	var lines := PackedVector2Array()
	for i in table.size():
		lines.append(table[i]); lines.append(table[(i + 1) % table.size()])
		lines.append(table[i]); lines.append(rim[i])
	canvas.draw_multiline(lines, colour.lerp(Color.WHITE, 0.45), width * 0.6, true)
	if chain: _chevrons(canvas, glow, center, radius, heading, colour, elapsed, dashing)
	var loop := PackedVector2Array(rim)
	loop.append(rim[0])
	canvas.draw_polyline(loop, colour.lerp(Color.WHITE, 0.25), width * 1.3, true)
	canvas.draw_polyline(loop, colour.lerp(Color.WHITE, 0.80), maxf(0.6, width * 0.45), true)
	(glow.loops as Array).append([loop, colour, clampf(radius / 26.0, 0.4, 1.3)])
	# A bright glint at the nose, where the star catches the point.
	(glow.spots as Array).append([rim[0], radius * 0.55, Color(colour.lerp(Color.WHITE, 0.6), 0.45)])

## The charge warning in the source game's form: a bordered danger lane along the dash, a
## faint fill, chevrons running down the centre toward the target and a pulsing diamond at the
## start. `lane` is the full width of the lane.
static func charge_lane(canvas: CanvasItem, glow: Dictionary, from: Vector2, to: Vector2, lane: float, colour: Color, elapsed: float) -> void:
	var length := from.distance_to(to)
	if length < 1.0: return
	var along := from.direction_to(to)
	var across := along.orthogonal() * lane * 0.5
	var pulse := 0.5 + 0.5 * sin(elapsed * 9.0)
	var box := PackedVector2Array([from + across, to + across, to - across, from - across, from + across])
	canvas.draw_colored_polygon(PackedVector2Array([box[0], box[1], box[2], box[3]]), Color(colour, 0.09 + 0.04 * pulse))
	canvas.draw_polyline(box, Color(colour, 0.95), 2.0, true)
	canvas.draw_polyline(box, Color(1, 1, 1, 0.45), 1.0, true)
	(glow.loops as Array).append([box, Color(colour, 1.0), 0.6])
	# Chevrons flowing toward the target.
	var reach := minf(14.0, lane * 0.28)
	var step := 44.0
	var start := fposmod(elapsed * 140.0, step)
	var marks := PackedVector2Array()
	var d := 28.0 + start
	while d < length - 6.0:
		var tip := from + along * d
		var back := tip - along * reach
		marks.append(back + along.orthogonal() * reach * 0.7); marks.append(tip)
		marks.append(back - along.orthogonal() * reach * 0.7); marks.append(tip)
		d += step
	if not marks.is_empty():
		canvas.draw_multiline(marks, Color(colour, 0.35), 6.0, true)
		canvas.draw_multiline(marks, Color(colour.lerp(Color.WHITE, 0.4), 0.95), 2.5, true)
	# Pulsing diamond and ring at the start, like a targeting emblem.
	var size := lane * 0.21 + 4.0 * pulse
	var diamond := PackedVector2Array([from + along * size, from + along.orthogonal() * size, from - along * size, from - along.orthogonal() * size])
	canvas.draw_colored_polygon(diamond, Color(colour, 0.25))
	diamond.append(diamond[0])
	canvas.draw_polyline(diamond, Color(colour, 0.95), 2.0, true)
	canvas.draw_arc(from, lane * 0.45 + 5.0 * pulse, 0.0, TAU, 40, Color(colour, 0.85), 2.0, true)

## Face colour for how directly a face looks at the star (`facing`, -1..1), with a white
## flare on the face that mirrors it.
static func _tone(dark: Color, bright: Color, facing: float) -> Color:
	var lit := clampf(facing, 0.0, 1.0)
	return dark.lerp(bright, pow(lit, 1.2)).lerp(Color.WHITE, pow(lit, 8.0) * 0.6)

static func _triangles(canvas: CanvasItem, points: PackedVector2Array, colours: PackedColorArray) -> void:
	if points.is_empty(): return
	var order := PackedInt32Array()
	order.resize(points.size())
	for i in points.size(): order[i] = i
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, colours)

## Adds additive triangles to the glow queue.
static func _glow_triangles(glow: Dictionary, points: Array, colours: Array) -> void:
	var tris: PackedVector2Array = glow.tris
	var tri_colours: PackedColorArray = glow.tri_colors
	for point: Vector2 in points: tris.append(point)
	for colour: Color in colours: tri_colours.append(colour)
	glow.tris = tris
	glow.tri_colors = tri_colours

## One continuous flame from `root` along `back`: a wavering ribbon that narrows and fades to
## nothing, with a hot inner core on top. One strip, so the trail has no gaps.
static func _flame(glow: Dictionary, root: Vector2, back: Vector2, length: float, spread: float, colour: Color, elapsed: float, seed_value: int) -> void:
	var side := back.orthogonal()
	var hot := colour.lerp(Color(1.0, 0.86, 0.45), 0.35)
	for layer in 2:
		var scale := 1.0 if layer == 0 else 0.32
		var reach := length * (1.0 if layer == 0 else 0.7)
		var segments := 10
		var previous_left := Vector2.ZERO
		var previous_right := Vector2.ZERO
		var previous_colour := Color()
		var points := []
		var colours := []
		for i in segments + 1:
			var t := float(i) / float(segments)
			var sway := sin(elapsed * 9.0 + t * 5.0 + float(seed_value)) * spread * 0.22 * t
			var flicker := 0.85 + 0.15 * sin(elapsed * 23.0 + t * 7.0 + float(seed_value) * 0.7)
			var middle := root + back * reach * t + side * sway
			var half := spread * scale * pow(1.0 - t, 0.75) * flicker * (0.6 + 0.4 * minf(1.0, t * 4.0 + 0.5))
			var tone := hot.lerp(colour.darkened(0.2), t) if layer == 0 else hot.lerp(Color.WHITE, 0.4 * (1.0 - t))
			var shade := Color(tone, (0.55 if layer == 0 else 0.60) * pow(1.0 - t, 1.3))
			var left := middle + side * half
			var right := middle - side * half
			if i > 0:
				points.append_array([previous_left, previous_right, right, previous_left, right, left])
				colours.append_array([previous_colour, previous_colour, shade, previous_colour, shade, shade])
			previous_left = left
			previous_right = right
			previous_colour = shade
		# Behind the crystal, so the flame grows out from under it instead of ending at its rim.
		var tris: PackedVector2Array = glow.back_tris
		var tri_colours: PackedColorArray = glow.back_colors
		for point: Vector2 in points: tris.append(point)
		for shade: Color in colours: tri_colours.append(shade)
		glow.back_tris = tris
		glow.back_colors = tri_colours

## Sparks thrown back out of the dash flame.
static func _sparks(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, back: Vector2, colour: Color, elapsed: float, seed_value: int, speed: float) -> void:
	var side := back.orthogonal()
	for i in 6:
		var phase := fposmod(elapsed * 1.5 * speed + float(i) / 6.0 + float(seed_value % 5) * 0.11, 1.0)
		var lateral := (float(i % 3) - 1.0) * 0.45 + 0.15 * sin(float(i) * 3.1)
		var at := center + back * radius * (1.0 + phase * 2.0 * speed) + side * radius * lateral * (0.5 + phase)
		_shard(canvas, glow, at, radius * (0.13 - 0.07 * phase), back.angle() + PI, colour, 1.0 - phase)

## A small glowing crystal shard: a solid two-tone diamond and a faint bloom.
static func _shard(canvas: CanvasItem, glow: Dictionary, at: Vector2, size: float, angle: float, colour: Color, strength: float) -> void:
	if size <= 0.3 or strength <= 0.02: return
	var along := Vector2.from_angle(angle)
	var across := along.orthogonal()
	var body := PackedVector2Array([at + along * size * 1.4, at + across * size * 0.6, at - along * size, at - across * size * 0.6])
	canvas.draw_colored_polygon(body, Color(colour.lerp(Color.WHITE, 0.35), strength))
	var lit_side := 1.0 if across.dot(Vector2(0.7071, -0.7071)) > 0.0 else -1.0
	canvas.draw_colored_polygon(PackedVector2Array([at + along * size * 1.4, at + across * size * 0.6 * lit_side, at - along * size]), Color(colour.lerp(Color.WHITE, 0.8), strength))
	(glow.spots as Array).append([at, size * 3.2, Color(colour, 0.35 * strength)])

## Shards streaming back along both sides of the chain crystal, tilted outward like spray.
static func _side_shards(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, colour: Color, elapsed: float, seed_value: int, speed: float) -> void:
	for i in 8:
		var phase := fposmod(elapsed * 1.1 * speed + float(i) * 0.125 + float(seed_value % 7) * 0.13, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var unit := Vector2(0.95 - phase * 2.3 * speed, side * (0.80 + 0.32 * phase))
		var at := center + unit.rotated(heading) * radius
		_shard(canvas, glow, at, radius * (0.15 - 0.07 * phase), heading + PI + side * 0.5, colour, 1.0 - phase * 0.9)

## While charging: sparks rush in toward the crystal from all around.
static func _gathering(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, colour: Color, elapsed: float, seed_value: int) -> void:
	for i in 8:
		var phase := fposmod(elapsed * 2.2 + float(i) / 8.0, 1.0)
		var angle := float(i) * TAU / 8.0 + float(seed_value % 9) * 0.3 + elapsed * 0.8
		var at := center + Vector2.from_angle(angle) * radius * (2.4 - 1.6 * phase)
		_shard(canvas, glow, at, radius * 0.09 * (0.5 + phase), angle + PI, colour, phase)

## While dashing: fading copies of the rim left behind.
static func _afterimages(canvas: CanvasItem, glow: Dictionary, rim: PackedVector2Array, back: Vector2, radius: float, colour: Color) -> void:
	for k in range(1, 4):
		var ghost := PackedVector2Array()
		for corner: Vector2 in rim: ghost.append(corner + back * radius * 0.85 * float(k))
		ghost.append(ghost[0])
		var fade := 0.55 / float(k)
		canvas.draw_polyline(ghost, Color(colour, fade), 1.5, true)
		(glow.loops as Array).append([ghost, Color(colour * fade, 1.0), 0.5])

## Bold chevrons on the chain crystal: a dark outline for contrast, a bright fill pulsing from
## back to front like a charge, and a glow copy.
static func _chevrons(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, colour: Color, elapsed: float, dashing: bool) -> void:
	var rate := 12.0 if dashing else 6.0
	for k in CHEVRONS.size():
		var tip: float = CHEVRONS[k]
		var pulse := 0.6 + 0.4 * maxf(0.0, sin(elapsed * rate - float(k) * 1.2))
		# Small, inlaid in the table (user direction 2026-10-14: big ones looked detached).
		var thick := 0.075
		var unit := [Vector2(tip + 0.20, 0.0), Vector2(tip, 0.24), Vector2(tip - thick, 0.24), Vector2(tip + 0.20 - thick * 1.3, 0.0), Vector2(tip - thick, -0.24), Vector2(tip, -0.24)]
		var shape := PackedVector2Array()
		for point: Vector2 in unit: shape.append(center + point.rotated(heading) * radius)
		var outline := PackedVector2Array(shape)
		outline.append(shape[0])
		canvas.draw_polyline(outline, colour.darkened(0.55), maxf(0.8, radius * 0.035), true)
		var fill := colour.lerp(Color.WHITE, 0.30 + 0.45 * pulse)
		var arms := [[0, 1, 2, 3], [0, 3, 4, 5]]
		for quad: Array in arms:
			canvas.draw_colored_polygon(PackedVector2Array([shape[quad[0]], shape[quad[1]], shape[quad[2]], shape[quad[3]]]), fill)
			var corners := []
			var glow_colours := []
			for corner: int in [quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]]:
				corners.append(shape[corner]); glow_colours.append(Color(colour, 0.30 * pulse))
			_glow_triangles(glow, corners, glow_colours)
