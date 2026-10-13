extends RefCounted
## Shared drawing helpers of the space theme. Prototype stage (user brief 2026-10-13): a painted
## low-contrast backdrop in two variants and facetted grey ordinary meteors in three size
## classes; special meteors keep the earlier flat style until the prototype is approved. Everything is drawn in
## code on top of a few CC0 sprites (assets/theme/CREDITS.md); a missing sprite only removes
## its glow, never the object.

const THEME := "res://assets/theme/"
const LIGHT_DIRECTION := Vector2(-0.62, -0.78)   # Light comes from the upper left.
## Prototype backdrop: "a" dark navy with a cyan nebula, "b" dark indigo with a violet nebula.
static var background_variant := "a"
const STAR_COUNT := 64
# Ordinary meteors: neutral grey; the shadow side takes the navy of the background.
const METEOR_LIGHT := Color(0.69, 0.71, 0.76)
const METEOR_SHADOW := Color(0.11, 0.13, 0.26)
const METEOR_OUTLINE := Color(0.07, 0.06, 0.17)
const METEOR_RIM := Color(0.62, 0.90, 1.0)
## Unit shapes (radius 1, y down). `planes` are the flat facets, `top` the index of the plane that
## faces the viewer, `craters` are [centre, size, plane index, turn]. Three different silhouettes
## and facet layouts, not one shape at three scales.
const METEOR_SHAPES := {
	"small": {  # a chipped wedge: three planes meeting off-centre
		"outline": [Vector2(-0.55, -0.85), Vector2(0.45, -0.95), Vector2(1.0, -0.15), Vector2(0.6, 0.8), Vector2(-0.35, 0.95), Vector2(-1.0, 0.1)],
		"planes": [
			[Vector2(-0.55, -0.85), Vector2(0.45, -0.95), Vector2(1.0, -0.15), Vector2(-0.1, -0.15)],
			[Vector2(-0.1, -0.15), Vector2(1.0, -0.15), Vector2(0.6, 0.8), Vector2(-0.35, 0.95)],
			[Vector2(-0.55, -0.85), Vector2(-0.1, -0.15), Vector2(-0.35, 0.95), Vector2(-1.0, 0.1)]],
		"top": -1,
		"craters": [[Vector2(0.2, -0.52), 0.19, 0, 0.3]]},
	"medium": {  # a rounded block: a five-sided top plane with five side planes
		"outline": [Vector2(-0.3, -1.0), Vector2(0.5, -0.85), Vector2(1.0, -0.25), Vector2(0.9, 0.45), Vector2(0.3, 1.0), Vector2(-0.5, 0.9), Vector2(-1.0, 0.3), Vector2(-0.85, -0.5)],
		"planes": [
			[Vector2(-0.45, -0.5), Vector2(0.3, -0.45), Vector2(0.5, 0.15), Vector2(-0.05, 0.5), Vector2(-0.6, 0.1)],
			[Vector2(-0.85, -0.5), Vector2(-0.3, -1.0), Vector2(0.5, -0.85), Vector2(0.3, -0.45), Vector2(-0.45, -0.5)],
			[Vector2(0.5, -0.85), Vector2(1.0, -0.25), Vector2(0.9, 0.45), Vector2(0.5, 0.15), Vector2(0.3, -0.45)],
			[Vector2(0.5, 0.15), Vector2(0.9, 0.45), Vector2(0.3, 1.0), Vector2(-0.05, 0.5)],
			[Vector2(-0.05, 0.5), Vector2(0.3, 1.0), Vector2(-0.5, 0.9), Vector2(-1.0, 0.3), Vector2(-0.6, 0.1)],
			[Vector2(-0.6, 0.1), Vector2(-1.0, 0.3), Vector2(-0.85, -0.5), Vector2(-0.45, -0.5)]],
		"top": 0,
		"craters": [[Vector2(-0.05, -0.08), 0.24, 0, 0.2], [Vector2(-0.38, 0.62), 0.13, 4, 1.1]]},
	"large": {  # a long boulder with a notch: a six-sided top plane with six side planes
		"outline": [Vector2(-0.55, -0.9), Vector2(0.1, -1.0), Vector2(0.7, -0.75), Vector2(1.0, -0.1), Vector2(0.8, 0.55), Vector2(0.35, 0.95), Vector2(-0.25, 0.8), Vector2(-0.7, 0.95), Vector2(-1.0, 0.35), Vector2(-0.9, -0.4)],
		"planes": [
			[Vector2(-0.5, -0.45), Vector2(0.1, -0.6), Vector2(0.6, -0.3), Vector2(0.55, 0.3), Vector2(0.0, 0.5), Vector2(-0.6, 0.25)],
			[Vector2(-0.9, -0.4), Vector2(-0.55, -0.9), Vector2(0.1, -1.0), Vector2(0.1, -0.6), Vector2(-0.5, -0.45)],
			[Vector2(0.1, -1.0), Vector2(0.7, -0.75), Vector2(1.0, -0.1), Vector2(0.6, -0.3), Vector2(0.1, -0.6)],
			[Vector2(0.6, -0.3), Vector2(1.0, -0.1), Vector2(0.8, 0.55), Vector2(0.55, 0.3)],
			[Vector2(0.55, 0.3), Vector2(0.8, 0.55), Vector2(0.35, 0.95), Vector2(-0.25, 0.8), Vector2(0.0, 0.5)],
			[Vector2(0.0, 0.5), Vector2(-0.25, 0.8), Vector2(-0.7, 0.95), Vector2(-1.0, 0.35), Vector2(-0.6, 0.25)],
			[Vector2(-0.6, 0.25), Vector2(-1.0, 0.35), Vector2(-0.9, -0.4), Vector2(-0.5, -0.45)]],
		"top": 0,
		"craters": [[Vector2(-0.15, -0.12), 0.21, 0, 0.0], [Vector2(0.32, 0.12), 0.12, 0, 0.9], [Vector2(-0.55, 0.6), 0.14, 5, 0.5], [Vector2(0.45, -0.66), 0.10, 2, 0.2]]},
}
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

