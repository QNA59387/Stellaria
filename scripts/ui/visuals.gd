extends RefCounted
## Shared drawing helpers of the space theme (user direction 2026-10-14). The backdrop is
## shaders/space.gdshader; meteors keep the game's own colours and outlines and are built here
## as a mesh that shaders/meteor.gdshader lights per pixel from the star in the upper right. Everything is drawn in
## code on top of a few CC0 sprites (assets/theme/CREDITS.md); a missing sprite only removes
## its glow, never the object.

const THEME := "res://assets/theme/"
const LIGHT_DIRECTION := Vector2(-0.62, -0.78)   # Light comes from the upper left.
## The star sits outside the upper right corner; every meteor is lit from there.
const STAR_POSITION := Vector2(1350, -95)
const SPARKLE_COUNT := 7
const WARM := Color(1.0, 0.80, 0.64)
const BUFF_COLORS := {"luck": Color("97ff8b"), "explosion": Color("ff7048"), "repair": Color("52f497"), "phase": Color("b385ff"),
	"rapid": Color("48e6e7"), "triple": Color("ffbd47"), "pierce": Color("b9c8ff"), "overcharge": Color("ff5f86"), "absorb": Color("7df5ff")}
const CRATER_SIDES := 6
## Seams between faces are drawn only on meteors at least this large; smaller ones would look like a web.
const SEAM_RADIUS := 16.0
static var _layouts := {}
static var _textures := {}
static var _fonts := {}

## Loads an imported texture, or reads the PNG directly while the editor has not imported it
## yet (new files, headless runs). Returns null when the file is missing.
static func texture(name: String) -> Texture2D:
	if _textures.has(name): return _textures[name]
	var path := THEME + name + ".png"
	var result: Texture2D = null
	if ResourceLoader.exists(path): result = load(path)
	elif FileAccess.file_exists(path):
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK: result = ImageTexture.create_from_image(image)
	_textures[name] = result
	return result

## The Latin display font for numbers; falls back to the given font.
static func number_font(fallback: Font) -> Font:
	var path := "res://assets/fonts/Orbitron-Bold.ttf"
	if _fonts.has(path): return _fonts[path]
	var result: Font = fallback
	if ResourceLoader.exists(path): result = load(path)
	elif FileAccess.file_exists(path):
		var file := FontFile.new()
		file.data = FileAccess.get_file_as_bytes(path)
		result = file
	_fonts[path] = result
	return result

static func glow(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	var sprite := texture("glow")
	if sprite == null:
		canvas.draw_circle(at, radius * 0.6, Color(color, color.a * 0.35))
		return
	canvas.draw_texture_rect(sprite, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2), false, color)

static func flare(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	var sprite := texture("flare")
	if sprite != null: canvas.draw_texture_rect(sprite, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2), false, color)

## Deterministic 0..1 value from two integers (stable per meteor, no state).
static func noise(a: int, b: int) -> float:
	var value := sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453
	return value - floorf(value)

## A handful of small four-point sparkles over the shader backdrop (shaders/space.gdshader).
static func sparkles(canvas: CanvasItem, level: float) -> void:
	for i in SPARKLE_COUNT:
		var at := Vector2(60.0 + noise(i, 31) * 1160.0, 110.0 + noise(i, 37) * 560.0)
		flare(canvas, at, 7.0 + 3.0 * noise(i, 41), Color(1.0, 0.45, 0.85, 0.75 * level) if i % 2 == 0 else Color(0.55, 0.75, 1.0, 0.75 * level))

## Fallback backdrop when the shader cannot be used: flat dark space.
static func background(canvas: CanvasItem, _time: float = 0.0, _dim: float = 0.0, _focus: Vector2 = Vector2.INF) -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("05061a"))

