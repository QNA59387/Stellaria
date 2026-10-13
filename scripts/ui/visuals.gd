extends RefCounted
## Shared drawing helpers of the space theme (user direction 2026-10-13): nebula background,
## lit and cratered meteors, glows, crystals, potions and the ship. Everything is drawn in
## code on top of a few CC0 sprites (assets/theme/CREDITS.md); a missing sprite only removes
## its glow, never the object.

const THEME := "res://assets/theme/"
const LIGHT_DIRECTION := Vector2(-0.62, -0.78)   # Light comes from the upper left.
const STONE := Color(0.40, 0.44, 0.56)
const BUFF_COLORS := {"luck": Color("97ff8b"), "explosion": Color("ff7048"), "repair": Color("52f497"), "phase": Color("b385ff"),
	"rapid": Color("48e6e7"), "triple": Color("ffbd47"), "pierce": Color("b9c8ff"), "overcharge": Color("ff5f86"), "absorb": Color("7df5ff")}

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
	var path := "res://assets/fonts/ChakraPetch-SemiBold.ttf"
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

static func background(canvas: CanvasItem, time: float) -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("050a1c"))
	var nebula := texture("bg_nebula")
	if nebula != null:
		# Seamless 1024 px tile, drifting slowly.
		var shift := Vector2(fposmod(time * 5.0, 1024.0), fposmod(time * 2.0, 1024.0))
		for x in 3:
			for y in 2:
				canvas.draw_texture_rect(nebula, Rect2(Vector2(x * 1024.0, y * 1024.0) - shift, Vector2(1024, 1024)), false, Color(0.82, 0.86, 1.0))
	var stars := texture("bg_stars")
	if stars != null:
		var star_shift := Vector2(fposmod(time * 11.0, 1024.0), fposmod(time * 4.5, 1024.0))
		for x in 3:
			for y in 2:
				canvas.draw_texture_rect(stars, Rect2(Vector2(x * 1024.0, y * 1024.0) - star_shift, Vector2(1024, 1024)), false, Color(0.75, 0.85, 1.0, 0.55))
	else:
		for i in 100:
			var at := Vector2((i * 389 + 41) % 1280, (i * 173 + 27) % 720)
			canvas.draw_circle(at, 1.0 if i % 3 else 1.7, Color(0.38, 0.51, 0.67, 0.4))
	# A few stars twinkle.
	for i in 14:
		var at := Vector2(noise(i, 3) * 1280.0, 95.0 + noise(i, 7) * 610.0)
		var pulse := 0.5 + 0.5 * sin(time * (1.3 + noise(i, 11) * 2.2) + i)
		flare(canvas, at, 10.0 + 8.0 * pulse, Color(0.75, 0.9, 1.0, 0.25 + 0.45 * pulse))
	# Keeps shots and warnings readable on the bright parts of the nebula.
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(0.01, 0.02, 0.07, 0.34))

## A meteor body: soft aura, a stone polygon shaded from the upper left, craters, glowing
## veins in the meteor's colour and a bright rim on the lit side.
## `points` is the outline (not closed); `vivid` raises the glow for special meteors.
static func rock(canvas: CanvasItem, center: Vector2, radius: float, points: PackedVector2Array, color: Color, seed_value: int, rotation: float, vivid: float) -> void:
	if points.size() < 3: return
	glow(canvas, center, radius * (1.9 + 0.5 * vivid), Color(color, 0.16 + 0.22 * vivid))
	var stone := STONE.lerp(color, 0.16 + 0.22 * vivid)
	var colors := PackedColorArray()
	for point: Vector2 in points:
		var facing := (point - center).normalized().dot(LIGHT_DIRECTION)
		colors.append(stone.darkened(0.62).lerp(stone.lightened(0.42), clampf(0.5 + 0.5 * facing, 0, 1)))
	canvas.draw_polygon(points, colors)
	# Inner shade: a darker belly away from the light gives the body volume.
	canvas.draw_circle(center - LIGHT_DIRECTION * radius * 0.22, radius * 0.58, Color(stone.darkened(0.7), 0.30))
	canvas.draw_circle(center + LIGHT_DIRECTION * radius * 0.26, radius * 0.40, Color(stone.lightened(0.5), 0.13))
	# Craters, fixed per meteor and turning with it.
	var craters := 2 + int(noise(seed_value, 1) * 3.0) if radius >= 12 else 1
	for i in craters:
		var angle := rotation + noise(seed_value, 20 + i) * TAU
		var at := center + Vector2.from_angle(angle) * radius * (0.18 + 0.36 * noise(seed_value, 40 + i))
		var size := radius * (0.10 + 0.13 * noise(seed_value, 60 + i))
		canvas.draw_circle(at, size, stone.darkened(0.72))
		canvas.draw_arc(at, size, 0.35, 0.35 + PI, 12, Color(stone.lightened(0.55), 0.55), maxf(1.0, size * 0.22), true)
		if vivid > 0.0 and i == 0:
			canvas.draw_circle(at, size * 0.62, Color(color, 0.85))
			canvas.draw_circle(at, size * 0.28, Color(color.lightened(0.7), 0.9))
	# Veins of light for special meteors.
	if vivid > 0.0:
		for i in 3:
			var angle := rotation + noise(seed_value, 80 + i) * TAU
			var bend := angle + (noise(seed_value, 90 + i) - 0.5) * 1.1
			var from := center + Vector2.from_angle(angle) * radius * 0.12
			var middle := center + Vector2.from_angle(angle) * radius * 0.46
			var to := center + Vector2.from_angle(bend) * radius * 0.84
			var vein := PackedVector2Array([from, middle, to])
			canvas.draw_polyline(vein, Color(color, 0.28 * vivid), maxf(3.0, radius * 0.14), true)
			canvas.draw_polyline(vein, Color(color.lightened(0.45), 0.9), maxf(1.2, radius * 0.045), true)
	# Outline, then the lit rim.
	var closed := PackedVector2Array(points)
	closed.append(points[0])
	canvas.draw_polyline(closed, Color(stone.darkened(0.78), 0.95), 2.0, true)
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var facing := ((a + b) * 0.5 - center).normalized().dot(LIGHT_DIRECTION)
		if facing > 0.25: canvas.draw_line(a, b, Color(color.lightened(0.55), 0.35 + 0.55 * facing), 1.6, true)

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
