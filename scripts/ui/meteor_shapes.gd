extends RefCounted
## Ordinary meteor art (user brief 2026-10-14, second version). A controlled set of six
## shapes per size class, each with an irregular rounded outline, three to six broad faces
## that do NOT meet in the middle, and two to five craters. A meteor picks its shape, mirror
## and a slight colour shift from its id, so the same id always looks the same.
## The base look is complete without any shader: faces get a light, base or shadow tone of the
## size's colour from the way they face the upper right. shaders/starlight.gdshader only adds
## a weak warm tint afterwards.

const VARIANTS := 6
const SIZES := ["small", "medium", "large"]
## Light comes from the upper right for every meteor, wherever it is and however it turns.
const LIGHT := Vector2(0.70710678, -0.70710678)
const WARM := Color(1.0, 0.80, 0.66)
const OUTLINE_VERTICES := {"small": [8, 9], "medium": [9, 11], "large": [11, 14]}
const CRATER_COUNT := {"small": [2, 2], "medium": [3, 4], "large": [4, 5]}
const CRATER_SIDES := 8
## [light face, base face, shadow face] per size class.
const PALETTES := {
	"small": [Color(0.74, 0.97, 0.90), Color(0.38, 0.86, 0.76), Color(0.09, 0.37, 0.52)],     # mint, teal shadow
	"medium": [Color(1.0, 0.76, 0.72), Color(0.96, 0.44, 0.58), Color(0.50, 0.16, 0.46)],    # coral, plum shadow
	"large": [Color(0.86, 0.84, 1.0), Color(0.60, 0.67, 0.98), Color(0.22, 0.23, 0.62)],     # periwinkle, indigo shadow
}

static var _sets := {}

static func _random(seed_value: int, index: int) -> float:
	var value := sin(float(seed_value) * 12.9898 + float(index) * 78.233) * 43758.5453
	return value - floorf(value)

## Tones for a meteor of any colour (special kinds keep their own colour).
static func palette_for(color: Color) -> Array:
	return [color.lightened(0.42), color, color.darkened(0.52).lerp(Color(0.20, 0.14, 0.50), 0.30)]

static func size_class(radius: float) -> String:
	return "small" if radius < 16.0 else ("medium" if radius < 28.0 else "large")

## The shape set of one size class, built once.
static func variants(size: String) -> Array:
	if _sets.has(size): return _sets[size]
	var made: Array = []
	for index in VARIANTS: made.append(_build(size, SIZES.find(size) * 100 + index * 7 + 3))
	_sets[size] = made
	return made

## Index into the nearest outline vertex for a direction.
static func _nearest(outline: PackedVector2Array, angle: float) -> int:
	var best := 0
	var best_dot := -2.0
	var direction := Vector2.from_angle(angle)
	for i in outline.size():
		var facing := outline[i].normalized().dot(direction)
		if facing > best_dot:
			best_dot = facing
			best = i
	return best

## Outline vertices from index `from` to `to`, going forward around the meteor.
static func _arc(outline: PackedVector2Array, from: int, to: int) -> Array:
	var points: Array = []
	var i := from
	while true:
		points.append(outline[i])
		if i == to: break
		i = (i + 1) % outline.size()
	return points

static func _face(points: Array, top: bool = false) -> Dictionary:
	var polygon := PackedVector2Array(points)
	var order := Geometry2D.triangulate_polygon(polygon)
	var triangles := PackedVector2Array()
	if order.is_empty():
		# A fallback for an awkward face: triangles from its first corner.
		for i in range(1, polygon.size() - 1):
			triangles.append(polygon[0]); triangles.append(polygon[i]); triangles.append(polygon[i + 1])
	else:
		for i in order: triangles.append(polygon[i])
	var middle := Vector2.ZERO
	for point: Vector2 in polygon: middle += point
	middle /= float(polygon.size())
	return {"triangles": triangles, "direction": middle.normalized() if middle.length() > 0.001 else Vector2.ZERO, "top": top, "polygon": polygon}

