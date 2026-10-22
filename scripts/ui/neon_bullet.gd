extends RefCounted
## Looks for hostile bullets (user request 2026-10-15: the plain pink dot looked odd; five samples
## to choose from). Every bullet in the game uses ONE style, `world.gd` BULLET_STYLE. Each style
## has a dark underlay so it reads on the bright nebula, a hot colour and a white core, and is
## cheap to draw (there can be more than two hundred bullets at once).

const NeonCut = preload("res://scripts/ui/neon_cut.gd")

const NAMES := ["1. 크리스탈 파편", "2. 플라즈마 구", "3. 네온 링", "4. 별빛 스파이크", "5. 화살 볼트"]
const PINK := Color(1.0, 0.30, 0.65)
const UNDERLAY := Color(0.04, 0.0, 0.10, 0.62)

## `dir` is the flight direction (unit), `r` the bullet radius in pixels (hitbox), `t` the clock.
static func draw(canvas: CanvasItem, glow: Dictionary, style: int, at: Vector2, dir: Vector2, r: float, t: float, colour: Color = PINK) -> void:
	if dir.length_squared() < 0.0001: dir = Vector2.RIGHT
	dir = dir.normalized()
	match style:
		0: _shard(canvas, glow, at, dir, r, t, colour)
		1: _orb(canvas, glow, at, dir, r, t, colour)
		2: _ring(canvas, glow, at, dir, r, t, colour)
		3: _star(canvas, glow, at, dir, r, t, colour)
		_: _dart(canvas, glow, at, dir, r, t, colour)

static func _tone(colour: Color, facing: Vector2) -> Color:
	var lit := clampf(0.5 + 0.5 * facing.dot(NeonCut.LIGHT_2D), 0.0, 1.0)
	return colour.darkened(0.55).lerp(colour.lerp(Color.WHITE, 0.55), lit)

## 1. A long cut crystal shard: four lit facets around a bright spine, a streak behind it.
static func _shard(canvas: CanvasItem, glow: Dictionary, at: Vector2, dir: Vector2, r: float, t: float, colour: Color) -> void:
	var side := dir.orthogonal()
	var length := r * 3.6
	var tip := at + dir * length * 0.62
	var tail := at - dir * length * 0.38
	var up := at + side * r * 1.25 - dir * length * 0.04
	var down := at - side * r * 1.25 - dir * length * 0.04
	var heart := at + dir * length * 0.06
	canvas.draw_line(tail, tail - dir * length * 1.1, Color(colour, 0.40), r * 1.1, false)
	canvas.draw_colored_polygon(PackedVector2Array([tip + dir * 3.0, up + side * 3.0, tail - dir * 3.0, down - side * 3.0]), UNDERLAY)
	var points := PackedVector2Array([tip, up, heart, up, tail, heart, tail, down, heart, down, tip, heart])
	var colours := PackedColorArray()
	var facing := [(dir + side).normalized(), (-dir + side).normalized(), (-dir - side).normalized(), (dir - side).normalized()]
	for facet in 4:
		var tone := _tone(colour, facing[facet])
		for i in 3: colours.append(tone)
	NeonCut.triangles(canvas, points, colours)
	var outline := PackedVector2Array([tip, up, tail, down, tip])
	canvas.draw_polyline(outline, colour.lerp(Color.WHITE, 0.6), 1.4, false)
	canvas.draw_line(tail, tip, Color(1, 1, 1, 0.85), maxf(1.0, r * 0.28), false)
	canvas.draw_circle(heart, r * 0.38 * (0.9 + 0.1 * sin(t * 18.0)), Color.WHITE)
	(glow.spots as Array).append([at, r * 3.4, Color(colour, 0.30)])

