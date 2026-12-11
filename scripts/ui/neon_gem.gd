extends RefCounted
const TriBatch = preload("res://scripts/ui/tri_batch.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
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
const EnemyBars = preload("res://scripts/ui/enemy_bars.gd")
const GLOW_PASSES := [[10.0, 0.13], [3.5, 0.34]] # two passes (three until 2026-10-30: a third of every meteor's triangles)
## Low-spec quality (world.gd `quality`): one wider pass carrying about the same light.
const GLOW_PASSES_LOW := [[8.0, 0.18]]
static var low_glow := false
## Face colours: the side away from the star and the side facing it.
const FACE_SHADOW := Color(0.20, 0.12, 0.40)
const FACE_LIT := Color(0.88, 0.82, 1.0)
## How fast the crystal tumbles relative to the meteor's own turn (0.3 rad/s in the rules).
const TUMBLE := 1.5

static var _vertices: Array[Vector3] = []
static var _faces: Array = []        # each: PackedInt32Array of five corners in order
static var _normals: Array[Vector3] = []
static var _edges: Array = []        # each: [a, b, face_a, face_b]
## The visible faces of the last crystal drawn: [screen polygon, tone, 3D corners about the centre,
## 3D normal] each, so engravings can be cut into one face in its own plane.
static var last_faces: Array = []

## The target outline (user request 2026-10-16) asks for the silhouette of the biggest crystal drawn while `capture` is on.
static var capture := false
static var best_rim := PackedVector2Array()
static var best_area := 0.0
## Every crystal rim drawn while `capture` is on (screen space), for the silhouette of a many-crystal body (the hull of them).
static var captured: Array = []
## The hulls of the cannon barrels drawn while capturing (a barrel is part of the body that carries it).
static var captured_barrels: Array = []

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

## Draws one crystal on `canvas` and queues its glowing front edges in `glow`
## (see empty_glow). `turn` is the meteor's own rotation; `hit` (0..1) is a fresh hit.
static func draw(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, turn: float, size: String, seed_value: int, hit: float = 0.0, tint: Color = Color(0, 0, 0, 0), palette: Array = [], pose: Dictionary = {}) -> void:
	TriBatch.begin(canvas)
	_draw_shapes(canvas, glow, center, radius, turn, size, seed_value, hit, tint, palette, pose)
	TriBatch.send(canvas) # one draw call (2026-10-29)

static func _draw_shapes(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, turn: float, size: String, seed_value: int, hit: float = 0.0, tint: Color = Color(0, 0, 0, 0), palette: Array = [], pose: Dictionary = {}) -> void:
	_build()
	last_faces = []
	# `tint` (when given) replaces the size colour, for special kinds drawn as crystals.
	var colour: Color = (tint if tint.a > 0.0 else COLOUR[size] as Color).lerp(Color.WHITE, 0.6 * hit)
	# Each meteor tumbles about its own axis, tilted toward the viewer so the turn is visible.
	var spin := Basis.IDENTITY
	# `pose` (optional) fixes the body along an aim: {"angle", "stretch": Vector3 along x/y/z of the
	# model}. The crystal is stretched in model space (so its faces and lighting stay true) and rolls
	# about its long axis.
	var stretch: Vector3 = pose.get("stretch", Vector3.ONE)
	var pre := Basis.IDENTITY
	if pose.has("axis") or pose.has("angle"):
		var aim: Vector3 = pose.get("axis", Vector3(cos(float(pose.get("angle", 0.0))), sin(float(pose.get("angle", 0.0))), 0.0))
		var roll: float = float(pose.roll) if pose.has("roll") else turn * 0.8 + _random(seed_value, 8) * TAU * (0.0 if pose.get("align", false) else 1.0)
		spin = Basis(Quaternion(Vector3.RIGHT, aim.normalized())) * Basis(Vector3(1, 0, 0), roll)
		# "align": a face of the crystal looks straight along the aim, so a cannon can sit flat on it.
		if pose.get("align", false): pre = Basis(Quaternion(_normals[0], Vector3.RIGHT))
		# "point": a corner of the crystal leads along the aim, so stretching it makes a pointed nose.
		if pose.get("point", false): pre = Basis(Quaternion((_vertices[0] as Vector3).normalized(), Vector3.RIGHT))
	else:
		# Posed crystals overwrite the tumble transform; do not calculate it first.
		var axis := Vector3(_random(seed_value, 1) - 0.5, _random(seed_value, 2) - 0.5, 0.6 + 0.4 * _random(seed_value, 3)).normalized()
		var start := Basis(Vector3(_random(seed_value, 4), _random(seed_value, 5), _random(seed_value, 6)).normalized(), _random(seed_value, 7) * TAU)
		spin = Basis(axis, turn * TUMBLE) * start
	var light := LIGHT.normalized()
	var flat := PackedVector2Array()
	flat.resize(_vertices.size())
	var solid: Array[Vector3] = []
	solid.resize(_vertices.size())
	# "taper" (0..1): the front half narrows toward the nose by that much, a sharper point.
	var taper: float = float(pose.get("taper", 0.0))
	var nose_reach := 0.0001
	if taper > 0.0:
		for vertex in _vertices: nose_reach = maxf(nose_reach, ((pre * vertex).x) * stretch.x)
	for i in _vertices.size():
		var m := pre * _vertices[i]
		var shaped := Vector3(m.x * stretch.x, m.y * stretch.y, m.z * stretch.z)
		if taper > 0.0:
			var narrowing := 1.0 - taper * clampf(shaped.x / nose_reach, 0.0, 1.0)
			shaped = Vector3(shaped.x, shaped.y * narrowing, shaped.z * narrowing)
		var p := spin * shaped
		flat[i] = center + Vector2(p.x, p.y) * radius
		solid[i] = p * radius
	if capture:
		# The silhouette of a convex crystal is the hull of its projected corners; this holds for stretched and pointed bodies too, whose edge walk below can fail.
		var outline := Geometry2D.convex_hull(flat)
		if outline.size() >= 2 and outline[0] == outline[outline.size() - 1]: outline.remove_at(outline.size() - 1)
		if outline.size() >= 3: captured.append(outline)
	var lit := PackedFloat32Array()
	lit.resize(_faces.size())
	var front := PackedByteArray()
	front.resize(_faces.size())
	# Faces toward the viewer as one fan-triangle batch (an edge-on face may be too thin to
	# triangulate as a polygon).
	var fill := PackedVector2Array()
	var fill_colours := PackedColorArray()
	for f in _faces.size():
		var base_normal: Vector3 = pre * (_normals[f] as Vector3)
		var normal := spin * Vector3(base_normal.x / stretch.x, base_normal.y / stretch.y, base_normal.z / stretch.z).normalized()
		if taper > 0.0:
			# The narrowed shape bends its faces, so take each normal from the real corners.
			var corners: PackedInt32Array = _faces[f]
			var around := (solid[corners[1]] - solid[corners[0]]).cross(solid[corners[2]] - solid[corners[0]])
			var middle := Vector3.ZERO
			for corner in corners: middle += solid[corner]
			if around.dot(middle) < 0.0: around = -around
			normal = around.normalized()
		front[f] = 1 if normal.z > 0.0 else 0
		lit[f] = maxf(normal.dot(light), 0.0)
		if front[f] == 0: continue
		# Solid pale-violet faces (user direction 2026-10-14), shaded by the star: deep violet
		# away from it, pale lavender toward it, with a hint of the size colour.
		var shine := pow(lit[f], 1.8)
		var tone: Color = (palette[0] as Color).lerp(palette[1] as Color, shine).lerp(colour, 0.06) if palette.size() >= 2 else FACE_SHADOW.lerp(FACE_LIT, shine).lerp(colour, 0.18)
		# Specular: the face that mirrors the star flares toward white.
		tone = tone.lerp(Color.WHITE, pow(lit[f], 10.0) * 0.55)
		# "twinkle" (the clock): each face flashes bright now and then, out of step with the others.
		if pose.has("twinkle"): tone = tone.lerp(Color.WHITE, pow(maxf(0.0, sin(float(pose.twinkle) * 2.6 + float(f) * 1.9 + float(seed_value))), 5.0) * 0.8)
		# A palette may carry a third entry: face opacity, for glassy bodies.
		if palette.size() == 3: tone.a = float(palette[2])
		var face: PackedInt32Array = _faces[f]
		var outline := PackedVector2Array()
		for index in face: outline.append(flat[index])
		var corners3: Array[Vector3] = []
		for index in face: corners3.append(solid[index])
		last_faces.append([outline, tone, corners3, normal, f])
		for k in range(1, face.size() - 1):
			fill.append(flat[face[0]]); fill.append(flat[face[k]]); fill.append(flat[face[k + 1]])
			for n in 3: fill_colours.append(tone)
	if not fill.is_empty():
		TriBatch.on(canvas).add_tris(fill, fill_colours)
	# Line width follows the size (user direction 2026-10-14): thin on small crystals so their
	# faces still show, thicker on large ones.
	var width := clampf(radius * 0.05, 0.7, 2.2)
	# Inner edges: opaque lines (no alpha), so where two meet nothing doubles up.
	var inner := PackedVector2Array()
	var inner_colours := PackedColorArray()
	var next_on_rim := {}
	for edge: Array in _edges:
		var front_a := front[edge[2]] == 1
		var front_b := front[edge[3]] == 1
		if not front_a and not front_b: continue
		if front_a != front_b:
			# Silhouette edge: collected into one closed loop below.
			if not next_on_rim.has(edge[0]): next_on_rim[edge[0]] = []
			if not next_on_rim.has(edge[1]): next_on_rim[edge[1]] = []
			next_on_rim[edge[0]].append(edge[1]); next_on_rim[edge[1]].append(edge[0])
			continue
		var catch := maxf(lit[edge[2]], lit[edge[3]])
		inner.append(flat[edge[0]]); inner.append(flat[edge[1]])
		inner_colours.append(colour.darkened(0.15).lerp(Color.WHITE, 0.45 * catch))
	if not inner.is_empty(): TriBatch.on(canvas).multiline_colours(inner, inner_colours, width * 0.8, false)
	# The silhouette as one closed polyline: its joints are mitred in a single strip, so the
	# corners are no brighter than the sides, in the line and in the glow.
	var loop := _walk(next_on_rim)
	if loop.size() < 3: return
	var rim := PackedVector2Array()
	for i in loop: rim.append(flat[i])
	rim.append(rim[0])
	if capture:
		var area := 0.0
		for i in rim.size() - 1: area += rim[i].x * rim[i + 1].y - rim[i + 1].x * rim[i].y
		area = absf(area) * 0.5
		if area > best_area:
			best_area = area
			best_rim = rim.duplicate()
	if pose.has("rainbow"):
		# Treasure meteor (user request 2026-10-15): the rim runs through the colour wheel and the
		# colours travel round it with the clock `pose.rainbow`.
		var count := rim.size()
		var bright := PackedColorArray()
		var hot := PackedColorArray()
		for i in count:
			var hue := fposmod(float(i) / float(count - 1) + float(pose.rainbow) * 0.35, 1.0)
			bright.append(Color.from_hsv(hue, 0.85, 1.0))
			hot.append(Color.from_hsv(hue, 0.20, 1.0))
		TriBatch.on(canvas).polyline_colours(rim, bright, width * 1.9, false)
		TriBatch.on(canvas).polyline_colours(rim, hot, maxf(0.7, width * 0.6), false)
		if pose.get("halo", true):
			var chunks := 6
			for chunk in chunks:
				var from := int(float(count - 1) * float(chunk) / float(chunks))
				var to := mini(count - 1, int(float(count - 1) * float(chunk + 1) / float(chunks)) + 1)
				(glow.loops as Array).append([rim.slice(from, to + 1), Color.from_hsv(fposmod(float(chunk) / float(chunks) + float(pose.rainbow) * 0.35, 1.0), 0.8, 1.0), clampf(radius / 30.0, 0.35, 1.2)])
	else:
		TriBatch.on(canvas).polyline(rim, colour.lerp(Color.WHITE, 0.25), width * 1.3, false)
		# Hot core of the neon tube.
		TriBatch.on(canvas).polyline(rim, colour.lerp(Color.WHITE, 0.75), maxf(0.6, width * 0.45), false)
		if pose.get("halo", true): (glow.loops as Array).append([rim, colour, clampf(radius / 30.0, 0.35, 1.2)])
	# Soft bloom of the crystal's own colour around it.
	if pose.get("halo", true): (glow.spots as Array).append([center, radius * 1.9, Color(colour, 0.16)])

## Orders silhouette corners into one loop; empty if the silhouette is not a single loop.
static func _walk(next_on_rim: Dictionary) -> PackedInt32Array:
	var loop := PackedInt32Array()
	if next_on_rim.is_empty(): return loop
	var first: int = next_on_rim.keys()[0]
	var previous := -1
	var current := first
	for step in next_on_rim.size():
		loop.append(current)
		var options: Array = next_on_rim[current]
		if options.size() != 2: return PackedInt32Array()
		var following: int = options[0] if options[0] != previous else options[1]
		previous = current
		current = following
		if current == first: return loop
	return PackedInt32Array()

## Glow queue of a frame: silhouette loops ([closed polyline, colour, scale]), additive
## triangles with per-corner colour (flames, shard and chevron glow) and soft bloom spots
## ([position, radius, colour]).
static func empty_glow() -> Dictionary:
	return {"loops": [], "tris": PackedVector2Array(), "tri_colors": PackedColorArray(), "spots": [], "back_tris": PackedVector2Array(), "back_colors": PackedColorArray()}

## Draws the queue on an additive canvas: the bloom spots first, then each silhouette wide and
## soft (one strip per pass, so nothing overlaps within a pass), then the triangles in one batch.
static func draw_glow(canvas: CanvasItem, glow: Dictionary) -> void:
	TriBatch.begin(canvas)
	_draw_glow_shapes(canvas, glow)
	TriBatch.send(canvas) # one draw call (2026-10-29)

static func _draw_glow_shapes(canvas: CanvasItem, glow: Dictionary) -> void:
	for spot: Array in glow.spots: Visuals.glow(canvas, spot[0], float(spot[1]), spot[2])
	# Every loop of one width goes out as one multiline per pass (performance, 2026-10-22: three polylines per crystal edge loop
	# were thousands of commands in a crowd). Segments carry their own colour.
	var groups := {}
	for entry: Array in glow.loops:
		var loop: PackedVector2Array = entry[0]
		if loop.size() < 2: continue
		var width := float(entry[2])
		if not groups.has(width): groups[width] = [PackedVector2Array(), []]
		var group: Array = groups[width]
		var segments: PackedVector2Array = group[0]
		# Only the boss's long rims (37+ points) are traced through every third point (2026-10-30 perf). A crystal's rim is traced in
		# full: tracing every other corner of a 10-11 point silhouette drew an inscribed pentagon inside the meteor that flickered as
		# the corner count crossed the threshold while it tumbled (2026-12-11 user report).
		var stride := 3 if loop.size() > 36 else 1
		var pieces := 0
		var k := 0
		while k < loop.size() - 1:
			var nxt := mini(k + stride, loop.size() - 1)
			segments.append(loop[k]); segments.append(loop[nxt])
			pieces += 1
			k = nxt
		group[0] = segments
		(group[1] as Array).append([pieces, entry[1]])
	for width: float in groups:
		var group: Array = groups[width]
		for glow_pass: Array in (GLOW_PASSES_LOW if low_glow else GLOW_PASSES):
			var colours := PackedColorArray()
			for run: Array in group[1]:
				var colour := Color(run[1], float(glow_pass[1]))
				for k in int(run[0]): colours.append(colour)
			TriBatch.on(canvas).multiline_colours(group[0], colours, float(glow_pass[0]) * width)
	var points: PackedVector2Array = glow.tris
	if points.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), EnemyBars.order(points.size()), points, glow.tri_colors)

