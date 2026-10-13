extends RefCounted
## Shared drawing helpers of the space theme (final reference, user brief 2026-10-14): dark navy
## backdrop with nebula masses and a star in the upper right, and meteors that keep the game's
## own colours and outlines but are lit as facetted rocks from that star. Everything is drawn in
## code on top of a few CC0 sprites (assets/theme/CREDITS.md); a missing sprite only removes
## its glow, never the object.

const THEME := "res://assets/theme/"
const LIGHT_DIRECTION := Vector2(-0.62, -0.78)   # Light comes from the upper left.
## The star sits outside the upper right corner; every meteor is lit from there.
const STAR_POSITION := Vector2(1350, -95)
const STAR_COUNT := 110
const SPARKLE_COUNT := 7
## Share of backdrop brightness taken away when the field is crowded.
const CROWD_DIM := 0.18
const WARM := Color(1.0, 0.80, 0.64)
const NAVY := Color(0.06, 0.05, 0.20)
const COOL_SHADOW := Color(0.14, 0.13, 0.45)
const BUFF_COLORS := {"luck": Color("97ff8b"), "explosion": Color("ff7048"), "repair": Color("52f497"), "phase": Color("b385ff"),
	"rapid": Color("48e6e7"), "triple": Color("ffbd47"), "pierce": Color("b9c8ff"), "overcharge": Color("ff5f86"), "absorb": Color("7df5ff")}
const OVAL_STEPS := 10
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

## Backdrop (final reference, user brief 2026-10-14): a baked 1280x720 picture of dark navy
## space with a few broad nebula masses and the star in the upper right corner, sparse dim
## stars and a handful of small sparkles. `dim` (0..1) lowers it when the field is crowded;
## the area behind `focus` (the player) is darkened so shots stay readable.
static func background(canvas: CanvasItem, time: float, dim: float = 0.0, focus: Vector2 = Vector2.INF) -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("05061a"))
	var space := texture("bg_nebula")
	var level := 1.0 - CROWD_DIM * clampf(dim, 0.0, 1.0)
	if space != null: canvas.draw_texture_rect(space, Rect2(0, 0, 1280, 720), false, Color(level, level, level))
	for i in STAR_COUNT:
		var at := Vector2(fposmod(noise(i, 3) * 1280.0 - time * (0.6 + noise(i, 5) * 1.0), 1280.0), noise(i, 7) * 720.0)
		var bright := noise(i, 11) > 0.86
		var alpha := 0.50 + 0.25 * noise(i, 13) if bright else 0.14 + 0.22 * noise(i, 13)
		var star := Color(0.80, 0.86, 1.0, alpha * level)
		if bright: canvas.draw_rect(Rect2(at, Vector2(2, 2)), star)
		else: canvas.draw_rect(Rect2(at, Vector2(1, 1)), star)
	for i in SPARKLE_COUNT:
		var at := Vector2(60.0 + noise(i, 31) * 1160.0, 110.0 + noise(i, 37) * 560.0)
		flare(canvas, at, 7.0 + 3.0 * noise(i, 41), Color(1.0, 0.45, 0.85, 0.75 * level) if i % 2 == 0 else Color(0.55, 0.75, 1.0, 0.75 * level))
	if focus != Vector2.INF: glow(canvas, focus, 210.0, Color(0.015, 0.015, 0.06, 0.55))

## Tones of one meteor colour, dark to light: deep shadow, cool shadow, dark base, base, lit
## face, highlight. The lit end takes a little of the star's warm light; the colour itself stays.
static func ramp(base: Color) -> Array[Color]:
	return [base.darkened(0.58).lerp(NAVY, 0.30), base.darkened(0.38).lerp(COOL_SHADOW, 0.22), base.darkened(0.16), base,
		base.lightened(0.30).lerp(WARM, 0.18), base.lightened(0.52).lerp(WARM, 0.30)]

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
		var spot := Vector2.from_angle(noise(id, 200 + attempt) * TAU) * (0.10 + 0.34 * noise(id, 230 + attempt))
		var size := 0.13 + 0.09 * noise(id, 260 + attempt)
		var free := true
		for other: Array in craters:
			if spot.distance_to(other[0]) < (size + float(other[1])) * 1.2: free = false
		if free: craters.append([spot, size, noise(id, 290 + attempt) * PI])
	var result := {"inner": inner, "craters": craters}
	_layouts[key] = result
	return result

