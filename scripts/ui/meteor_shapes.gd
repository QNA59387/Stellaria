extends RefCounted
## Meteor art (user brief 2026-10-14, third version): carved rock with deep craters, lit
## dramatically from the upper right. A controlled set of six shapes per size class is built
## once. Every vertex of a shape carries the direction its surface faces, so
## shaders/rocklight.gdshader can light it per pixel: the light stays in the upper right however
## the meteor turns, because the directions are turned with the meteor before they are sent.
##
## A shape has: a dented, uneven outline; a ring of steep cut faces along the rim (the chamfer);
## a few broad faces inside that lean different ways and do not meet in the middle; and craters
## made of a raised lip, a steep inner wall and a dark floor.

const VARIANTS := 6
const SIZES := ["small", "medium", "large"]
## Direction to the star on screen (upper right).
const LIGHT := Vector2(0.70710678, -0.70710678)
const WARM := Color(1.0, 0.82, 0.70)
const OUTLINE_VERTICES := {"small": [8, 9], "medium": [10, 12], "large": [12, 14]}
## Main craters per size: few and large enough to read at gameplay size.
const CRATER_COUNT := {"small": [1, 2], "medium": [2, 3], "large": [3, 4]}
const CRATER_SIZE := {"small": 0.24, "medium": 0.22, "large": 0.20}
const CRATER_SIDES := 8
## The meteor's own colour per size class.
const BASE := {"small": Color(0.36, 0.86, 0.76), "medium": Color(0.97, 0.42, 0.58), "large": Color(0.56, 0.62, 0.98)}

static var _sets := {}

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

static func _nearest(ring: PackedVector2Array, angle: float) -> int:
	var best := 0
	var best_dot := -2.0
	var direction := Vector2.from_angle(angle)
	for i in ring.size():
		var facing := ring[i].normalized().dot(direction)
		if facing > best_dot:
			best_dot = facing
			best = i
	return best

static func _arc(ring: PackedVector2Array, from: int, to: int) -> Array:
	var points: Array = []
	var i := from
	while true:
		points.append(ring[i])
		if i == to: break
		i = (i + 1) % ring.size()
	return points

## The x and y of a unit surface direction that leans by `lean` (0 = faces the viewer).
static func _facing(lean: Vector2) -> Vector2:
	return lean / sqrt(lean.length_squared() + 1.0)

## Adds one flat face. Its corners lean almost the same way; a little of each corner's own
## position is mixed in so that a broad face has a soft gradient across it.
static func _add_face(shape: Dictionary, corners: Array, lean: Vector2, soft: float, shade: float) -> void:
	var polygon := PackedVector2Array(corners)
	shape.faces.append({"polygon": polygon, "lean": lean})
	_fill(shape, polygon, lean, soft, shade)

## A broad face cut once more along a chord, so that two smaller faces with their own lean
## take its place. The chord runs between two of its corners, never through the middle point.
static func _add_split_face(shape: Dictionary, corners: Array, from: Vector2, seed_value: int, salt: int, soft: float) -> void:
	if corners.size() < 5:
		_add_face(shape, corners, _lean_of(corners, from, seed_value, salt), soft, 1.0)
		return
	var cut := 2 + int(_random(seed_value, 500 + salt) * float(corners.size() - 4) + 0.5)
	var first: Array = corners.slice(0, cut + 1)
	var second: Array = corners.slice(cut) + [corners[0]]
	_add_face(shape, first, _lean_of(first, from, seed_value, salt * 3 + 1), soft, 1.0)
	_add_face(shape, second, _lean_of(second, from, seed_value, salt * 3 + 2), soft, 1.0)