## Fixed look of one meteor, made once from its id and reused every frame: how far the top
## face reaches toward each side, and where its craters are (unit coordinates).
static func layout(id: int, vertex_count: int) -> Dictionary:
	var key := id * 32 + vertex_count
	if _layouts.has(key): return _layouts[key]
	if _layouts.size() > 600: _layouts.clear()
	var inner: Array[float] = []
	for j in (vertex_count + 1) / 2: inner.append(0.46 + 0.15 * noise(id, 100 + j))
	var craters: Array = []
	var wanted := 2 + int(noise(id, 1) * 2.99)
	for attempt in 14:
		if craters.size() >= wanted: break
		var spot := Vector2.from_angle(noise(id, 200 + attempt) * TAU) * (0.08 + 0.30 * noise(id, 230 + attempt))
		var size := 0.15 + 0.09 * noise(id, 260 + attempt)
		var free := true
		for other: Array in craters:
			if spot.distance_to(other[0]) < (size + float(other[1])) * 1.2: free = false
		if free: craters.append([spot, size, noise(id, 290 + attempt) * PI])
	var result := {"inner": inner, "craters": craters}
	_layouts[key] = result
	return result

## Adds one meteor to the mesh that shaders/meteor.gdshader lights per pixel. `points` is the
## outline in world space (the game's own shape for this meteor, not closed), `base` its own
## colour. `mesh` holds three arrays: "points", "colors" (rgb = colour, a = closeness to the
## outline) and "uvs" (x and y of the surface normal). Side faces lean outward, the top is a
## fan of slightly tilted facets, and craters are six-sided bowls with a raised lip, so the
## shader gives each face its own gradient, a glowing rim toward the star and lit crater walls.
## `boost` (0..1) is a fresh hit. Bright spots for the additive pass go to `glows`.
static func rock_mesh(mesh: Dictionary, center: Vector2, radius: float, points: PackedVector2Array, base: Color, id: int, rotation: float, glows: Array, boost: float = 0.0, with_top: bool = true) -> void:
	var count := points.size()
	if count < 3: return
	var vertices: PackedVector2Array = mesh.points
	var seams: PackedVector2Array = mesh.get("seams", PackedVector2Array())
	var colors: PackedColorArray = mesh.colors
	var normals: PackedVector2Array = mesh.uvs
	var body := base.lerp(Color.WHITE, 0.30 * boost)
	if with_top and radius >= 6.0:
		var info := layout(id, count)
		var half: int = (count + 1) / 2
		var inner := PackedVector2Array()
		for j in half:
			var middle := (points[2 * j] + points[(2 * j + 1) % count]) * 0.5
			inner.append(center + (middle - center) * float(info.inner[j]))
		for j in half:
			var start := 2 * j
			var corner := inner[j]
			var next := inner[(j + 1) % half]
			var last := points[(start + 2) % count] if start + 1 < count else points[0]
			var out := ((points[start] + last + corner + next) * 0.25 - center).normalized()
			# One flat face: steep at the outline, flatter where it meets the top. Neighbouring
			# faces point different ways, so each takes its own tone.
			var low := out * 0.56
			if radius >= SEAM_RADIUS:
				seams.append(corner); seams.append(points[start])
				seams.append(corner); seams.append(next)
			if start + 1 < count:
				_corner(vertices, colors, normals, corner, body, 0.0, low)
				_corner(vertices, colors, normals, points[start], body, 1.0, _lean(out, points[start] - center))
				_corner(vertices, colors, normals, points[start + 1], body, 1.0, _lean(out, points[start + 1] - center))
				_corner(vertices, colors, normals, corner, body, 0.0, low)
				_corner(vertices, colors, normals, points[start + 1], body, 1.0, _lean(out, points[start + 1] - center))
				_corner(vertices, colors, normals, last, body, 1.0, _lean(out, last - center))
			else:
				_corner(vertices, colors, normals, corner, body, 0.0, low)
				_corner(vertices, colors, normals, points[start], body, 1.0, _lean(out, points[start] - center))
				_corner(vertices, colors, normals, last, body, 1.0, _lean(out, last - center))
			_corner(vertices, colors, normals, corner, body, 0.0, low)
			_corner(vertices, colors, normals, last, body, 1.0, _lean(out, last - center))
			_corner(vertices, colors, normals, next, body, 0.0, low)
		for j in half:
			var from := inner[j]
			var to := inner[(j + 1) % half]
			var out := ((from + to) * 0.5 - center).normalized()
			# Each top facet tilts a little differently, like a cut stone.
			var tilt := 0.24 + 0.30 * noise(id, 300 + j)
			if radius >= SEAM_RADIUS * 1.5: seams.append(center); seams.append(from)
			_corner(vertices, colors, normals, center, body, 0.0, out * tilt * 0.7)
			_corner(vertices, colors, normals, from, body, 0.0, out * tilt)
			_corner(vertices, colors, normals, to, body, 0.0, out * tilt)
		for crater: Array in info.craters:
			var at := center + (crater[0] as Vector2).rotated(rotation) * radius
			var size := float(crater[1]) * radius
			var turn := rotation + float(crater[2])
			var pit := body.darkened(0.50)
			var wall := body.darkened(0.14)
			var lip := body.lightened(0.30)
			for i in CRATER_SIDES:
				var first := Vector2.from_angle(turn + i * TAU / CRATER_SIDES)
				var second := Vector2.from_angle(turn + (i + 1) * TAU / CRATER_SIDES)
				# The bowl: walls face inward, so the wall away from the star is the lit one.
				_corner(vertices, colors, normals, at, pit, 0.0, Vector2.ZERO)
				_corner(vertices, colors, normals, at + first * size, wall, 0.0, -first * 0.78)
				_corner(vertices, colors, normals, at + second * size, wall, 0.0, -second * 0.78)
				# The raised lip around it faces outward.
				_corner(vertices, colors, normals, at + first * size, lip, 0.0, first * 0.55)
				_corner(vertices, colors, normals, at + first * size * 1.24, body, 0.0, first * 0.20)
				_corner(vertices, colors, normals, at + second * size * 1.24, body, 0.0, second * 0.20)
				_corner(vertices, colors, normals, at + first * size, lip, 0.0, first * 0.55)
				_corner(vertices, colors, normals, at + second * size * 1.24, body, 0.0, second * 0.20)
				_corner(vertices, colors, normals, at + second * size, lip, 0.0, second * 0.55)
	else:
		# Shaped meteors (darts, wedges): each edge is one face rising to the middle.
		for i in count:
			var from := points[i]
			var to := points[(i + 1) % count]
			var out := ((from + to) * 0.5 - center).normalized()
			_corner(vertices, colors, normals, center, body, 0.0, out * 0.18)
			_corner(vertices, colors, normals, from, body, 1.0, _lean(out, from - center))
			_corner(vertices, colors, normals, to, body, 1.0, _lean(out, to - center))
	mesh.points = vertices
	mesh.seams = seams
	mesh.colors = colors
	mesh.uvs = normals
	# Bloom on the rim that faces the star.
	var toward := (STAR_POSITION - center).normalized()
	for i in count:
		var middle := (points[i] + points[(i + 1) % count]) * 0.5
		var facing := (middle - center).normalized().dot(toward)
		if facing > 0.72 or (boost > 0.0 and facing > 0.2): glows.append([middle, maxf(9.0, radius * 0.55), Color(WARM, 0.16 * facing + 0.40 * boost)])

