extends RefCounted
## Neon crystal looks for two special meteors: 돌진 (kind 4) is an orange pointed crystal
## trailing one continuous flame; 연쇄 돌진 (kind 5) is a longer, sharper red crystal with arrow
## marks engraved into it and shards along its sides. Both are true 3D crystals. Hitboxes are untouched; only drawing changes.
##
## The dash kinds are cut like gems: a flat top (the table) inside the rim, joined to it by
## sloping bevel faces, lit per face by the star in the upper right; the rim is a neon tube with
## a hot core. They also show what they are doing: while charging (warning) sparks rush inward
## and the crystal brightens and trembles; while dashing the flame stretches and afterimages
## trail behind; while drifting the flame idles. The charge warning is the source game's
## danger lane (bordered corridor, chevrons down the middle, pulsing diamond at the start),
## drawn in neon.

const NeonGem = preload("res://scripts/ui/neon_gem.gd")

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
const CHEVRONS := [-0.66, 0.0, 0.66]

## How far behind the centre a dash crystal's tail reaches (its drawn half length), so the danger
## lane can start at the tail instead of at the middle of the body.
static func tail_reach(radius: float, chain: bool) -> float:
	return radius * 0.88 * (1.75 if chain else 1.7) * 0.95

static func colour_of(chain: bool) -> Color:
	return CHAIN_COLOUR if chain else DASH_COLOUR

## 돌진 and 연쇄 돌진: a gem pointing along `heading`. `charging` and `dashing` are the
## meteor's warning and dash states.
static func dash(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, heading: float, chain: bool, elapsed: float, seed_value: int, hit: float, charging: bool = false, dashing: bool = false, override_colour: Color = Color(0, 0, 0, 0)) -> void:
	var base_colour := override_colour if override_colour.a > 0.0 else colour_of(chain)
	var colour := base_colour.lerp(Color.WHITE, 0.6 * hit)
	var forward := Vector2.from_angle(heading)
	if charging:
		# Trembling while it gathers itself.
		center += Vector2(sin(elapsed * 61.0 + float(seed_value)), cos(elapsed * 53.0)) * radius * 0.04
		colour = colour.lerp(Color.WHITE, 0.18 + 0.12 * sin(elapsed * 18.0))
	# A true 3D crystal: one corner leads along the heading and the body is stretched along it, so
	# the faces slope hard toward a point (steeper and longer for the chain dash).
	var stretch := 1.75 if chain else 1.7
	var thin := 0.72 if chain else 0.80
	var body_radius := radius * 0.88
	var half_length := body_radius * stretch * 0.95
	var tail_at := center - forward * half_length
	var nose := center + forward * half_length
	# Outline used for the afterimages while dashing.
	var rim := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		rim.append(center + forward * cos(a) * half_length + forward.orthogonal() * sin(a) * body_radius * thin)
	(glow.spots as Array).append([center, radius * (3.0 if charging else 2.3), Color(colour, 0.30 if charging else 0.22)])
	if dashing:
		_afterimages(canvas, glow, rim, -forward, radius, colour)
	if chain:
		_flame(glow, tail_at + forward * radius * 0.3, -forward, radius * (3.2 if dashing else 1.4), radius * 0.62, colour, elapsed, seed_value)
		_side_shards(canvas, glow, center, radius, heading, colour, elapsed, seed_value, 2.0 if dashing else 1.0)
	else:
		_flame(glow, tail_at + forward * radius * 0.3, -forward, radius * (3.6 if dashing else 1.9), radius * 0.70, colour, elapsed, seed_value)
		_sparks(canvas, glow, center, radius, -forward, colour, elapsed, seed_value, 2.0 if dashing else 1.0)
	if charging: _gathering(canvas, glow, center, radius, colour, elapsed, seed_value)
	# The crystal rolls slowly about its flight axis, so both flat sides (each engraved the same
	# way on the chain dash) come round to face the viewer.
	var roll := elapsed * (16.0 if dashing else 0.9) + float(seed_value % 6)
	# Keep the infection override on the actual crystal faces as well as its flame/trail.
	_crystal(canvas, glow, center, half_length, heading, roll, colour, chain, elapsed, dashing, radius / 1.18)
	(glow.spots as Array).append([nose, radius * 0.55, Color(colour.lerp(Color.WHITE, 0.6), 0.45)])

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
	canvas.draw_polyline(box, Color(colour, 0.95), 2.0, false)
	canvas.draw_polyline(box, Color(1, 1, 1, 0.45), 1.0, false)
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
		canvas.draw_multiline(marks, Color(colour, 0.35), 6.0, false)
		canvas.draw_multiline(marks, Color(colour.lerp(Color.WHITE, 0.4), 0.95), 2.5, false)
	# Pulsing diamond and ring at the start, like a targeting emblem.
	var size := lane * 0.21 + 4.0 * pulse
	var diamond := PackedVector2Array([from + along * size, from + along.orthogonal() * size, from - along * size, from - along.orthogonal() * size])
	canvas.draw_colored_polygon(diamond, Color(colour, 0.25))
	diamond.append(diamond[0])
	canvas.draw_polyline(diamond, Color(colour, 0.95), 2.0, false)
	canvas.draw_arc(from, lane * 0.45 + 5.0 * pulse, 0.0, TAU, 40, Color(colour, 0.85), 2.0, false)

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
		canvas.draw_polyline(ghost, Color(colour, fade), 1.5, false)
		(glow.loops as Array).append([ghost, Color(colour * fade, 1.0), 0.5])