## A meteor lit by the star in the upper right. `points` is the outline in world space (the
## game's own shape for this meteor, not closed). Side faces take their tone from the way they
## face the star, the top is a fan of facets, craters are cut in with a lit far lip, the star
## side gets a thin warm rim and the far side a dark edge. `boost` (0..1) is a fresh hit.
## Bright spots for the additive glow pass are appended to `glows` as [position, radius, colour].
## All faces of one meteor go to the renderer as a single triangle list, and its edges as three
## line batches, so a crowded field stays cheap.
static func lit_rock(canvas: CanvasItem, center: Vector2, radius: float, points: PackedVector2Array, base: Color, id: int, rotation: float, glows: Array, boost: float = 0.0, with_top: bool = true) -> void:
	var count := points.size()
	if count < 3: return
	var to_star := STAR_POSITION - center
	var light := to_star.normalized()
	# Meteors nearer to the star catch a little more of its light.
	var near := clampf(1.0 - to_star.length() / 1700.0, 0.0, 1.0) * 0.10
	var tones := ramp(base)
	var mesh := PackedVector2Array()
	var paint := PackedColorArray()
	var shade := Color(NAVY, 0.40)
	var shifted := center - light * radius * 0.07
	for i in count: _triangle(mesh, paint, shifted, points[i] - light * radius * 0.07, points[(i + 1) % count] - light * radius * 0.07, shade)
	if with_top and radius >= 6.0:
		var info := layout(id, count)
		var half: int = (count + 1) / 2
		var inner := PackedVector2Array()
		for j in half:
			var middle := (points[2 * j] + points[(2 * j + 1) % count]) * 0.5
			inner.append(center + (middle - center) * float(info.inner[j]) + light * radius * 0.05)
		for j in half:
			var start := 2 * j
			var corner := inner[j]
			var next := inner[(j + 1) % half]
			var last := points[(start + 2) % count] if start + 1 < count else points[0]
			var middle := (points[start] + last + corner + next) * 0.25
			var tone := tones[clampi(int(roundf((0.44 + 0.46 * (middle - center).normalized().dot(light) + near) * 4.0)), 0, 4)]
			if start + 1 < count:
				_triangle(mesh, paint, corner, points[start], points[start + 1], tone)
				_triangle(mesh, paint, corner, points[start + 1], last, tone)
			else: _triangle(mesh, paint, corner, points[start], last, tone)
			_triangle(mesh, paint, corner, last, next, tone)
		var top := center + light * radius * 0.07
		for j in half:
			var from := inner[j]
			var to := inner[(j + 1) % half]
			var facing := ((from + to) * 0.5 - top).normalized().dot(light)
			_triangle(mesh, paint, top, from, to, tones[clampi(int(roundf((0.62 + 0.20 * facing + near) * 4.0)), 2, 4)])
		for crater: Array in info.craters:
			var at := center + (crater[0] as Vector2).rotated(rotation) * radius
			var size := float(crater[1]) * radius
			var turn := rotation + float(crater[2])
			# Lit far lip, pit, then the shadow under the lip that faces away from the star.
			_oval(mesh, paint, at - light * size * 0.16, Vector2(size, size * 0.8), turn, tones[5])
			_oval(mesh, paint, at, Vector2(size * 0.9, size * 0.72), turn, tones[2])
			_oval(mesh, paint, at + light * size * 0.26, Vector2(size * 0.60, size * 0.46), turn, tones[1])
	else:
		# Shaped meteors (darts, wedges): each edge is one face seen from the middle.
		for i in count:
			var from := points[i]
			var to := points[(i + 1) % count]
			var facing := ((from + to) * 0.5 - center).normalized().dot(light)
			_triangle(mesh, paint, center, from, to, tones[clampi(int(roundf((0.50 + 0.42 * facing + near) * 4.0)), 0, 4)])
	var order := PackedInt32Array()
	order.resize(mesh.size())
	for i in mesh.size(): order[i] = i
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, mesh, paint)
	var edge := PackedVector2Array()
	var far := PackedVector2Array()
	var rim := PackedVector2Array()
	var rim_paint := PackedColorArray()
	for i in count:
		var from := points[i]
		var to := points[(i + 1) % count]
		var normal := ((from + to) * 0.5 - center).normalized()
		var facing := normal.dot(light)
		if facing < -0.2:
			far.append(from); far.append(to)
		else:
			edge.append(from); edge.append(to)
		if facing > 0.3:
			var strength := (facing - 0.3) / 0.7
			rim.append(from - normal * 1.6); rim.append(to - normal * 1.6)
			rim_paint.append(Color(WARM, minf(1.0, 0.30 + 0.60 * strength + boost * 0.5)))
			if strength > 0.6 or boost > 0.0: glows.append([(from + to) * 0.5, maxf(8.0, radius * 0.45), Color(WARM, 0.10 * strength + 0.35 * boost)])
	if edge.size() > 0: canvas.draw_multiline(edge, Color(tones[0], 0.85), 1.3, true)
	if far.size() > 0: canvas.draw_multiline(far, NAVY, 2.6, true)
	if rim.size() > 0: canvas.draw_multiline_colors(rim, rim_paint, 1.6, true)