static func background(canvas: CanvasItem, time: float) -> void:
	# A painted, low-contrast backdrop: dark base, a few broad flat nebula shapes with the middle
	# of the play field and the HUD strip left dark, then sparse tiny stars that are mostly dim.
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("05091a") if background_variant == "a" else Color("09071a"))
	var space := texture("bg_proto_" + background_variant)
	if space != null: canvas.draw_texture_rect(space, Rect2(0, 0, 1280, 720), false)
	for i in STAR_COUNT:
		# Very slow drift; the stars wrap around, the nebula does not move.
		var at := Vector2(fposmod(noise(i, 3) * 1280.0 - time * (0.8 + noise(i, 5) * 1.4), 1280.0), 96.0 + noise(i, 7) * 600.0)
		var bright := noise(i, 11) > 0.82
		var alpha := 0.45 + 0.25 * noise(i, 13) if bright else 0.12 + 0.20 * noise(i, 13)
		var star := Color(0.80, 0.88, 1.0, alpha)
		if bright: canvas.draw_rect(Rect2(at, Vector2(2, 2)), star)
		else: canvas.draw_rect(Rect2(at, Vector2(1, 1)), star)

## An ordinary meteor of one size class ("small", "medium", "large"). Each class has its own
## silhouette and facet layout (METEOR_SHAPES); the facets are lit from the upper left as the
## meteor turns, the shadow side sinks into the navy of the background, and the lit edge has a
## thin cool rim. Neutral grey, flat tones, dark navy-purple outline, craters cut into the planes.
static func meteor(canvas: CanvasItem, center: Vector2, radius: float, size_class: String, rotation: float, seed_value: int) -> void:
	var shape: Dictionary = METEOR_SHAPES[size_class]
	var flip := -1.0 if seed_value % 2 == 1 else 1.0
	var place := func(local: Vector2) -> Vector2: return center + (Vector2(local.x * flip, local.y) * radius).rotated(rotation)
	var planes: Array = shape.planes
	var tones: Array[float] = []
	for index in planes.size():
		var polygon := PackedVector2Array()
		var middle := Vector2.ZERO
		for local: Vector2 in planes[index]:
			polygon.append(place.call(local))
			middle += local
		middle /= float(planes[index].size())
		# The top plane faces the viewer; side planes take the light by the way they face.
		var facing := (Vector2(middle.x * flip, middle.y).rotated(rotation)).normalized().dot(LIGHT_DIRECTION)
		var tone := 0.66 if index == int(shape.top) else clampf(0.42 + 0.46 * facing, 0.0, 1.0)
		tone = roundf(tone * 5.0) / 5.0
		tones.append(tone)
		canvas.draw_colored_polygon(polygon, METEOR_SHADOW.lerp(METEOR_LIGHT, tone))
		var edge := PackedVector2Array(polygon)
		edge.append(polygon[0])
		canvas.draw_polyline(edge, Color(METEOR_OUTLINE, 0.28), 1.0, true)
	for crater: Array in shape.craters:
		var at: Vector2 = place.call(crater[0])
		var size := float(crater[1]) * radius
		var tone: float = tones[int(crater[2])]
		var turn := rotation * flip + float(crater[3])
		# The pit, then its lit inner wall on the side away from the light.
		canvas.draw_colored_polygon(ellipse(at, Vector2(size, size * 0.78), turn), METEOR_SHADOW.lerp(METEOR_LIGHT, maxf(0.0, tone - 0.34)))
		canvas.draw_colored_polygon(ellipse(at - LIGHT_DIRECTION * size * 0.30, Vector2(size * 0.70, size * 0.50), turn), METEOR_SHADOW.lerp(METEOR_LIGHT, minf(1.0, tone + 0.14)))
		canvas.draw_colored_polygon(ellipse(at + LIGHT_DIRECTION * size * 0.10, Vector2(size * 0.62, size * 0.46), turn), METEOR_SHADOW.lerp(METEOR_LIGHT, maxf(0.0, tone - 0.22)))
	var outline := PackedVector2Array()
	for local: Vector2 in shape.outline: outline.append(place.call(local))
	var closed := PackedVector2Array(outline)
	closed.append(outline[0])
	canvas.draw_polyline(closed, METEOR_OUTLINE, 2.0 if radius >= 14.0 else 1.5, true)
	# Cool rim on the edges that face the light, just inside the outline.
	for i in outline.size():
		var from := outline[i]
		var to := outline[(i + 1) % outline.size()]
		var facing := ((from + to) * 0.5 - center).normalized().dot(LIGHT_DIRECTION)
		if facing > 0.45:
			var inset := ((from + to) * 0.5 - center).normalized() * -1.8
			canvas.draw_line(from + inset, to + inset, Color(METEOR_RIM, 0.30 + 0.45 * (facing - 0.45) / 0.55), 1.2, true)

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