## The dash crystal as one 3D solid: a pointed nose, a hexagonal body whose two flat sides (top
## and bottom) are long faces, and a short tapered tail. It is turned about its flight axis by
## `roll` and lit per face like the other crystals. On the chain dash both flat faces carry the
## same engraved arrows, so it is symmetric front and back. `half_length` is nose to centre.
static func _crystal(canvas: CanvasItem, glow: Dictionary, center: Vector2, half_length: float, heading: float, roll: float, colour: Color, chain: bool, elapsed: float, dashing: bool, thin: float) -> void:
	var spin := Basis(Vector3(0, 0, 1), heading) * Basis(Vector3(1, 0, 0), roll)
	var width := thin
	var height := width * 0.78
	# The chain dash: a much longer, needle-like nose and a tapering tail (user request 2026-10-22: sharper).
	var rings := [[-0.05, 0.92], [-0.62, 0.92], [-1.0, 0.42]] if chain else [[-0.05, 1.0], [-0.74, 1.0], [-1.0, 0.70]]
	var ring_points: Array = []
	for ring: Array in rings:
		var points3: Array[Vector3] = []
		for k in 6:
			var a := float(k) * TAU / 6.0
			points3.append(spin * Vector3(float(ring[0]) * half_length, cos(a) * width * float(ring[1]), sin(a) * height * float(ring[1])))
		ring_points.append(points3)
	var nose3 := spin * Vector3(half_length * (1.75 if chain else 1.0), 0.0, 0.0)
	var faces: Array = []   # each: [corner list (3D), tag]
	for k in 6:
		var j := (k + 1) % 6
		faces.append([[nose3, ring_points[0][k], ring_points[0][j]], ""])
		faces.append([[ring_points[0][k], ring_points[1][k], ring_points[1][j], ring_points[0][j]], "flat" if k == 1 or k == 4 else ""])
		faces.append([[ring_points[1][k], ring_points[2][k], ring_points[2][j], ring_points[1][j]], ""])
	var light := LIGHT.normalized()
	var dark := colour.darkened(0.62)
	var bright := colour.lerp(Color.WHITE, 0.55)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var lines := PackedVector2Array()
	var hull_points := PackedVector2Array()
	var engraved: Array = []
	for face: Array in faces:
		var corners: Array = face[0]
		var middle3 := Vector3.ZERO
		for corner: Vector3 in corners: middle3 += corner
		middle3 /= float(corners.size())
		var normal: Vector3 = ((corners[1] as Vector3) - (corners[0] as Vector3)).cross((corners[2] as Vector3) - (corners[0] as Vector3)).normalized()
		if normal.dot(middle3) < 0.0: normal = -normal
		for corner: Vector3 in corners: hull_points.append(center + Vector2(corner.x, corner.y))
		if normal.z <= 0.0: continue
		var tone := dark.lerp(bright, pow(maxf(normal.dot(light), 0.0), 1.4))
		tone = tone.lerp(Color.WHITE, pow(maxf(normal.dot(light), 0.0), 8.0) * 0.5)
		for k in range(1, corners.size() - 1):
			for corner: Vector3 in [corners[0], corners[k], corners[k + 1]]:
				points.append(center + Vector2(corner.x, corner.y)); colours.append(tone)
		for k in corners.size():
			var c0: Vector3 = corners[k]
			var c1: Vector3 = corners[(k + 1) % corners.size()]
			lines.append(center + Vector2(c0.x, c0.y)); lines.append(center + Vector2(c1.x, c1.y))
		if chain and face[1] == "flat": engraved.append([corners, normal, middle3])
	_triangles(canvas, points, colours)
	canvas.draw_multiline(lines, colour.lerp(Color.WHITE, 0.45), 1.0, false)
	for item: Array in engraved: _engrave(canvas, center, item[0], item[1], item[2], colour, elapsed, dashing, half_length)
	var hull := Geometry2D.convex_hull(hull_points)
	if NeonGem.capture and hull.size() > 3:
		# The aimed dash crystal's contour is this drawn hull (rolled, stretched, trembling), not a fixed shape.
		var body := PackedVector2Array(hull)
		body.remove_at(body.size() - 1)
		NeonGem.captured.append(body)
	if hull.size() > 2:
		canvas.draw_polyline(hull, colour.lerp(Color.WHITE, 0.25), maxf(1.2, half_length * 0.06), false)
		canvas.draw_polyline(hull, colour.lerp(Color.WHITE, 0.80), maxf(0.6, half_length * 0.025), false)
		(glow.loops as Array).append([hull, colour, clampf(half_length / 40.0, 0.4, 1.3)])