static func _triangle(mesh: PackedVector2Array, paint: PackedColorArray, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	mesh.append(a); mesh.append(b); mesh.append(c)
	paint.append(color); paint.append(color); paint.append(color)

static func _oval(mesh: PackedVector2Array, paint: PackedColorArray, center: Vector2, radius: Vector2, turn: float, color: Color) -> void:
	var previous := center + (Vector2.RIGHT * radius).rotated(turn)
	for i in range(1, OVAL_STEPS + 1):
		var point := center + (Vector2.from_angle(i * TAU / OVAL_STEPS) * radius).rotated(turn)
		_triangle(mesh, paint, center, previous, point, color)
		previous = point

## The fast special meteors (comet, rush): a pale pink-white body with a magenta rim and a long
## sharp pink and violet tail. Ordinary meteors never get a tail.
static func comet(canvas: CanvasItem, center: Vector2, radius: float, points: PackedVector2Array, id: int, rotation: float, velocity: Vector2, glows: Array, boost: float = 0.0) -> void:
	if velocity.length() > 40.0:
		var back := -velocity.normalized()
		var side := back.orthogonal()
		for layer: Array in [[5.6, 0.95, Color(0.55, 0.22, 0.95, 0.42)], [4.2, 0.72, Color(1.0, 0.25, 0.78, 0.55)], [2.6, 0.42, Color(1.0, 0.82, 0.95, 0.85)]]:
			canvas.draw_colored_polygon(PackedVector2Array([center + side * radius * float(layer[1]), center - side * radius * float(layer[1]), center + back * radius * float(layer[0])]), layer[2])
		for offset: float in [-0.75, 0.6]:
			canvas.draw_line(center + side * radius * offset, center + side * radius * offset * 0.4 + back * radius * 4.8, Color(1.0, 0.45, 0.9, 0.6), 2.0, true)
		glows.append([center + back * radius * 1.4, radius * 2.4, Color(1.0, 0.3, 0.8, 0.30)])
	lit_rock(canvas, center, radius, points, Color(1.0, 0.88, 0.94), id, rotation, glows, boost)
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