static func _corner(vertices: PackedVector2Array, colors: PackedColorArray, normals: PackedVector2Array, at: Vector2, color: Color, edge: float, normal: Vector2) -> void:
	vertices.append(at)
	colors.append(Color(color.r, color.g, color.b, edge))
	normals.append(normal)

## Normal of an outline corner of a side face: the face's own direction, bent a little toward
## the corner's direction from the middle so that the face has a gradient across it.
static func _lean(face: Vector2, from_center: Vector2) -> Vector2:
	return (face * 0.88 + from_center.normalized() * 0.12).normalized() * 0.90

## The fast special meteors (comet, rush): a pale pink-white body with a magenta rim and a long
## sharp pink and violet tail. Ordinary meteors never get a tail.
static func comet(canvas: CanvasItem, mesh: Dictionary, center: Vector2, radius: float, points: PackedVector2Array, id: int, rotation: float, velocity: Vector2, glows: Array, boost: float = 0.0) -> void:
	if velocity.length() > 40.0:
		var back := -velocity.normalized()
		var side := back.orthogonal()
		for layer: Array in [[5.6, 0.95, Color(0.55, 0.22, 0.95, 0.42)], [4.2, 0.72, Color(1.0, 0.25, 0.78, 0.55)], [2.6, 0.42, Color(1.0, 0.82, 0.95, 0.85)]]:
			canvas.draw_colored_polygon(PackedVector2Array([center + side * radius * float(layer[1]), center - side * radius * float(layer[1]), center + back * radius * float(layer[0])]), layer[2])
		for offset: float in [-0.75, 0.6]:
			canvas.draw_line(center + side * radius * offset, center + side * radius * offset * 0.4 + back * radius * 4.8, Color(1.0, 0.45, 0.9, 0.6), 2.0, true)
		glows.append([center + back * radius * 1.4, radius * 2.4, Color(1.0, 0.3, 0.8, 0.30)])
	rock_mesh(mesh, center, radius, points, Color(1.0, 0.86, 0.93), id, rotation, glows, boost)
	var closed := PackedVector2Array(points)
	closed.append(points[0])
	canvas.draw_polyline(closed, Color(1.0, 0.30, 0.78, 0.95), 2.2, true)
	glows.append([center, radius * 2.0, Color(1.0, 0.35, 0.8, 0.38)])