## Draws the additive triangles meant to sit behind the crystals (flames) on a canvas that is
## drawn behind the world.
static func draw_glow_back(canvas: CanvasItem, glow: Dictionary) -> void:
	TriBatch.begin(canvas)
	_draw_glow_back_shapes(canvas, glow)
	TriBatch.send(canvas) # one draw call (2026-10-29)

static func _draw_glow_back_shapes(canvas: CanvasItem, glow: Dictionary) -> void:
	var points: PackedVector2Array = glow.back_tris
	if points.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), EnemyBars.order(points.size()), points, glow.back_colors)


## A cannon cut like the crystals: three stacked hexagonal prisms (mount ring, tube, muzzle ring) along
## `direction` from `base`, tipped a little toward the viewer so the muzzle face shows. Faces are
## solid and lit like the crystal faces, edges glow in `colour`; the bore lights with `bore` (0..1).
## Returns the muzzle centre.
static func draw_barrel(canvas: CanvasItem, glow: Dictionary, base3: Vector3, axis_in: Vector3, length: float, half: float, colour: Color, bore: float, palette: Array = [], holes: int = 1, roll: float = 0.0) -> Vector2:
	TriBatch.begin(canvas)
	var result = _draw_barrel_shapes(canvas, glow, base3, axis_in, length, half, colour, bore, palette, holes, roll)
	TriBatch.send(canvas)
	return result

