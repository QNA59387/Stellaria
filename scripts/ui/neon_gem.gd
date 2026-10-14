extends RefCounted
## Ordinary meteors as neon cut crystals (user choice 2026-10-14, "plan 2"): small, medium and
## large share one shape and differ only in size and colour. The crystal is a real 3D body (a
## slightly irregular dodecahedron) that tumbles slowly about its own tilted axis, so it reads
## as a ball turning in space rather than a flat badge (user direction 2026-10-14). Each frame
## it is turned and projected: faces toward the viewer are solid pale violet, shaded by the
## star in the upper right, and their edges glow in the size colour (brighter where the faces
## catch the light). There is no separate heavy outline.

## Neon colour per size class.
const COLOUR := {"small": Color(0.24, 1.0, 0.76), "medium": Color(1.0, 0.30, 0.42), "large": Color(0.70, 0.40, 1.0)}
## Direction to the star: upper right on screen (y is down) and toward the viewer.
const LIGHT := Vector3(0.55, -0.55, 0.63)
## Soft glow passes of the front edges in the additive layer: [width in px, opacity].
const GLOW_PASSES := [[14.0, 0.07], [7.0, 0.16], [3.5, 0.34]]
## Face colours: the side away from the star and the side facing it.
const FACE_SHADOW := Color(0.20, 0.12, 0.40)
const FACE_LIT := Color(0.88, 0.82, 1.0)
## How fast the crystal tumbles relative to the meteor's own turn (0.3 rad/s in the rules).
const TUMBLE := 1.5

static var _vertices: Array[Vector3] = []
static var _faces: Array = []        # each: PackedInt32Array of five corners in order
static var _normals: Array[Vector3] = []
static var _edges: Array = []        # each: [a, b, face_a, face_b]

static func _random(seed_value: int, index: int) -> float:
	var value := sin(float(seed_value) * 12.9898 + float(index) * 78.233) * 43758.5453
	return value - floorf(value)

## Builds the shared body once: a dodecahedron with its corners pushed in and out a little
## and squashed slightly, so it reads as a cut rock rather than a perfect solid.
static func _build() -> void:
	if not _vertices.is_empty(): return
	var phi := (1.0 + sqrt(5.0)) / 2.0
	var base: Array[Vector3] = []
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]: base.append(Vector3(x, y, z))
	for a in [-1.0, 1.0]:
		for b in [-1.0, 1.0]:
			base.append(Vector3(0.0, a / phi, b * phi))
			base.append(Vector3(a / phi, b * phi, 0.0))
			base.append(Vector3(a * phi, 0.0, b / phi))
	# Faces: the five corners nearest each face direction (the icosahedron's corners).
	var directions: Array[Vector3] = []
	for a in [-1.0, 1.0]:
		for b in [-1.0, 1.0]:
			directions.append(Vector3(0.0, a * phi, b).normalized())
			directions.append(Vector3(a * phi, b, 0.0).normalized())
			directions.append(Vector3(a, 0.0, b * phi).normalized())
	for direction: Vector3 in directions:
		var corners: Array = []
		for i in base.size():
			if base[i].dot(direction) > 1.3: corners.append(i)
		var side := direction.cross(Vector3.UP if absf(direction.y) < 0.9 else Vector3.RIGHT).normalized()
		var other := direction.cross(side)
		corners.sort_custom(func(a: int, b: int) -> bool: return atan2(base[a].dot(other), base[a].dot(side)) < atan2(base[b].dot(other), base[b].dot(side)))
		_faces.append(PackedInt32Array(corners))
	var longest := 0.0
	for i in base.size():
		var pushed := base[i] * (0.90 + 0.20 * _random(17, i)) * Vector3(1.0, 0.88, 0.94)
		_vertices.append(pushed)
		longest = maxf(longest, pushed.length())
	for i in _vertices.size(): _vertices[i] /= longest
	for face: PackedInt32Array in _faces:
		# Newell normal of the (slightly uneven) face, pointing outward.
		var normal := Vector3.ZERO
		var middle := Vector3.ZERO
		for k in face.size():
			var p := _vertices[face[k]]
			var q := _vertices[face[(k + 1) % face.size()]]
			normal += Vector3((p.y - q.y) * (p.z + q.z), (p.z - q.z) * (p.x + q.x), (p.x - q.x) * (p.y + q.y))
			middle += p
		normal = normal.normalized()
		if normal.dot(middle) < 0.0: normal = -normal
		_normals.append(normal)
	for f in _faces.size():
		var face: PackedInt32Array = _faces[f]
		for k in face.size():
			var a := face[k]
			var b := face[(k + 1) % face.size()]
			if a > b: continue
			for g in _faces.size():
				if g != f and Array(_faces[g]).has(a) and Array(_faces[g]).has(b): _edges.append([a, b, f, g])