## 2. A plasma ball: dark rim, hot body, a white arc spinning round it, a fading comet tail.
static func _orb(canvas: CanvasItem, glow: Dictionary, at: Vector2, dir: Vector2, r: float, t: float, colour: Color) -> void:
	for k in 3:
		canvas.draw_circle(at - dir * r * (1.2 + 1.3 * float(k)), r * (1.15 - 0.28 * float(k)), Color(colour, 0.34 - 0.09 * float(k)))
	canvas.draw_circle(at, r * 1.95, UNDERLAY)
	canvas.draw_circle(at, r * 1.55, colour.darkened(0.15))
	canvas.draw_circle(at, r * 1.2, colour.lerp(Color(1.0, 0.7, 0.4), 0.35))
	var spin := t * 9.0
	canvas.draw_arc(at, r * 1.38, spin, spin + PI * 1.1, 14, Color(1, 1, 1, 0.9), maxf(1.2, r * 0.32), false)
	canvas.draw_arc(at, r * 1.38, spin + PI, spin + PI * 1.4, 8, Color(1, 0.85, 0.9, 0.7), maxf(1.0, r * 0.22), false)
	canvas.draw_circle(at, r * 0.62 * (0.92 + 0.08 * sin(t * 14.0)), Color.WHITE)
	(glow.spots as Array).append([at, r * 3.6, Color(colour, 0.34)])

## 3. A neon ring with a bright dot in its hollow and a faint trail of rings (the one in use).
## Performance (2026-10-22): the ring is baked once per colour into a small texture (underlay, ring, white rim, centre dot and the
## three spinning dots) and drawn as one turned texture; the trail is a plain white ring texture tinted. Same-texture draws batch,
## so two hundred shots cost a handful of draw calls instead of nine commands each.
const RING_TEXTURE_SIZE := 48
const RING_REACH := 2.1 # the texture spans -2.1 r .. 2.1 r
static var _ring_textures := {}
static var _trail_texture: ImageTexture

