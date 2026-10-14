extends RefCounted
## Meteor art (user brief 2026-10-14, third version): carved rock with deep craters, lit
## dramatically from the upper right. A controlled set of six shapes per size class is built
## once. Every vertex of a shape carries the direction its surface faces, so
## shaders/rocklight.gdshader can light it per pixel: the light stays in the upper right however
## the meteor turns, because the directions are turned with the meteor before they are sent.
##
## A shape is a low-poly ball (user direction 2026-10-14: angular, yet reading as a sphere):
## a dented, uneven outline; a ring of steep cut faces along the rim (the chamfer); irregular
## inner faces cut as Voronoi cells (few and broad: 3, 5 or 7 by size). Each face faces where a
## ball would face at its middle, tilted a little on its own; across the face the direction
## still curves with the ball (user direction 2026-10-14), so light runs over a face as a
## gradient while the cuts between faces stay sharp. Craters sit on the ball: they flatten toward the rim, and
## their lip, wall and floor are lit by the same light, so the wall nearer the star is shaded.

const VARIANTS := 6
const SIZES := ["small", "medium", "large"]
## Direction to the star on screen (upper right).
const LIGHT := Vector2(0.70710678, -0.70710678)
const WARM := Color(1.0, 0.62, 0.79)
const OUTLINE_VERTICES := {"small": [8, 9], "medium": [10, 12], "large": [12, 14]}
## Main craters per size: few and large enough to read at gameplay size.
const CRATER_COUNT := {"small": [1, 2], "medium": [2, 3], "large": [3, 4]}
const CRATER_SIZE := {"small": 0.25, "medium": 0.23, "large": 0.21}
## Six-sided pits like the reference (user direction 2026-10-14).
const CRATER_SIDES := 6
## The meteor's own colour per size class.
const BASE := {"small": Color(0.36, 0.86, 0.76), "medium": Color(0.97, 0.42, 0.58), "large": Color(0.55, 0.48, 0.88)}

static var _sets := {}
static var _colour_cache := {}

static func _random(seed_value: int, index: int) -> float:
	var value := sin(float(seed_value) * 12.9898 + float(index) * 78.233) * 43758.5453
	return value - floorf(value)

static func size_class(radius: float) -> String:
	return "small" if radius < 16.0 else ("medium" if radius < 28.0 else "large")

## The shape set of one size class, built once.
static func variants(size: String) -> Array:
	if _sets.has(size): return _sets[size]
	var made: Array = []
	for index in VARIANTS: made.append(_build(size, SIZES.find(size) * 100 + index * 7 + 3))
	_sets[size] = made
	return made

## Longest x and y a surface direction may have (0.94 is almost edge-on).
const EDGE_ON := 0.94

## The x and y of the direction a ball's surface faces at `spot`, plus a tilt of its own.
static func _sphere(spot: Vector2, tilt: Vector2 = Vector2.ZERO) -> Vector2:
	var facing := spot + tilt
	return facing.normalized() * EDGE_ON if facing.length() > EDGE_ON else facing