static func empty_glow() -> Dictionary:
	return {"points": PackedVector2Array(), "colors": PackedColorArray()}

## Draws one crystal on `canvas` and queues its glowing front edges in `glow`
## (see empty_glow). `turn` is the meteor's own rotation; `hit` (0..1) is a fresh hit.
static func draw(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, turn: float, size: String, seed_value: int, hit: float = 0.0) -> void:
	_build()
	var colour: Color = (COLOUR[size] as Color).lerp(Color.WHITE, 0.6 * hit)
	# Each meteor tumbles about its own axis, tilted toward the viewer so the turn is visible.
	var axis := Vector3(_random(seed_value, 1) - 0.5, _random(seed_value, 2) - 0.5, 0.6 + 0.4 * _random(seed_value, 3)).normalized()
	var start := Basis(Vector3(_random(seed_value, 4), _random(seed_value, 5), _random(seed_value, 6)).normalized(), _random(seed_value, 7) * TAU)
	var spin := Basis(axis, turn * TUMBLE) * start
	var light := LIGHT.normalized()
	var flat := PackedVector2Array()
	flat.resize(_vertices.size())
	for i in _vertices.size():
		var p := spin * _vertices[i]
		flat[i] = center + Vector2(p.x, p.y) * radius
	var lit := PackedFloat32Array()
	lit.resize(_faces.size())
	var front := PackedByteArray()
	front.resize(_faces.size())
	# Faces toward the viewer as one fan-triangle batch (an edge-on face may be too thin to
	# triangulate as a polygon).
	var fill := PackedVector2Array()
	var fill_colours := PackedColorArray()
	for f in _faces.size():
		var normal := spin * (_normals[f] as Vector3)
		front[f] = 1 if normal.z > 0.0 else 0
		lit[f] = maxf(normal.dot(light), 0.0)
		if front[f] == 0: continue
		# Solid pale-violet faces (user direction 2026-10-14), shaded by the star: deep violet
		# away from it, pale lavender toward it, with a hint of the size colour.
		var shine := pow(lit[f], 1.8)
		var tone := FACE_SHADOW.lerp(FACE_LIT, shine).lerp(colour, 0.18)
		var face: PackedInt32Array = _faces[f]
		for k in range(1, face.size() - 1):
			fill.append(flat[face[0]]); fill.append(flat[face[k]]); fill.append(flat[face[k + 1]])
			for n in 3: fill_colours.append(tone)
	if not fill.is_empty():
		var order := PackedInt32Array()
		order.resize(fill.size())
		for i in fill.size(): order[i] = i
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, fill, fill_colours)
	var near := PackedVector2Array()
	var near_colours := PackedColorArray()
	var glow_points: PackedVector2Array = glow.points
	var glow_colours: PackedColorArray = glow.colors
	for edge: Array in _edges:
		var a: Vector2 = flat[edge[0]]
		var b: Vector2 = flat[edge[1]]
		if front[edge[2]] == 1 or front[edge[3]] == 1:
			var catch := maxf(lit[edge[2]] if front[edge[2]] == 1 else 0.0, lit[edge[3]] if front[edge[3]] == 1 else 0.0)
			var line := Color(colour.lerp(Color.WHITE, 0.45 * catch), 0.55 + 0.45 * catch)
			near.append(a); near.append(b)
			near_colours.append(line)
			glow_points.append(a); glow_points.append(b)
			glow_colours.append(Color(colour, 0.6 + 0.4 * catch))
	if not near.is_empty(): canvas.draw_multiline_colors(near, near_colours, 1.6, true)
	glow.points = glow_points
	glow.colors = glow_colours

## Draws the queued front edges wide and soft on an additive canvas, a few batches per frame.
static func draw_glow(canvas: CanvasItem, glow: Dictionary) -> void:
	var points: PackedVector2Array = glow.points
	if points.is_empty(): return
	var colours: PackedColorArray = glow.colors
	for glow_pass: Array in GLOW_PASSES:
		var faded := PackedColorArray()
		faded.resize(colours.size())
		for i in colours.size(): faded[i] = Color(colours[i], colours[i].a * float(glow_pass[1]))
		canvas.draw_multiline_colors(points, faded, float(glow_pass[0]), true)