static func _fill(shape: Dictionary, polygon: PackedVector2Array, lean: Vector2, soft: float, shade: float) -> void:
	var order := Geometry2D.triangulate_polygon(polygon)
	if order.is_empty():
		order = PackedInt32Array()
		for i in range(1, polygon.size() - 1):
			order.append(0); order.append(i); order.append(i + 1)
	for i in order:
		shape.corners.append(polygon[i])
		shape.facing.append(_facing(lean + polygon[i] * soft))
		shape.shade.append(shade)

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
	for i in count: ring.append(outline[i] * (0.70 + 0.10 * _random(seed_value, 50 + i)))
	for i in count:
		var next := (i + 1) % count
		var out := ((outline[i] + outline[next]) * 0.5).normalized()
		var lean := out.rotated((_random(seed_value, 70 + i) - 0.5) * 0.5) * (1.25 + 0.5 * _random(seed_value, 90 + i))
		_add_face(shape, [outline[i], outline[next], ring[next], ring[i]], lean, 0.0, 1.0)
		shape.ridges.append([ring[i], ring[next], out])
	# Broad faces inside the ring. None of the layouts lets every face meet in one point of the middle.
	var axis := _random(seed_value, 4) * TAU
	if size == "small":
		var hub := Vector2.from_angle(axis) * 0.20
		var a := _nearest(ring, axis + 1.0)
		var b := _nearest(ring, axis + 1.0 + TAU / 3.0)
		var c := _nearest(ring, axis + 1.0 + 2.0 * TAU / 3.0)
		for pair: Array in [[a, b], [b, c], [c, a]]:
			var corners: Array = _arc(ring, pair[0], pair[1]) + [hub]
			_add_face(shape, corners, _lean_of(corners, hub, seed_value, pair[0]), 0.20, 1.0)
	elif size == "medium":
		var first := Vector2.from_angle(axis) * 0.24
		var second := Vector2.from_angle(axis + PI) * 0.22
		var p := _nearest(ring, axis - 1.05)
		var q := _nearest(ring, axis + 1.05)
		var r := _nearest(ring, axis + PI - 1.0)
		var s := _nearest(ring, axis + PI + 1.0)
		var middle := (first + second) * 0.5
		var salt := 0
		for corners: Array in [_arc(ring, p, q) + [first], _arc(ring, q, r) + [second, first], _arc(ring, r, s) + [second], _arc(ring, s, p) + [first, second]]:
			salt += 1
			# The two flank faces are cut once more.
			if salt % 2 == 0: _add_split_face(shape, corners, middle, seed_value, salt, 0.20)
			else: _add_face(shape, corners, _lean_of(corners, middle, seed_value, salt), 0.20, 1.0)
	else:
		var shift := Vector2.from_angle(axis + 2.0) * 0.07
		var a_point := shift + Vector2.from_angle(axis) * 0.30
		var b_point := shift + Vector2.from_angle(axis + TAU / 3.0) * 0.26
		var c_point := shift + Vector2.from_angle(axis + 2.0 * TAU / 3.0) * 0.32
		var a := _nearest(ring, axis)
		var b := _nearest(ring, axis + TAU / 3.0)
		var c := _nearest(ring, axis + 2.0 * TAU / 3.0)
		# The top face tilts slightly, in its own direction.
		_add_face(shape, [a_point, b_point, c_point], Vector2.from_angle(_random(seed_value, 5) * TAU) * 0.18, 0.10, 1.0)
		var halfway_ab := _nearest(ring, axis + TAU / 6.0)
		var halfway_bc := _nearest(ring, axis + TAU / 2.0)
		var middle_ab := (a_point + b_point) * 0.5
		var middle_bc := (b_point + c_point) * 0.5
		var sides: Array = []
		if halfway_ab != a and halfway_ab != b:
			sides.append(_arc(ring, a, halfway_ab) + [middle_ab, a_point])
			sides.append(_arc(ring, halfway_ab, b) + [b_point, middle_ab])
		else: sides.append(_arc(ring, a, b) + [b_point, a_point])
		if halfway_bc != b and halfway_bc != c:
			sides.append(_arc(ring, b, halfway_bc) + [middle_bc, b_point])
			sides.append(_arc(ring, halfway_bc, c) + [c_point, middle_bc])
		else: sides.append(_arc(ring, b, c) + [c_point, b_point])
		sides.append(_arc(ring, c, a) + [a_point, c_point])
		var salt := 0
		for corners: Array in sides:
			salt += 1
			_add_split_face(shape, corners, shift, seed_value, salt, 0.18)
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

