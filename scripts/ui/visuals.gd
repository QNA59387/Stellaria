extends RefCounted
## Shared drawing helpers of the space theme (user direction 2026-10-13): deep blue nebula
## background, flat faceted meteors after the user's reference icon, crystals, potions and the ship. Everything is drawn in
## code on top of a few CC0 sprites (assets/theme/CREDITS.md); a missing sprite only removes
## its glow, never the object.

const THEME := "res://assets/theme/"
const LIGHT_DIRECTION := Vector2(-0.62, -0.78)   # Light comes from the upper left.
## Meteors faster than this (px/s) trail a flat comet tail.
const TAIL_SPEED := 150.0
## Crater colour of the plain grey meteor, from the user's reference icon.
const ROCK_PINK := Color("f06e8c")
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
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("06103a"))
	var space := texture("bg_space")
	if space == null: return
	# One seamless 1024 px tile, drifting slowly. Nothing is added on top of it.
	var shift := Vector2(fposmod(time * 5.0, 1024.0), fposmod(time * 2.0, 1024.0))
	for x in 3:
		for y in 2:
			canvas.draw_texture_rect(space, Rect2(Vector2(x * 1024.0, y * 1024.0) - shift, Vector2(1024, 1024)), false)

static func ellipse(center: Vector2, radius: Vector2, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 14: points.append(center + (Vector2.from_angle(i * TAU / 14.0) * radius).rotated(turn))
	return points

## A meteor in the flat style of the user's reference icon: a pale faceted body, a flat band of
## shade away from the light, a few oval craters in the meteor's colour, and a flat comet tail
## while it moves fast. `points` is the outline (not closed).
static func rock(canvas: CanvasItem, center: Vector2, radius: float, points: PackedVector2Array, color: Color, seed_value: int, rotation: float, velocity: Vector2 = Vector2.ZERO) -> void:
	if points.size() < 3: return
	var body := Color.WHITE.lerp(color, 0.10)
	var shade := Color.WHITE.lerp(color, 0.45).lerp(Color(0.27, 0.20, 0.43), 0.25)
	if velocity.length() > TAIL_SPEED:
		var back := -velocity.normalized()
		var side := back.orthogonal()
		canvas.draw_colored_polygon(PackedVector2Array([center + side * radius * 0.95, center - side * radius * 0.95, center + back * radius * 3.6 - side * radius * 0.2]), Color(color.lerp(Color.WHITE, 0.25), 0.6))
		canvas.draw_colored_polygon(PackedVector2Array([center + side * radius * 0.55, center - side * radius * 0.9, center + back * radius * 2.5 - side * radius * 0.75]), Color(color.lerp(Color.WHITE, 0.5), 0.6))
	canvas.draw_colored_polygon(points, shade)
	var lit := PackedVector2Array()
	for point: Vector2 in points: lit.append(center + (point - center) * 0.86 + LIGHT_DIRECTION * radius * 0.11)
	canvas.draw_colored_polygon(lit, body)
	if radius < 7.0: return
	var craters := 3 if radius < 18.0 else 4
	for i in craters:
		var angle := rotation + 0.6 + i * TAU / maxf(1.0, craters - 1.0) + (noise(seed_value, 20 + i) - 0.5) * 0.5
		var distance := radius * (0.44 + 0.10 * noise(seed_value, 40 + i)) if i > 0 else 0.0
		var size := radius * (0.15 + 0.08 * noise(seed_value, 60 + i)) if i > 0 else radius * 0.25
		var at := center + Vector2.from_angle(angle) * distance + LIGHT_DIRECTION * radius * 0.07
		var turn := noise(seed_value, 70 + i) * PI
		canvas.draw_colored_polygon(ellipse(at, Vector2(size, size * 0.76), turn), color.lerp(Color.WHITE, 0.30))
		canvas.draw_colored_polygon(ellipse(at - LIGHT_DIRECTION * size * 0.22, Vector2(size * 0.74, size * 0.52), turn), color)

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
