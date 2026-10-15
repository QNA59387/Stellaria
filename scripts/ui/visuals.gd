extends RefCounted
## Shared drawing helpers of the space theme: sprite loading, glow, crystals, buff orbs, the ship,
## shots, comet tails and hit flashes. Meteors are in meteor_shapes.gd; the backdrop is a fixed
## picture set up in world.gd. Everything is drawn in
## code on top of a few CC0 sprites (assets/theme/CREDITS.md); a missing sprite only removes
## its glow, never the object.

const THEME := "res://assets/theme/"
const LIGHT_DIRECTION := Vector2(-0.62, -0.78)   # Light comes from the upper left.
const WARM := Color(1.0, 0.80, 0.64)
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

## Tail of the fast special meteors (comet, rush): long, sharp, pink and violet. Ordinary
## meteors never get one.
static func comet_tail(canvas: CanvasItem, center: Vector2, radius: float, velocity: Vector2, glows: Array) -> void:
	if velocity.length() <= 40.0: return
	var back := -velocity.normalized()
	var side := back.orthogonal()
	for layer: Array in [[5.6, 0.95, Color(0.55, 0.22, 0.95, 0.42)], [4.2, 0.72, Color(1.0, 0.25, 0.78, 0.55)], [2.6, 0.42, Color(1.0, 0.82, 0.95, 0.85)]]:
		canvas.draw_colored_polygon(PackedVector2Array([center + side * radius * float(layer[1]), center - side * radius * float(layer[1]), center + back * radius * float(layer[0])]), layer[2])
	for offset: float in [-0.75, 0.6]:
		canvas.draw_line(center + side * radius * offset, center + side * radius * offset * 0.4 + back * radius * 4.8, Color(1.0, 0.45, 0.9, 0.6), 2.0, true)
	glows.append([center + back * radius * 1.4, radius * 2.4, Color(1.0, 0.3, 0.8, 0.30)])
	glows.append([center, radius * 1.8, Color(1.0, 0.35, 0.8, 0.30)])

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

## Experience crystal (user request 2026-10-15: sharper and cooler): a cut gem that turns about its tall axis
## (its width swings as it does), a lit crown of three facets over a deeper pavilion, the facet nearest the
## star flaring white, a bright outline, a bloom that breathes and a four-point glint that twinkles.
## `color` is the base hue (mint for small, gold for large).
static func crystal(canvas: CanvasItem, at: Vector2, size: float, color: Color, time: float) -> void:
	var phase := at.x * 0.05 + at.y * 0.03
	var bob := sin(time * 3.0 + phase) * 1.8
	var c := at + Vector2(0, bob)
	var turn := time * 1.6 + phase
	var swing := cos(turn)                 # -1..1: which face is toward us
	var wide := size * (0.72 * (0.55 + 0.45 * absf(swing)))
	var breathe := 0.75 + 0.25 * sin(time * 4.0 + phase)
	glow(canvas, c, size * 3.0 * breathe, Color(color, 0.40))
	var top := c + Vector2(0, -size * 1.30)
	var crown_l := c + Vector2(-wide, -size * 0.35)
	var crown_r := c + Vector2(wide, -size * 0.35)
	var mid := c + Vector2(wide * 0.46 * swing, -size * 0.35)     # the crown's middle ridge swings with the turn
	var belt_l := c + Vector2(-wide * 0.78, size * 0.12)
	var belt_r := c + Vector2(wide * 0.78, size * 0.12)
	var tip := c + Vector2(0, size * 1.42)
	var dark := color.darkened(0.55)
	var base := color.darkened(0.15)
	var lit := color.lightened(0.45)
	var hot := color.lerp(Color.WHITE, 0.82)
	# Pavilion (under the belt), then the crown facets.
	canvas.draw_colored_polygon(PackedVector2Array([crown_l, crown_r, tip]), dark)
	canvas.draw_colored_polygon(PackedVector2Array([crown_l, mid, tip]), base.darkened(0.1 + 0.2 * maxf(0.0, swing)))
	canvas.draw_colored_polygon(PackedVector2Array([crown_r, mid, tip]), base.lightened(0.05 + 0.15 * maxf(0.0, -swing)))
	canvas.draw_colored_polygon(PackedVector2Array([top, crown_l, mid]), lit.darkened(0.15 * maxf(0.0, swing)))
	canvas.draw_colored_polygon(PackedVector2Array([top, mid, crown_r]), lit.darkened(0.15 * maxf(0.0, -swing)))
	var flare := clampf(0.5 + 0.5 * sin(turn * 2.0 + 1.0), 0.0, 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([top, mid, crown_r if swing >= 0.0 else crown_l]), Color(hot, 0.20 + 0.55 * pow(flare, 3.0)))
	var outline := PackedVector2Array([top, crown_r, belt_r, tip, belt_l, crown_l, top])
	canvas.draw_polyline(outline, Color(color.lightened(0.75), 0.95), 1.2, true)
	canvas.draw_line(crown_l, crown_r, Color(hot, 0.55), 1.0, true)
	canvas.draw_line(top, mid, Color(hot, 0.4), 1.0, true)
	canvas.draw_line(mid, tip, Color(hot, 0.3), 1.0, true)
	# A twinkling glint at the crown.
	var twinkle := pow(maxf(0.0, sin(time * 5.0 + phase * 3.0)), 6.0)
	if twinkle > 0.05:
		var glint := top + Vector2(size * 0.18, size * 0.55)
		var arm := size * (0.6 + 0.7 * twinkle)
		canvas.draw_line(glint - Vector2(arm, 0), glint + Vector2(arm, 0), Color(1, 1, 1, twinkle), 1.2, true)
		canvas.draw_line(glint - Vector2(0, arm), glint + Vector2(0, arm), Color(1, 1, 1, twinkle), 1.2, true)