static func _draw_barrel_shapes(canvas: CanvasItem, glow: Dictionary, base3: Vector3, axis_in: Vector3, length: float, half: float, colour: Color, bore: float, palette: Array = [], holes: int = 1, roll: float = 0.0) -> Vector2:
	var axis := axis_in.normalized()
	var u := axis.cross(Vector3(0, 0, 1)).normalized()
	if axis.cross(Vector3(0, 0, 1)).length() < 0.05: u = Vector3.RIGHT
	var v := axis.cross(u).normalized()
	var reach := length
	var light := LIGHT.normalized()
	var sides := 6
	var fill := PackedVector2Array()
	var fill_colours := PackedColorArray()
	var lines := PackedVector2Array()
	var shadow: Color = palette[0] if palette.size() >= 2 else FACE_SHADOW
	var lit_colour: Color = palette[1] if palette.size() >= 2 else FACE_LIT
	var parts := [[0.0, 0.14, 1.18], [0.14, 0.86, 1.0], [0.86, 1.0, 1.18]]
	var origin := base3
	var tip := Vector2.ZERO
	for part: Array in parts:
		var ring0: Array = []
		var ring1: Array = []
		for k in sides:
			var a := TAU * float(k) / float(sides) + 0.26 + roll
			var radial := (u * cos(a) + v * sin(a)) * half * float(part[2])
			ring0.append(origin + axis * reach * float(part[0]) + radial)
			ring1.append(origin + axis * reach * float(part[1]) + radial)
		for k in sides:
			var j := (k + 1) % sides
			var mid_angle := TAU * (float(k) + 0.5) / float(sides) + 0.26 + roll
			var normal := u * cos(mid_angle) + v * sin(mid_angle)
			if normal.z <= 0.0: continue
			var shine := pow(maxf(normal.dot(light), 0.0), 1.8)
			var tone := shadow.lerp(lit_colour, shine).lerp(colour, 0.12)
			for corner: Vector3 in [ring0[k], ring1[k], ring1[j], ring0[k], ring1[j], ring0[j]]:
				fill.append(Vector2(corner.x, corner.y)); fill_colours.append(tone)
			lines.append(Vector2(ring0[k].x, ring0[k].y)); lines.append(Vector2(ring1[k].x, ring1[k].y))
		# End cap toward the muzzle.
		var cap_shine := pow(maxf(axis.dot(light), 0.0), 1.8)
		var cap_tone := shadow.lerp(lit_colour, cap_shine).lerp(colour, 0.12)
		for k in sides:
			var j := (k + 1) % sides
			var centre3: Vector3 = origin + axis * reach * float(part[1])
			for corner: Vector3 in [centre3, ring1[k], ring1[j]]:
				fill.append(Vector2(corner.x, corner.y)); fill_colours.append(cap_tone)
			lines.append(Vector2(ring1[k].x, ring1[k].y)); lines.append(Vector2(ring1[j].x, ring1[j].y))
		# Neon silhouette of this prism.
		var hull_points := PackedVector2Array()
		for corner: Vector3 in ring0 + ring1: hull_points.append(Vector2(corner.x, corner.y))
		var hull := Geometry2D.convex_hull(hull_points)
		TriBatch.on(canvas).add_tris(fill, fill_colours)
		fill.clear(); fill_colours.clear()
		TriBatch.on(canvas).multiline(lines, colour.darkened(0.1).lerp(Color.WHITE, 0.35), 1.0, false)
		lines.clear()
		if capture and hull.size() > 2: captured_barrels.append(PackedVector2Array(hull))
		if hull.size() > 2:
			# No additive glow loop: it is drawn over everything and made the cannon look see-through.
			# Outline like the bodies' neon rim (a coloured tube with a hot core), drawn directly.
			var closed := PackedVector2Array(hull)
			closed.append(hull[0])
			TriBatch.on(canvas).polyline(closed, colour.lerp(Color.WHITE, 0.2), 2.4, false)
			TriBatch.on(canvas).polyline(closed, colour.lerp(Color.WHITE, 0.75), 1.0, false)
		var end3: Vector3 = origin + axis * reach * float(part[1])
		tip = Vector2(end3.x, end3.y)
	# The bore(s): dark hexagons in the muzzle face that glow with the charge; `holes` > 1 is a
	# cluster (one in the middle, the rest round it) for the shotgun.
	var tip3: Vector3 = origin + axis * reach
	var bore_colour := Color(0.06, 0.02, 0.10).lerp(colour.lerp(Color.WHITE, 0.45), 0.25 + 0.75 * bore)
	var spots: Array = [Vector2.ZERO]
	if holes > 1:
		for h in holes - 1:
			spots.append(Vector2.from_angle(PI * 0.25 + roll + TAU * float(h) / float(holes - 1)) * 0.66)
	var spot_size := 0.62 if holes <= 1 else 0.27
	var hole_sides := 6 if holes <= 1 else 12
	for spot: Vector2 in spots:
		var bore_points := PackedVector2Array()
		var centre3: Vector3 = tip3 + (u * spot.x + v * spot.y) * half
		for k in hole_sides:
			var a := TAU * float(k) / float(hole_sides) + 0.26 + roll
			var p := centre3 + (u * cos(a) + v * sin(a)) * half * spot_size
			bore_points.append(Vector2(p.x, p.y))
		TriBatch.on(canvas).polygon(bore_points, Color(0.02, 0.0, 0.05).lerp(bore_colour, 0.5 if holes > 1 else 1.0))
		if holes > 1:
			var rim_loop := PackedVector2Array(bore_points)
			rim_loop.append(bore_points[0])
			TriBatch.on(canvas).polyline(rim_loop, colour.lerp(Color.WHITE, 0.7), 1.6, false)
	(glow.spots as Array).append([tip, half * (1.0 + 1.0 * bore), Color(colour, 0.10 + 0.35 * bore)])
	return tip


## How far the aligned face (see "align") lies from the crystal's centre, in radii.
static func face_reach() -> float:
	_build()
	var face: PackedInt32Array = _faces[0]
	var total := 0.0
	for index in face: total += (_normals[0] as Vector3).dot(_vertices[index])
	return total / float(face.size())


## The turn a crystal drawn with (seed, turn) and no pose has, so parts can ride on it.
static func spin_basis(seed_value: int, turn: float) -> Basis:
	var axis := Vector3(_random(seed_value, 1) - 0.5, _random(seed_value, 2) - 0.5, 0.6 + 0.4 * _random(seed_value, 3)).normalized()
	var start := Basis(Vector3(_random(seed_value, 4), _random(seed_value, 5), _random(seed_value, 6)).normalized(), _random(seed_value, 7) * TAU)
	return Basis(axis, turn * TUMBLE) * start

static func face_count() -> int:
	_build()
	return _faces.size()

## [outward normal, distance from the centre to the face plane (in radii)] of face `index`.
static func face_data(index: int) -> Array:
	_build()
	var face: PackedInt32Array = _faces[index]
	var normal: Vector3 = _normals[index]
	var total := 0.0
	for corner in face: total += normal.dot(_vertices[corner])
	return [normal, total / float(face.size())]