static func _centroid(polygon: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for point: Vector2 in polygon: sum += point
	return sum / float(polygon.size())

## How much a face still curves with the ball across its width (0 = flat).
const CURVE := 0.55

## Adds one face facing `facing` at its middle. Each corner adds the ball's own curve from the
## middle to that corner, so light runs across the face; neighbours differ, so cuts stay sharp.
static func _add_face(shape: Dictionary, corners: Array, facing: Vector2, shade: float) -> void:
	var polygon := PackedVector2Array(corners)
	shape.faces.append({"polygon": polygon, "lean": facing})
	var order := Geometry2D.triangulate_polygon(polygon)
	if order.is_empty():
		order = PackedInt32Array()
		for i in range(1, polygon.size() - 1):
			order.append(0); order.append(i); order.append(i + 1)
	# Low-frequency mineral variation per face, fixed in object space, not pixel noise.
	var middle := _centroid(polygon)
	var tint := 0.95 + 0.07 * sin(middle.x * 4.3 + middle.y * 2.8)
	for i in order:
		shape.corners.append(polygon[i])
		shape.facing.append(_sphere(facing + (polygon[i] - middle) * CURVE))
		shape.shade.append(shade * tint)

## Clip a face by a Voronoi bisector. Each cell is a broad irregular facet; no
## shared central hub, and no cracks from independent random triangles.
static func _clip_cell(polygon: PackedVector2Array, normal: Vector2, limit: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	if polygon.is_empty(): return result
	var previous := polygon[polygon.size() - 1]
	var previous_distance := previous.dot(normal) - limit
	for point: Vector2 in polygon:
		var distance := point.dot(normal) - limit
		if (distance <= 0.0) != (previous_distance <= 0.0):
			result.append(previous.lerp(point, previous_distance / (previous_distance - distance)))
		if distance <= 0.0: result.append(point)
		previous = point
		previous_distance = distance
	return result

static func _surface_cells(shape: Dictionary, ring: PackedVector2Array, size: String, seed_value: int) -> void:
	var count := 3 if size == "small" else (5 if size == "medium" else 7)
	var sites := PackedVector2Array()
	var turn := _random(seed_value, 610) * TAU
	# Golden-angle distribution with deterministic jitter avoids rows and regular spokes.
	for i in count:
		var radius := 0.64 * sqrt((float(i) + 0.35) / float(count))
		var angle := turn + float(i) * 2.399963 + (_random(seed_value, 620 + i) - 0.5) * 0.55
		sites.append(Vector2.from_angle(angle) * radius)
	for i in count:
		var cell := ring
		for j in count:
			if i == j: continue
			cell = _clip_cell(cell, sites[j] - sites[i], (sites[j].length_squared() - sites[i].length_squared()) * 0.5)
		if cell.size() < 3: continue
		# Where a ball faces at the middle of the cell, pushed out a little so the ball reads
		# rounder, and tilted on its own so neighbouring faces catch the light differently.
		var tilt := Vector2.from_angle(_random(seed_value, 650 + i) * TAU) * 0.14
		var tone := 0.92 + 0.12 * _random(seed_value, 680 + i)
		_add_face(shape, Array(cell), _sphere(_centroid(cell) * 1.12, tilt), tone)

static func _build(size: String, seed_value: int) -> Dictionary:
	var shape := {"corners": PackedVector2Array(), "facing": PackedVector2Array(), "shade": PackedFloat32Array(), "faces": [], "craters": [], "ridges": []}
	var limits: Array = OUTLINE_VERTICES[size]
	var count := int(limits[0]) + int(_random(seed_value, 1) * (int(limits[1]) - int(limits[0]) + 0.999))
	# Uneven rounded rim with one or two dents, as if pieces had been knocked off.
	var outline := PackedVector2Array()
	var phase_a := _random(seed_value, 2) * TAU
	var phase_b := _random(seed_value, 3) * TAU
	var dent_a := int(_random(seed_value, 8) * count)
	var dent_b := (dent_a + count / 2 + int(_random(seed_value, 9) * 2.0)) % count
	var longest := 0.0
	for i in count:
		var angle := (float(i) + (_random(seed_value, 10 + i) - 0.5) * 0.50) * TAU / count
		var reach := 0.90 + 0.07 * sin(angle * 2.0 + phase_a) + 0.05 * sin(angle * 3.0 + phase_b) + (_random(seed_value, 30 + i) - 0.5) * 0.06
		if i == dent_a or (size != "small" and i == dent_b): reach *= 0.86
		outline.append(Vector2.from_angle(angle) * reach)
		longest = maxf(longest, reach)
	for i in count: outline[i] /= longest
	shape["outline"] = outline
	# Chamfer: a ring of steep cut faces along the rim, each leaning its own way outward.
	var ring := PackedVector2Array()
	for i in count: ring.append(outline[i] * (0.73 + 0.13 * _random(seed_value, 50 + i)))
	for i in count:
		var next := (i + 1) % count
		var out := ((outline[i] + outline[next]) * 0.5).normalized()
		# Near the edge of the ball: almost edge-on, each a little turned along the rim.
		var facing := out.rotated((_random(seed_value, 70 + i) - 0.5) * 0.4) * (0.84 + 0.10 * _random(seed_value, 90 + i))
		_add_face(shape, [outline[i], outline[next], ring[next], ring[i]], _sphere(facing), 0.96)
		shape.ridges.append([outline[i], outline[next], out])
	_surface_cells(shape, ring, size, seed_value)
	# Craters: few, of different size and depth, clear of the rim and of each other.
	var crater_limits: Array = CRATER_COUNT[size]
	var wanted := int(crater_limits[0]) + int(_random(seed_value, 6) * (int(crater_limits[1]) - int(crater_limits[0]) + 0.999))
	for attempt in 140:
		if shape.craters.size() >= wanted: break
		var crater_size: float = float(CRATER_SIZE[size]) * (1.0 - 0.16 * shape.craters.size()) * (0.9 + 0.25 * _random(seed_value, 160 + attempt))
		var spot := Vector2.from_angle(_random(seed_value, 200 + attempt) * TAU) * (0.04 + 0.46 * _random(seed_value, 240 + attempt))
		if spot.length() + crater_size * 1.3 > 0.72: continue
		var free := true
		for other: Array in shape.craters:
			if spot.distance_to(other[0]) < (crater_size + float(other[1])) * 1.32: free = false
		if free: shape.craters.append([spot, crater_size, 0.75 + 0.5 * _random(seed_value, 280 + attempt), _random(seed_value, 320 + attempt) * PI])
	for crater: Array in shape.craters: _add_crater(shape, crater[0], crater[1], crater[2], crater[3])
	return shape

## A crater is a raised lip, a steep wall that faces inward and a floor. All three face where
## the ball faces at that spot, tilted outward (lip) or inward (wall), so the shader lights them
## with the meteor: the wall nearer the star is shaded and the far wall is lit, which is what
## makes it read as a hollow. Toward the rim the crater flattens along the radius, as on a ball.
static func _add_crater(shape: Dictionary, at: Vector2, size: float, depth: float, turn: float) -> void:
	var squash := Vector2(1.0, 0.86)
	var ball := _sphere(at)
	var radial := at.normalized() if at.length() > 0.01 else Vector2.RIGHT
	var flatten := sqrt(maxf(0.35, 1.0 - at.length_squared()))
	var place := func(offset: Vector2) -> Vector2: return at + offset - radial * offset.dot(radial) * (1.0 - flatten)
	var steep := 0.55 * sqrt(depth)
	for i in CRATER_SIDES:
		var first := (Vector2.from_angle(i * TAU / CRATER_SIDES) * squash).rotated(turn)
		var second := (Vector2.from_angle((i + 1) * TAU / CRATER_SIDES) * squash).rotated(turn)
		var out := ((first + second) * 0.5).normalized()
		# Lip: rises toward the edge of the hole.
		_flat_quad(shape, place.call(first * size * 1.22), place.call(second * size * 1.22), place.call(second * size), place.call(first * size), _sphere(ball, out * 0.30), 1.14)
		# Wall: drops steeply inward.
		_flat_quad(shape, place.call(first * size), place.call(second * size), place.call(second * size * 0.52), place.call(first * size * 0.52), _sphere(ball, -out * steep), 0.90)
		# Floor: faces like the ball there, a little darker. Dark floors read as eyes.
		for corner: Vector2 in [at, place.call(first * size * 0.52), place.call(second * size * 0.52)]:
			shape.corners.append(corner)
			shape.facing.append(ball)
			shape.shade.append(0.78)

static func _flat_quad(shape: Dictionary, a: Vector2, b: Vector2, c: Vector2, d: Vector2, facing: Vector2, shade: float) -> void:
	for corner: Vector2 in [a, b, c, a, c, d]:
		shape.corners.append(corner)
		shape.facing.append(facing)
		shape.shade.append(shade)

## Adds one meteor to the frame's mesh. `mesh` holds "points", "colors" (the meteor's colour,
## darkened in hollows) and "uvs" (the direction each point of the surface faces, already
## turned with the meteor), plus the batched lines "edge" / "edge_colors" (dark outline on the
## shadow side) and "rim" / "rim_colors" (sharp highlights on lit edges), and "glows" for the
## few brightest edges ([position, radius, colour]). `hit` (0..1) is a fresh hit.
static func append(mesh: Dictionary, center: Vector2, radius: float, size: String, seed_value: int, rotation: float, base: Color, hit: float = 0.0, highlights: bool = true) -> void:
	var shape: Dictionary = variants(size)[posmod(seed_value, VARIANTS)]
	var flip := -1.0 if posmod(seed_value / VARIANTS, 2) == 1 else 1.0
	# A slight shift of brightness per meteor keeps a group from looking stamped.
	var shift := (float(int(_random(seed_value, 7) * 12.0)) / 11.0 - 0.5) * 0.10
	var body := (base.lightened(shift) if shift > 0 else base.darkened(-shift)).lerp(Color.WHITE, 0.30 * hit)
	var points: PackedVector2Array = mesh.points
	var colors: PackedColorArray = mesh.colors
	var uvs: PackedVector2Array = mesh.uvs
	var cos_turn := cos(rotation)
	var sin_turn := sin(rotation)
	var corners: PackedVector2Array = shape.corners
	var facing: PackedVector2Array = shape.facing
	var shade: PackedFloat32Array = shape.shade
	# Native packed-array transforms avoid a GDScript loop over every vertex each frame.
	var basis_x := Vector2(flip * cos_turn, flip * sin_turn)
	var basis_y := Vector2(-sin_turn, cos_turn)
	points.append_array(Transform2D(basis_x * radius, basis_y * radius, center) * corners)
	uvs.append_array(Transform2D(basis_x, basis_y, Vector2.ZERO) * facing)
	var colour_key := "%s/%d/%s" % [size, posmod(seed_value, VARIANTS), body.to_html()]
	var vertex_colours: PackedColorArray
	if hit <= 0.0 and _colour_cache.has(colour_key):
		vertex_colours = _colour_cache[colour_key]
	else:
		vertex_colours = PackedColorArray()
		vertex_colours.resize(shade.size())
		for i in shade.size():
			var dim := shade[i]
			vertex_colours[i] = Color(body.r * dim, body.g * dim, body.b * dim, 1.0)
		if hit <= 0.0:
			if _colour_cache.size() >= 512: _colour_cache.clear()
			_colour_cache[colour_key] = vertex_colours
	colors.append_array(vertex_colours)
	mesh.points = points
	mesh.colors = colors
	mesh.uvs = uvs
	var outline: PackedVector2Array = shape.outline
	var edge: PackedVector2Array = mesh.edge
	var edge_colors: PackedColorArray = mesh.edge_colors
	var dark := body.darkened(0.80).lerp(Color(0.05, 0.03, 0.16), 0.5)
	var previous := outline[outline.size() - 1]
	var previous_unit := Vector2(previous.x * flip * cos_turn - previous.y * sin_turn, previous.x * flip * sin_turn + previous.y * cos_turn)
	for corner: Vector2 in outline:
		var unit := Vector2(corner.x * flip * cos_turn - corner.y * sin_turn, corner.x * flip * sin_turn + corner.y * cos_turn)
		var toward := ((previous_unit + unit) * 0.5).normalized().dot(LIGHT)
		# Outline only where the meteor turns away from the light; the lit side needs none.
		if toward < 0.25:
			edge.append(center + previous_unit * radius); edge.append(center + unit * radius)
			edge_colors.append(Color(dark, 0.85 * clampf((0.25 - toward) / 0.5, 0.25, 1.0)))
		previous_unit = unit
	mesh.edge = edge
	mesh.edge_colors = edge_colors
	if not highlights: return
	# Sharp highlights where the cut rim meets the inner faces on the lit side.
	var rim: PackedVector2Array = mesh.rim
	var rim_colors: PackedColorArray = mesh.rim_colors
	var glows: Array = mesh.glows
	var glow_count := 0
	for ridge: Array in shape.ridges:
		var out: Vector2 = ridge[2]
		var toward := Vector2(out.x * flip * cos_turn - out.y * sin_turn, out.x * flip * sin_turn + out.y * cos_turn).dot(LIGHT)
		if toward < 0.45: continue
		var from: Vector2 = ridge[0]
		var to: Vector2 = ridge[1]
		var a := center + Vector2(from.x * flip * cos_turn - from.y * sin_turn, from.x * flip * sin_turn + from.y * cos_turn) * radius
		var b := center + Vector2(to.x * flip * cos_turn - to.y * sin_turn, to.x * flip * sin_turn + to.y * cos_turn) * radius
		var strength := (toward - 0.45) / 0.55
		rim.append(a); rim.append(b)
		rim_colors.append(Color(body.lerp(WARM, 0.55).lightened(0.35), minf(1.0, 0.45 + 0.55 * strength + hit)))
		# Bloom only on the edges that look almost straight at the star.
		if strength > 0.60 and radius >= 10.0 and glow_count < 3:
			# A broad, low-opacity bloom spills beyond the silhouette, not a white spot.
			glows.append([center + ((a + b) * 0.5 - center) * 1.10, radius * 0.90, Color(WARM, 0.18 * strength)])
			glow_count += 1
	# Soft halo around the whole meteor in its own colour, a little toward the star
	# (user direction 2026-10-14): the rock glows against space instead of a grey haze.
	glows.append([center + LIGHT * radius * 0.15, radius * 1.9, Color(body.lerp(WARM, 0.35), 0.22)])
	mesh.rim = rim
	mesh.rim_colors = rim_colors

static func empty_mesh() -> Dictionary:
	return {"points": PackedVector2Array(), "colors": PackedColorArray(), "uvs": PackedVector2Array(), "edge": PackedVector2Array(), "edge_colors": PackedColorArray(), "rim": PackedVector2Array(), "rim_colors": PackedColorArray(), "glows": []}