## Buff pickup (user request 2026-10-15: not a potion but a clearly visible special effect): an
## energy orb in the buff's colour with a rising light column, two turning frames, orbiting sparks
## and a white symbol that says which effect it is. Meant to be seen from across the screen.
static func buff_orb(canvas: CanvasItem, at: Vector2, color: Color, kind: String, time: float) -> void:
	var center := at + Vector2(0, sin(time * 3.2 + at.x * 0.03) * 3.0)
	var pulse := 0.5 + 0.5 * sin(time * 5.0 + at.y * 0.02)
	var bright := color.lerp(Color.WHITE, 0.55)
	# Light column rising from the orb.
	canvas.draw_polygon(PackedVector2Array([center + Vector2(-9, 0), center + Vector2(9, 0), center + Vector2(3, -95), center + Vector2(-3, -95)]),
		PackedColorArray([Color(color, 0.50), Color(color, 0.50), Color(color, 0.0), Color(color, 0.0)]))
	canvas.draw_line(center, center + Vector2(0, -70), Color(bright, 0.55), 2.0, true)
	glow(canvas, center, 54.0 + 8.0 * pulse, Color(color, 0.60))
	# Dark disc with a coloured core so the symbol reads on any background.
	canvas.draw_circle(center, 17.0, Color(0.03, 0.04, 0.10, 0.88))
	canvas.draw_circle(center, 14.5, Color(color, 0.55 + 0.2 * pulse))
	canvas.draw_circle(center, 11.5, Color(0.04, 0.05, 0.12, 0.72))
	# Two square frames turning against each other make an eight-point star.
	for k in 2:
		var turn := time * (1.1 if k == 0 else -0.8) + float(k) * PI * 0.25
		var frame := PackedVector2Array()
		for corner in 5: frame.append(center + Vector2.from_angle(turn + float(corner) * PI * 0.5) * (22.0 + 2.0 * pulse))
		canvas.draw_polyline(frame, Color(bright, 0.95 - 0.25 * float(k)), 2.0 - 0.5 * float(k), true)
	canvas.draw_arc(center, 17.0, time * 2.0, time * 2.0 + PI * 1.3, 18, Color(Color.WHITE, 0.9), 2.0, true)
	for k in 3:
		var angle := time * 2.6 + float(k) * TAU / 3.0
		var spark := center + Vector2.from_angle(angle) * (28.0 + 3.0 * sin(time * 4.0 + float(k)))
		canvas.draw_circle(spark, 2.6, Color.WHITE)
		glow(canvas, spark, 9.0, Color(color, 0.7))
	_buff_glyph(canvas, center, kind, Color(1, 1, 1, 0.97))

## The white symbol inside a buff orb (about 8 px across).
static func _buff_glyph(canvas: CanvasItem, c: Vector2, kind: String, ink: Color) -> void:
	match kind:
		"luck":
			var star := PackedVector2Array()
			for i in 8: star.append(c + Vector2.from_angle(float(i) * PI * 0.25 - PI * 0.5) * (8.0 if i % 2 == 0 else 2.6))
			canvas.draw_colored_polygon(star, ink)
		"explosion":
			for i in 8:
				var d := Vector2.from_angle(float(i) * PI * 0.25)
				canvas.draw_line(c + d * 3.0, c + d * (8.5 if i % 2 == 0 else 6.0), ink, 2.2, true)
			canvas.draw_circle(c, 2.6, ink)
		"repair":
			canvas.draw_line(c + Vector2(-7, 0), c + Vector2(7, 0), ink, 3.6, true)
			canvas.draw_line(c + Vector2(0, -7), c + Vector2(0, 7), ink, 3.6, true)
		"phase":
			canvas.draw_arc(c, 6.5, 0.0, TAU, 20, ink, 2.2, true)
			canvas.draw_circle(c, 2.0, ink)
		"rapid":
			for k in 2:
				var x := -5.0 + 6.0 * float(k)
				canvas.draw_polyline(PackedVector2Array([c + Vector2(x - 2.5, -6), c + Vector2(x + 3.0, 0), c + Vector2(x - 2.5, 6)]), ink, 2.4, true)
		"triple":
			for p: Vector2 in [Vector2(0, -5), Vector2(-5, 4), Vector2(5, 4)]: canvas.draw_circle(c + p, 2.7, ink)
		"pierce":
			canvas.draw_line(c + Vector2(-8, 0), c + Vector2(8, 0), ink, 2.4, true)
			canvas.draw_polyline(PackedVector2Array([c + Vector2(3, -5), c + Vector2(8, 0), c + Vector2(3, 5)]), ink, 2.4, true)
			canvas.draw_line(c + Vector2(-2, -6), c + Vector2(-2, 6), ink, 1.8, true)
		"overcharge":
			canvas.draw_polyline(PackedVector2Array([c + Vector2(2, -8), c + Vector2(-4, 1), c + Vector2(1, 1), c + Vector2(-2, 8), c + Vector2(5, -2), c + Vector2(0, -2), c + Vector2(2, -8)]), ink, 2.2, true)
		"absorb":
			canvas.draw_circle(c, 2.2, ink)
			for i in 4:
				var d := Vector2.from_angle(float(i) * PI * 0.5 + PI * 0.25)
				canvas.draw_line(c + d * 8.0, c + d * 4.0, ink, 2.2, true)
		_:
			canvas.draw_circle(c, 4.0, ink)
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