## Three sharp arrows cut into one flat face, in that face's own plane: the floor sunk below the
## surface and every wall lit by its own normal. Laid out inside the face, so nothing sticks out.
## `corners` run nose edge first (0, 3) then tail edge (1, 2).
## Fills a polygon unless it is degenerate (an edge-on face), which the engine refuses to triangulate.
static func _fill(canvas: CanvasItem, polygon: PackedVector2Array, colour: Color) -> void:
	if Geometry2D.triangulate_polygon(polygon).is_empty(): return
	canvas.draw_colored_polygon(polygon, colour)

static func _engrave(canvas: CanvasItem, center: Vector2, corners: Array, normal: Vector3, middle3: Vector3, colour: Color, elapsed: float, dashing: bool, half_length: float) -> void:
	# Along runs tail to nose, the way the arrows point.
	var along3: Vector3 = ((corners[0] - corners[1]) + (corners[3] - corners[2])).normalized()
	var across3 := normal.cross(along3).normalized()
	var length := 0.0
	var across := 0.0
	for corner: Vector3 in corners:
		length = maxf(length, absf((corner - middle3).dot(along3)))
		across = maxf(across, absf((corner - middle3).dot(across3)))
	var scale := minf(length * 0.92, across * 0.80 / 0.24)
	var depth := half_length * 0.05
	var rate := 12.0 if dashing else 6.0
	var light := LIGHT.normalized()
	var dark := colour.darkened(0.62)
	var bright := colour.lerp(Color.WHITE, 0.55)
	for k in CHEVRONS.size():
		var tip: float = CHEVRONS[k]
		var pulse := 0.5 + 0.5 * maxf(0.0, sin(elapsed * rate - float(k) * 1.2))
		var unit := [Vector2(tip + 0.34, 0.0), Vector2(tip - 0.12, 0.24), Vector2(tip - 0.24, 0.24), Vector2(tip + 0.18, 0.0), Vector2(tip - 0.24, -0.24), Vector2(tip - 0.12, -0.24)]
		var top: Array[Vector3] = []
		for point: Vector2 in unit: top.append(middle3 + along3 * point.x * scale + across3 * point.y * scale)
		var sunk: Array[Vector3] = []
		for point3: Vector3 in top: sunk.append(point3 - normal * depth)
		var floor_2d := PackedVector2Array()
		for point3: Vector3 in sunk: floor_2d.append(center + Vector2(point3.x, point3.y))
		var floor_tone := dark.lerp(bright, pow(maxf(normal.dot(light), 0.0), 1.8) * 0.5).lerp(colour, 0.22 * pulse)
		_fill(canvas, PackedVector2Array([floor_2d[0], floor_2d[1], floor_2d[2], floor_2d[3]]), floor_tone)
		_fill(canvas, PackedVector2Array([floor_2d[0], floor_2d[3], floor_2d[4], floor_2d[5]]), floor_tone)
		var centre_top := (top[0] + top[3]) * 0.5
		for i in top.size():
			var j := (i + 1) % top.size()
			var outward := (top[j] - top[i]).cross(normal).normalized()
			if outward.dot((top[i] + top[j]) * 0.5 - centre_top) < 0.0: outward = -outward
			var wall_normal := -outward
			if wall_normal.z <= 0.0: continue
			var tone := dark.lerp(bright, pow(maxf(wall_normal.dot(light), 0.0), 1.2))
			_fill(canvas, PackedVector2Array([center + Vector2(top[i].x, top[i].y), center + Vector2(top[j].x, top[j].y), center + Vector2(sunk[j].x, sunk[j].y), center + Vector2(sunk[i].x, sunk[i].y)]), tone)
		var rim := PackedVector2Array()
		for point3: Vector3 in top: rim.append(center + Vector2(point3.x, point3.y))
		rim.append(rim[0])
		canvas.draw_polyline(rim, Color(colour.darkened(0.55), 0.9), maxf(0.8, half_length * 0.03), false)