static func _build(size: String, seed_value: int) -> Dictionary:
	var range_n: Array = OUTLINE_VERTICES[size]
	var count := int(range_n[0]) + int(_random(seed_value, 1) * (int(range_n[1]) - int(range_n[0]) + 0.999))
	# Rounded and uneven: two slow waves around the rim, never a spike or a deep notch.
	var outline := PackedVector2Array()
	var phase_a := _random(seed_value, 2) * TAU
	var phase_b := _random(seed_value, 3) * TAU
	var longest := 0.0
	for i in count:
		var angle := (float(i) + (_random(seed_value, 10 + i) - 0.5) * 0.45) * TAU / count
		var reach := 0.90 + 0.065 * sin(angle * 2.0 + phase_a) + 0.045 * sin(angle * 3.0 + phase_b) + (_random(seed_value, 30 + i) - 0.5) * 0.05
		outline.append(Vector2.from_angle(angle) * reach)
		longest = maxf(longest, reach)
	for i in count: outline[i] /= longest
	var axis := _random(seed_value, 4) * TAU
	var faces: Array = []
	if size == "small":
		# Three faces meeting at one point well off the middle.
		var hub := Vector2.from_angle(axis) * 0.24
		var a := _nearest(outline, axis + 1.0)
		var b := _nearest(outline, axis + 1.0 + TAU / 3.0)
		var c := _nearest(outline, axis + 1.0 + 2.0 * TAU / 3.0)
		faces.append(_face(_arc(outline, a, b) + [hub]))
		faces.append(_face(_arc(outline, b, c) + [hub]))
		faces.append(_face(_arc(outline, c, a) + [hub]))
	elif size == "medium":
		# A ridge across the meteor between two points, with an end face at each side.
		var first := Vector2.from_angle(axis) * 0.27
		var second := Vector2.from_angle(axis + PI) * 0.25
		var p := _nearest(outline, axis - 1.05)
		var q := _nearest(outline, axis + 1.05)
		var r := _nearest(outline, axis + PI - 1.0)
		var s := _nearest(outline, axis + PI + 1.0)
		faces.append(_face(_arc(outline, p, q) + [first]))
		faces.append(_face(_arc(outline, q, r) + [second, first]))
		faces.append(_face(_arc(outline, r, s) + [second]))
		faces.append(_face(_arc(outline, s, p) + [first, second]))
	else:
		# A three-sided top face, off the middle, and five side faces around it.
		var shift := Vector2.from_angle(axis + 2.0) * 0.08
		var a_point := shift + Vector2.from_angle(axis) * 0.34
		var b_point := shift + Vector2.from_angle(axis + TAU / 3.0) * 0.30
		var c_point := shift + Vector2.from_angle(axis + 2.0 * TAU / 3.0) * 0.36
		var a := _nearest(outline, axis)
		var b := _nearest(outline, axis + TAU / 3.0)
		var c := _nearest(outline, axis + 2.0 * TAU / 3.0)
		faces.append(_face([a_point, b_point, c_point], true))
		# Two of the three sides are split once more, at a rim vertex halfway along.
		var halfway_ab := _nearest(outline, axis + TAU / 6.0)
		var halfway_bc := _nearest(outline, axis + TAU / 2.0)
		var middle_ab := (a_point + b_point) * 0.5
		var middle_bc := (b_point + c_point) * 0.5
		if halfway_ab != a and halfway_ab != b:
			faces.append(_face(_arc(outline, a, halfway_ab) + [middle_ab, a_point]))
			faces.append(_face(_arc(outline, halfway_ab, b) + [b_point, middle_ab]))
		else: faces.append(_face(_arc(outline, a, b) + [b_point, a_point]))
		if halfway_bc != b and halfway_bc != c:
			faces.append(_face(_arc(outline, b, halfway_bc) + [middle_bc, b_point]))
			faces.append(_face(_arc(outline, halfway_bc, c) + [c_point, middle_bc]))
		else: faces.append(_face(_arc(outline, b, c) + [c_point, b_point]))
		faces.append(_face(_arc(outline, c, a) + [a_point, c_point]))
	# Craters: different sizes, apart from each other, clear of the rim.
	var limits: Array = CRATER_COUNT[size]
	var wanted := int(limits[0]) + int(_random(seed_value, 5) * (int(limits[1]) - int(limits[0]) + 0.999))
	var craters: Array = []
	for attempt in 40:
		if craters.size() >= wanted: break
		var crater_size := (0.20 - 0.022 * craters.size()) * (0.85 + 0.3 * _random(seed_value, 60 + attempt))
		var spot := Vector2.from_angle(_random(seed_value, 100 + attempt) * TAU) * (0.08 + 0.50 * _random(seed_value, 140 + attempt))
		if spot.length() + crater_size * 1.25 > 0.74: continue
		var free := true
		for other: Array in craters:
			if spot.distance_to(other[0]) < (crater_size + float(other[1])) * 1.35: free = false
		if free: craters.append([spot, crater_size, _random(seed_value, 180 + attempt) * PI])
	return {"outline": outline, "faces": faces, "craters": craters}

static func _tone(palette: Array, amount: float) -> Color:
	# amount 1 = faces the light, 0 = side on, -1 = faces away.
	if amount >= 0.0: return (palette[1] as Color).lerp(palette[0], pow(amount, 0.8))
	return (palette[1] as Color).lerp(palette[2], pow(-amount, 0.8))