## Short flash where a shot lands: a pink-white spark, a few shards flying off, for `part`
## from 1 (just hit) to 0.
static func impact(canvas: CanvasItem, at: Vector2, away: Vector2, part: float, seed_value: int, glows: Array) -> void:
	canvas.draw_circle(at, 2.5 + 5.0 * part, Color(1.0, 0.92, 0.97, 0.95 * part))
	glows.append([at, 30.0, Color(1.0, 0.55, 0.85, 0.85 * part)])
	for i in 4:
		var direction := away.rotated((noise(seed_value, i) - 0.5) * 2.2)
		var from := at + direction * (6.0 + 22.0 * (1.0 - part))
		canvas.draw_line(from, from + direction * (5.0 + 5.0 * noise(seed_value, 10 + i)), Color(1.0, 0.7, 0.9, part), 2.0, true)

static func ellipse(center: Vector2, radius: Vector2, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 12: points.append(center + (Vector2.from_angle(i * TAU / 12.0) * radius).rotated(turn))
	return points

## Experience crystal: a small faceted diamond with a glow.
static func crystal(canvas: CanvasItem, at: Vector2, size: float, color: Color, time: float) -> void:
	var bob := sin(time * 3.0 + at.x * 0.05) * 1.5
	var center := at + Vector2(0, bob)
	glow(canvas, center, size * 2.6, Color(color, 0.42))
	var top := center + Vector2(0, -size)
	var right := center + Vector2(size * 0.68, 0)
	var bottom := center + Vector2(0, size)
	var left := center + Vector2(-size * 0.68, 0)
	canvas.draw_colored_polygon(PackedVector2Array([top, right, bottom, left]), color.darkened(0.25))
	canvas.draw_colored_polygon(PackedVector2Array([top, center, left]), color.lightened(0.55))
	canvas.draw_colored_polygon(PackedVector2Array([top, right, center]), color.lightened(0.2))
	canvas.draw_polyline(PackedVector2Array([top, right, bottom, left, top]), Color(color.lightened(0.7), 0.9), 1.0, true)

## Buff pickup drawn as a potion flask in the buff's colour.
static func potion(canvas: CanvasItem, at: Vector2, color: Color, time: float) -> void:
	var center := at + Vector2(0, sin(time * 3.4 + at.x * 0.03) * 2.5)
	glow(canvas, center, 30.0, Color(color, 0.5))
	# Flask body, neck and cork.
	canvas.draw_circle(center + Vector2(0, 4), 10.5, Color(0.07, 0.10, 0.18, 0.92))
	canvas.draw_rect(Rect2(center + Vector2(-4, -11), Vector2(8, 9)), Color(0.07, 0.10, 0.18, 0.92))
	canvas.draw_circle(center + Vector2(0, 5), 8.0, color.darkened(0.15))
	canvas.draw_rect(Rect2(center + Vector2(-8, -1), Vector2(16, 4)), Color(0.07, 0.10, 0.18, 0.92))
	canvas.draw_circle(center + Vector2(0, 6), 6.5, color)
	canvas.draw_circle(center + Vector2(-3, 3), 2.2, Color(1, 1, 1, 0.75))
	canvas.draw_arc(center + Vector2(0, 4), 10.5, 0, TAU, 24, Color(color.lightened(0.6), 0.95), 1.5, true)
	canvas.draw_rect(Rect2(center + Vector2(-4, -11), Vector2(8, 9)), Color(color.lightened(0.6), 0.95), false, 1.5)
	canvas.draw_rect(Rect2(center + Vector2(-5, -15), Vector2(10, 4)), Color("c79a62"))
	flare(canvas, center + Vector2(5, -3), 9.0, Color(1, 1, 1, 0.5 + 0.4 * sin(time * 5.0 + at.y)))

## The player's ship, nose along `angle` (radians, 0 = right).
static func ship(canvas: CanvasItem, at: Vector2, angle: float, time: float, hit_flash: bool, moving: bool) -> void:
	var forward := Vector2.from_angle(angle)
	var side := forward.orthogonal()
	# Engine flame behind the ship.
	var flame := 16.0 + 5.0 * sin(time * 30.0) + (9.0 if moving else 0.0)
	glow(canvas, at - forward * 16.0, 20.0, Color(0.3, 0.75, 1.0, 0.55))
	canvas.draw_colored_polygon(PackedVector2Array([at - forward * 9.0 + side * 5.0, at - forward * (9.0 + flame), at - forward * 9.0 - side * 5.0]), Color(0.45, 0.85, 1.0, 0.9))
	canvas.draw_colored_polygon(PackedVector2Array([at - forward * 9.0 + side * 2.5, at - forward * (9.0 + flame * 0.55), at - forward * 9.0 - side * 2.5]), Color(0.92, 0.98, 1.0, 0.95))
	var hull := Color.WHITE if hit_flash else Color("e9f1ff")
	var trim := Color.WHITE if hit_flash else Color("3ea0ff")
	# Wings, hull, cockpit.
	canvas.draw_colored_polygon(PackedVector2Array([at + forward * 2.0 + side * 6.0, at - forward * 11.0 + side * 16.0, at - forward * 8.0 + side * 5.0]), trim)
	canvas.draw_colored_polygon(PackedVector2Array([at + forward * 2.0 - side * 6.0, at - forward * 11.0 - side * 16.0, at - forward * 8.0 - side * 5.0]), trim)
	canvas.draw_colored_polygon(PackedVector2Array([at + forward * 20.0, at + side * 7.0 - forward * 4.0, at - forward * 11.0 + side * 5.0, at - forward * 11.0 - side * 5.0, at - side * 7.0 - forward * 4.0]), hull)
	canvas.draw_colored_polygon(PackedVector2Array([at + forward * 20.0, at + side * 7.0 - forward * 4.0, at - forward * 11.0 + side * 5.0, at - forward * 11.0]), hull.darkened(0.16))
	canvas.draw_colored_polygon(PackedVector2Array([at + forward * 11.0, at + side * 3.2 + forward * 1.0, at - forward * 3.0, at - side * 3.2 + forward * 1.0]), Color("1c4f9c") if not hit_flash else Color.WHITE)
	canvas.draw_circle(at + forward * 5.0, 1.6, Color(0.75, 0.95, 1.0))
	canvas.draw_polyline(PackedVector2Array([at + forward * 20.0, at + side * 7.0 - forward * 4.0, at - forward * 11.0 + side * 5.0, at - forward * 11.0 - side * 5.0, at - side * 7.0 - forward * 4.0, at + forward * 20.0]), Color(0.10, 0.20, 0.42, 0.9), 1.2, true)

## A glowing streak: wide soft line, bright core.
static func streak(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	canvas.draw_line(from, to, Color(color, 0.28), width * 2.6, true)
	canvas.draw_line(from, to, color, width, true)
	canvas.draw_line(from.lerp(to, 0.45), to, Color(1, 1, 1, 0.9), maxf(1.0, width * 0.4), true)