static func _ring(canvas: CanvasItem, glow: Dictionary, at: Vector2, dir: Vector2, r: float, t: float, colour: Color) -> void:
	if _trail_texture == null: _trail_texture = _bake_trail()
	for k in 2:
		var reach := r * (1.25 - 0.3 * float(k)) * RING_REACH / 1.25
		canvas.draw_texture_rect(_trail_texture, Rect2(at - dir * r * (1.5 + 1.5 * float(k)) - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false, Color(colour, 0.32 - 0.12 * float(k)))
	var key := colour.to_rgba32()
	var texture: ImageTexture = _ring_textures.get(key)
	if texture == null:
		if _ring_textures.size() > 32: _ring_textures.clear() # colours are fixed per source; this only guards a drifting one
		texture = _bake_ring(colour)
		_ring_textures[key] = texture
	var half := r * RING_REACH
	canvas.draw_set_transform(at, t * 7.0)
	canvas.draw_texture_rect(texture, Rect2(-half, -half, half * 2.0, half * 2.0), false)
	canvas.draw_set_transform(Vector2.ZERO)
	(glow.spots as Array).append([at, r * 3.2, Color(colour, 0.28)])

## Distance-based coverage with a one-pixel soft edge.
static func _cover(distance: float, edge: float, pixel: float) -> float:
	return clampf((edge - distance) / pixel + 0.5, 0.0, 1.0)

static func _over(under: Color, top: Color, amount: float) -> Color:
	var a := top.a * amount
	var out_a := a + under.a * (1.0 - a)
	if out_a <= 0.0: return Color(0, 0, 0, 0)
	var rgb := (Color(top.r, top.g, top.b) * a + Color(under.r, under.g, under.b) * under.a * (1.0 - a)) / out_a
	return Color(rgb.r, rgb.g, rgb.b, out_a)

static func _bake_ring(colour: Color) -> ImageTexture:
	var size := RING_TEXTURE_SIZE
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var pixel := 2.0 * RING_REACH / float(size) # one pixel in units of r
	var dots: Array[Vector2] = []
	for k in 3: dots.append(Vector2.from_angle(float(k) * TAU / 3.0) * 1.45)
	for y in size:
		for x in size:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * pixel - Vector2(RING_REACH, RING_REACH)
			var d := p.length()
			var c := Color(0, 0, 0, 0)
			c = _over(c, UNDERLAY, _cover(d, 2.0, pixel))
			c = _over(c, colour, _cover(absf(d - 1.45), 0.375, pixel))
			c = _over(c, colour.lerp(Color.WHITE, 0.75), _cover(absf(d - 1.45), 0.14, pixel))
			for dot in dots: c = _over(c, Color.WHITE, _cover(p.distance_to(dot), 0.34, pixel))
			c = _over(c, colour.lerp(Color.WHITE, 0.5), _cover(d, 0.5, pixel))
			image.set_pixel(x, y, c)
	return ImageTexture.create_from_image(image)

## A white ring (radius 1.25 of 2.1, width 0.35) for the trail, tinted per draw.
static func _bake_trail() -> ImageTexture:
	var size := RING_TEXTURE_SIZE
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var pixel := 2.0 * RING_REACH / float(size)
	for y in size:
		for x in size:
			var d := ((Vector2(x, y) + Vector2(0.5, 0.5)) * pixel - Vector2(RING_REACH, RING_REACH)).length()
			image.set_pixel(x, y, Color(1, 1, 1, _cover(absf(d - 1.25), 0.175, pixel)))
	return ImageTexture.create_from_image(image)

## 4. A four-pointed star that spins, a smaller one turned half a step inside it.
static func _star(canvas: CanvasItem, glow: Dictionary, at: Vector2, dir: Vector2, r: float, t: float, colour: Color) -> void:
	canvas.draw_line(at - dir * r * 1.6, at - dir * r * 4.2, Color(colour, 0.35), r * 0.9, false)
	canvas.draw_circle(at, r * 2.1, UNDERLAY)
	for layer in 2:
		var scale := 1.0 if layer == 0 else 0.62
		var turn := t * 4.0 * (1.0 if layer == 0 else -1.0) + (0.0 if layer == 0 else PI * 0.25)
		var pts := PackedVector2Array()
		for corner in 8:
			var reach := (2.5 if corner % 2 == 0 else 0.72) * r * scale
			pts.append(at + Vector2.from_angle(turn + float(corner) * PI * 0.25) * reach)
		canvas.draw_colored_polygon(pts, colour.lerp(Color.WHITE, 0.0 if layer == 0 else 0.55))
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		canvas.draw_polyline(closed, colour.lerp(Color.WHITE, 0.7), 1.0, false)
	canvas.draw_circle(at, r * 0.5, Color.WHITE)
	(glow.spots as Array).append([at, r * 3.4, Color(colour, 0.32)])

## 5. An arrow bolt: a sharp head with swept fins and a flickering flame behind it.
static func _dart(canvas: CanvasItem, glow: Dictionary, at: Vector2, dir: Vector2, r: float, t: float, colour: Color) -> void:
	var side := dir.orthogonal()
	var flame := r * (3.0 + 0.8 * sin(t * 34.0))
	canvas.draw_colored_polygon(PackedVector2Array([at - dir * r * 0.8 + side * r * 0.9, at - dir * (r * 0.8 + flame), at - dir * r * 0.8 - side * r * 0.9]), Color(1.0, 0.55, 0.30, 0.75))
	canvas.draw_colored_polygon(PackedVector2Array([at - dir * r * 0.8 + side * r * 0.45, at - dir * (r * 0.8 + flame * 0.6), at - dir * r * 0.8 - side * r * 0.45]), Color(1.0, 0.92, 0.7, 0.95))
	var head := PackedVector2Array([at + dir * r * 2.6, at - dir * r * 1.2 + side * r * 1.5, at - dir * r * 0.5, at - dir * r * 1.2 - side * r * 1.5])
	var big := PackedVector2Array([at + dir * r * 3.2, at - dir * r * 1.8 + side * r * 2.1, at - dir * r * 0.5, at - dir * r * 1.8 - side * r * 2.1])
	canvas.draw_colored_polygon(big, UNDERLAY)
	canvas.draw_colored_polygon(head, colour)
	canvas.draw_colored_polygon(PackedVector2Array([head[0], head[1], head[2]]), _tone(colour, (dir + side).normalized()))
	canvas.draw_colored_polygon(PackedVector2Array([head[0], head[2], head[3]]), _tone(colour, (dir - side).normalized()))
	var closed := PackedVector2Array(head)
	closed.append(head[0])
	canvas.draw_polyline(closed, colour.lerp(Color.WHITE, 0.7), 1.3, false)
	canvas.draw_line(at - dir * r * 0.5, at + dir * r * 2.2, Color.WHITE, maxf(1.2, r * 0.3), false)
	(glow.spots as Array).append([at, r * 3.4, Color(colour, 0.30)])