## Adds one meteor to the frame's mesh. `mesh` holds "points", "colors" and "uvs" (the place
## inside the meteor in units of its radius, used by the starlight shader), plus the batched
## lines "edge" / "edge_colors" (dark outline) and "rim" / "rim_colors" (warm rim toward the
## light). `hit` (0..1) is a fresh hit; `lit` false leaves the rim out (comparison mode).
static func append(mesh: Dictionary, center: Vector2, radius: float, size: String, seed_value: int, rotation: float, palette: Array, hit: float = 0.0, lit: bool = true) -> void:
	var shape: Dictionary = variants(size)[posmod(seed_value, VARIANTS)]
	var flip := -1.0 if posmod(seed_value / VARIANTS, 2) == 1 else 1.0
	# A slight shift of brightness per meteor keeps a group from looking stamped.
	var shift := (_random(seed_value, 7) - 0.5) * 0.10
	var tones: Array = []
	for tone: Color in palette:
		var adjusted := tone.lightened(shift) if shift > 0 else tone.darkened(-shift)
		tones.append(adjusted.lerp(Color.WHITE, 0.28 * hit))
	var points: PackedVector2Array = mesh.points
	var colors: PackedColorArray = mesh.colors
	var uvs: PackedVector2Array = mesh.uvs
	var cos_turn := cos(rotation)
	var sin_turn := sin(rotation)
	for face: Dictionary in shape.faces:
		var local: Vector2 = face.direction
		var direction := Vector2(local.x * flip * cos_turn - local.y * sin_turn, local.x * flip * sin_turn + local.y * cos_turn)
		var color := _tone(tones, 0.30 if face.top else direction.dot(LIGHT) * 0.92)
		for corner: Vector2 in face.triangles:
			var unit := Vector2(corner.x * flip * cos_turn - corner.y * sin_turn, corner.x * flip * sin_turn + corner.y * cos_turn)
			points.append(center + unit * radius)
			colors.append(color)
			uvs.append(unit)
	for crater: Array in shape.craters:
		var spot: Vector2 = crater[0]
		var unit_at := Vector2(spot.x * flip * cos_turn - spot.y * sin_turn, spot.x * flip * sin_turn + spot.y * cos_turn)
		var size_unit := float(crater[1])
		var turn := rotation + float(crater[2])
		# A light lip on the side away from the light, the pit, and the shadow the near wall throws into it.
		_oval(points, colors, uvs, center, radius, unit_at - LIGHT * size_unit * 0.14, size_unit * 1.16, turn, _tone(tones, 0.75))
		_oval(points, colors, uvs, center, radius, unit_at, size_unit, turn, _tone(tones, -0.62))
		_oval(points, colors, uvs, center, radius, unit_at + LIGHT * size_unit * 0.24, size_unit * 0.66, turn, _tone(tones, -1.0).darkened(0.22))
	mesh.points = points
	mesh.colors = colors
	mesh.uvs = uvs
	var outline: PackedVector2Array = shape.outline
	var edge: PackedVector2Array = mesh.edge
	var edge_colors: PackedColorArray = mesh.edge_colors
	var rim: PackedVector2Array = mesh.rim
	var rim_colors: PackedColorArray = mesh.rim_colors
	var dark := (tones[2] as Color).darkened(0.45)
	var previous := outline[outline.size() - 1]
	var previous_unit := Vector2(previous.x * flip * cos_turn - previous.y * sin_turn, previous.x * flip * sin_turn + previous.y * cos_turn)
	for corner: Vector2 in outline:
		var unit := Vector2(corner.x * flip * cos_turn - corner.y * sin_turn, corner.x * flip * sin_turn + corner.y * cos_turn)
		var from := center + previous_unit * radius
		var to := center + unit * radius
		var facing := ((previous_unit + unit) * 0.5).normalized().dot(LIGHT)
		edge.append(from); edge.append(to)
		# The outline is strongest away from the light and nearly gone toward it.
		edge_colors.append(Color(dark, 0.90 if facing < 0.2 else 0.45))
		if lit and facing > 0.35:
			var inset := ((previous_unit + unit) * 0.5).normalized() * minf(1.6, radius * 0.05)
			rim.append(from - inset); rim.append(to - inset)
			rim_colors.append(Color(WARM, (0.30 + 0.45 * (facing - 0.35) / 0.65) * (1.0 + hit)))
		previous_unit = unit
	mesh.edge = edge
	mesh.edge_colors = edge_colors
	mesh.rim = rim
	mesh.rim_colors = rim_colors

static func _oval(points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array, center: Vector2, radius: float, at: Vector2, size: float, turn: float, color: Color) -> void:
	var previous := at + (Vector2.RIGHT * Vector2(size, size * 0.82)).rotated(turn)
	for i in range(1, CRATER_SIDES + 1):
		var corner := at + (Vector2.from_angle(i * TAU / CRATER_SIDES) * Vector2(size, size * 0.82)).rotated(turn)
		points.append(center + at * radius); points.append(center + previous * radius); points.append(center + corner * radius)
		colors.append(color); colors.append(color); colors.append(color)
		uvs.append(at); uvs.append(previous); uvs.append(corner)
		previous = corner

static func empty_mesh() -> Dictionary:
	return {"points": PackedVector2Array(), "colors": PackedColorArray(), "uvs": PackedVector2Array(), "edge": PackedVector2Array(), "edge_colors": PackedColorArray(), "rim": PackedVector2Array(), "rim_colors": PackedColorArray()}