## Which way a broad face leans: away from `from`, by a different amount for each face.
static func _lean_of(corners: Array, from: Vector2, seed_value: int, salt: int) -> Vector2:
	var middle := Vector2.ZERO
	for corner: Vector2 in corners: middle += corner
	middle /= float(corners.size())
	var away := (middle - from).normalized() if middle.distance_to(from) > 0.001 else Vector2.RIGHT
	return away.rotated((_random(seed_value, 400 + salt) - 0.5) * 0.9) * (0.34 + 0.50 * _random(seed_value, 420 + salt))

## A crater is a raised lip, a steep wall that faces inward and a dark floor. Because the wall
## faces inward, the wall away from the light is the lit one and the near wall is in shadow,
## which is what makes it read as a hollow.
static func _add_crater(shape: Dictionary, at: Vector2, size: float, depth: float, turn: float) -> void:
	var squash := Vector2(1.0, 0.86)
	for i in CRATER_SIDES:
		var first := (Vector2.from_angle(i * TAU / CRATER_SIDES) * squash).rotated(turn)
		var second := (Vector2.from_angle((i + 1) * TAU / CRATER_SIDES) * squash).rotated(turn)
		var out := ((first + second) * 0.5).normalized()
		# Lip: rises toward the edge of the hole.
		_ring_quad(shape, at + first * size * 1.26, at + second * size * 1.26, at + second * size, at + first * size, out * 0.55, 1.0)
		# Wall: drops steeply inward.
		_ring_quad(shape, at + first * size, at + second * size, at + second * size * 0.52, at + first * size * 0.52, -out * 1.9 * depth, 0.80)
		# Floor: flat and in the hole's own shadow.
		shape.corners.append(at); shape.corners.append(at + first * size * 0.52); shape.corners.append(at + second * size * 0.52)
		for k in 3:
			shape.facing.append(Vector2.ZERO)
			shape.shade.append(0.50 / depth)

static func _ring_quad(shape: Dictionary, a: Vector2, b: Vector2, c: Vector2, d: Vector2, lean: Vector2, shade: float) -> void:
	for corner: Vector2 in [a, b, c, a, c, d]:
		shape.corners.append(corner)
		shape.facing.append(_facing(lean))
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
	var shift := (_random(seed_value, 7) - 0.5) * 0.10
	var body := (base.lightened(shift) if shift > 0 else base.darkened(-shift)).lerp(Color.WHITE, 0.30 * hit)
	var points: PackedVector2Array = mesh.points
	var colors: PackedColorArray = mesh.colors
	var uvs: PackedVector2Array = mesh.uvs
	var cos_turn := cos(rotation)
	var sin_turn := sin(rotation)
	var corners: PackedVector2Array = shape.corners
	var facing: PackedVector2Array = shape.facing
	var shade: PackedFloat32Array = shape.shade
	for i in corners.size():
		var corner := corners[i]
		var way := facing[i]
		points.append(center + Vector2(corner.x * flip * cos_turn - corner.y * sin_turn, corner.x * flip * sin_turn + corner.y * cos_turn) * radius)
		uvs.append(Vector2(way.x * flip * cos_turn - way.y * sin_turn, way.x * flip * sin_turn + way.y * cos_turn))
		var dim := shade[i]
		colors.append(Color(body.r * dim, body.g * dim, body.b * dim, 1.0))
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
		rim_colors.append(Color(WARM, minf(1.0, 0.35 + 0.65 * strength + hit)))
		# Bloom only on the edges that look almost straight at the star.
		if strength > 0.72 and radius >= 14.0: glows.append([(a + b) * 0.5, radius * 0.42, Color(WARM, 0.20 * strength)])
	mesh.rim = rim
	mesh.rim_colors = rim_colors

static func empty_mesh() -> Dictionary:
	return {"points": PackedVector2Array(), "colors": PackedColorArray(), "uvs": PackedVector2Array(), "edge": PackedVector2Array(), "edge_colors": PackedColorArray(), "rim": PackedVector2Array(), "rim_colors": PackedColorArray(), "glows": []}
