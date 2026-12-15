extends RefCounted
## The six ship hulls (user request 2026-10-16: every ship redesigned). Each has its own silhouette, drawn from faceted polygons in the
## neon-cut look of the meteors: lit and shaded panels, glowing edges, engines with flames. `draw` is used by the game and by the ship
## selection screen alike. Coordinates are in ship space: `f` forward, `s` to the side, about 44 px long and 40 px wide.

## A soft round light (three stacked discs); the shared helper in Visuals cannot be preloaded here without a cycle.
static func _glow(canvas: CanvasItem, at: Vector2, radius: float, colour: Color) -> void:
	for k in 3:
		var part := 1.0 - float(k) / 3.0
		canvas.draw_circle(at, radius * part, Color(colour, colour.a * 0.35 * (1.0 - part * 0.4)))

static func _fill(canvas: CanvasItem, points: PackedVector2Array, colour: Color) -> void:
	canvas.draw_colored_polygon(points, colour)

static func _edge(canvas: CanvasItem, points: PackedVector2Array, colour: Color, width: float = 1.2) -> void:
	canvas.draw_polyline(points + PackedVector2Array([points[0]]), colour, width, true)

## An engine flame at `root` pointing backwards.
static func _flame(canvas: CanvasItem, root: Vector2, f: Vector2, s: Vector2, size: float, time: float, flame: Color, seed_value: float) -> void:
	var length := (11.0 + 4.0 * sin(time * 34.0 + seed_value)) * size
	canvas.draw_colored_polygon(PackedVector2Array([root + s * 2.8 * size * 0.6, root - f * length, root - s * 2.8 * size * 0.6]), Color(flame, 0.9))
	canvas.draw_colored_polygon(PackedVector2Array([root + s * 1.3 * size * 0.6, root - f * length * 0.55, root - s * 1.3 * size * 0.6]), Color(0.97, 1.0, 1.0, 0.95))

static func _cockpit(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, length: float, width: float, white: bool, tint: Color) -> void:
	var gem := PackedVector2Array([at + f * length * 0.5, at + s * width * 0.5, at - f * length * 0.5, at - s * width * 0.5])
	_fill(canvas, gem, Color.WHITE if white else tint.darkened(0.3))
	_fill(canvas, PackedVector2Array([gem[0], gem[1], gem[2]]), Color.WHITE if white else tint)
	canvas.draw_circle(at + f * length * 0.12 + s * width * 0.1, 1.0, Color(1, 1, 1, 0.9))

## Engine flames per ship: [forward offset, side offset, size].
const FLAMES := {
	"orion": [[-12.0, -4.5, 1.0], [-12.0, 4.5, 1.0]], "flare": [[-12.0, 0.0, 1.5]], "splitter": [[-13.0, -9.0, 1.0], [-13.0, 9.0, 1.0]],
	"titan": [[-14.0, -8.0, 0.9], [-14.0, 0.0, 1.2], [-14.0, 8.0, 0.9]], "swift": [[-14.0, -3.0, 1.25], [-14.0, 3.0, 1.25]], "piercer": [[-14.0, 0.0, 1.2]],
	"swarm": [[-13.0, -6.0, 0.9], [-13.0, 6.0, 0.9]], "lumen": [[-13.0, 0.0, 1.1]], "mirror": [[-13.0, -5.0, 0.9], [-13.0, 5.0, 0.9]], "reaper": [[-13.0, 0.0, 1.0]], "oracle": [[-13.0, 0.0, 0.9]], "phantom": [[-14.0, 0.0, 1.0]], "graviton": [[-14.0, -6.0, 0.9], [-14.0, 6.0, 0.9]], "spectre": [[-13.0, 0.0, 0.95]], "nova_core": [[-14.0, -5.0, 1.1], [-14.0, 5.0, 1.1]], "valkyrie": [[-13.0, -7.0, 1.0], [-13.0, 7.0, 1.0]], "eclipse": [[-14.0, -4.0, 1.05], [-14.0, 4.0, 1.05]], "bastion": [[-14.0, -7.5, 0.95], [-14.0, 7.5, 0.95]], "virus": [[-13.0, 0.0, 1.0]], "chronos": [[-14.0, -4.5, 1.0], [-14.0, 4.5, 1.0]], "colossus": [[-15.0, -8.5, 1.1], [-15.0, 0.0, 1.3], [-15.0, 8.5, 1.1]], "seraphim": [[-14.0, -5.0, 0.95], [-14.0, 5.0, 0.95]], "venom": [[-14.0, 0.0, 1.05]], "flasker": [[-13.0, -6.0, 0.95], [-13.0, 6.0, 0.95]],
}
static var _textures := {}

## Where each painted ship's engines open, in picture pixels (1024 square, nose up) with a flame size: the live flames and
## the trail start there (user request 2026-10-21, measured from assets/ships/ship_*.png).
const NOZZLES := {
	"orion": [[510, 700, 1.0], [403, 700, 0.55], [618, 700, 0.55]], "flare": [[511, 700, 1.1], [353, 700, 0.6], [670, 700, 0.6]],
	"splitter": [[363, 720, 0.9], [660, 720, 0.9]], "titan": [[357, 690, 0.8], [510, 690, 1.15], [664, 690, 0.8]],
	"swift": [[510, 710, 1.0], [415, 700, 0.5], [608, 700, 0.5]], "piercer": [[510, 770, 1.0]],
}

## The engines of ship `id` in ship space at picture scale `k`: [forward, side, size] each.
static func nozzles(id: String, k: float = 1.0) -> Array:
	var out: Array = []
	for entry: Array in NOZZLES.get(id, NOZZLES.orion):
		out.append([(37.5 - float(entry[1]) / 1024.0 * 64.0) * k, (float(entry[0]) / 1024.0 - 0.5) * 64.0 * k, float(entry[2])])
	return out

## A live engine flame from `root` backwards (`f` forward, `s` sideways): a flickering teardrop in three layers, the outer
## in the ship's flame colour, a pale middle and a white-hot core, with a bright knot just behind the nozzle.
## Longer while the ship moves.
static func live_flame(canvas: CanvasItem, root: Vector2, f: Vector2, s: Vector2, size: float, time: float, flame: Color, seed_value: float, moving: bool) -> void:
	var flicker := 0.5 + 0.5 * sin(time * 31.0 + seed_value * 2.3) * sin(time * 17.0 + seed_value)
	var length := (15.0 + 6.0 * flicker + (9.0 if moving else 0.0)) * size
	var width := 3.4 * size
	var layers := [[1.0, 1.0, Color(flame, 0.55)], [0.72, 0.62, Color(flame.lerp(Color.WHITE, 0.45), 0.85)], [0.42, 0.30, Color(1.0, 1.0, 1.0, 0.95)]]
	for layer: Array in layers:
		var l: float = length * float(layer[0])
		var w: float = width * float(layer[1])
		var sway := s * sin(time * 23.0 + seed_value) * 0.6 * size
		var shape := PackedVector2Array([root + s * w * 0.8, root - f * l * 0.22 + s * w, root - f * l * 0.55 + s * w * 0.55 + sway * 0.5, root - f * l + sway, root - f * l * 0.55 - s * w * 0.55 + sway * 0.5, root - f * l * 0.22 - s * w, root - s * w * 0.8])
		canvas.draw_colored_polygon(shape, layer[2])
	canvas.draw_circle(root - f * length * 0.18, width * 0.38, Color(1.0, 1.0, 1.0, 0.75 + 0.25 * flicker))

static func _texture(id: String) -> Texture2D:
	if _textures.has(id): return _textures[id]
	var path := "res://assets/ships/ship_%s.png" % id
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_textures[id] = texture
	return texture

static func draw(canvas: CanvasItem, id: String, at: Vector2, angle: float, time: float, white: bool, moving: bool, style: Dictionary) -> void:
	var f := Vector2.from_angle(angle)
	var s := f.orthogonal()
	var flare := 1.0 + (0.6 if moving else 0.0)
	var hull: Color = Color.WHITE if white else style.get("hull", Color("f2f8ff"))
	var neon: Color = Color.WHITE if white else style.get("neon", Color("46e4ff"))
	var flame: Color = style.get("flame", Color(0.35, 0.85, 1.0))
	var mid := hull.darkened(0.22).lerp(neon, 0.12)
	var shade := hull.darkened(0.5).lerp(neon, 0.2)
	var deep := hull.darkened(0.72).lerp(neon, 0.15)
	if white: mid = Color.WHITE; shade = Color.WHITE; deep = Color.WHITE
	_glow(canvas, at - f * 14.0, 22.0, Color(flame, 0.14 if _texture(id) == null else 0.0))
	# The hull is a painted picture (assets/ships/, user request 2026-10-16); the code drawing below is only the fallback.
	var picture := _texture(id)
	if picture != null and style.has("ghost"):
		# A dash afterimage: the picture alone, tinted and faded (user request 2026-10-21).
		var gk: float = float(style.get("scale", 1.0))
		var ghost_quad := PackedVector2Array([at + f * 37.5 * gk - s * 32.0 * gk, at + f * 37.5 * gk + s * 32.0 * gk, at - f * 26.5 * gk + s * 32.0 * gk, at - f * 26.5 * gk - s * 32.0 * gk])
		var g: Color = style.ghost
		canvas.draw_polygon(ghost_quad, PackedColorArray([g, g, g, g]), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), picture)
		return
	if picture != null and FLAMES.has(id):
		# The pictures already carry their flames; the engines only glow brighter when the ship moves.
		for entry: Array in FLAMES[id]: _glow(canvas, at + f * (float(entry[0]) - 6.0) + s * float(entry[1]), 9.0 * flare, Color(flame, 0.0))
		# The sprite is a square picture (any resolution: assets/ships/ship_*.png, see tools/ships_from_masters.py); `scale` in the
		# style resizes the ship on screen (App.ship_scale).
		var k: float = float(style.get("scale", 1.0))
		var corner_s := 32.0 * k
		var quad := PackedVector2Array([at + f * 37.5 * k - s * corner_s, at + f * 37.5 * k + s * corner_s, at - f * 26.5 * k + s * corner_s, at - f * 26.5 * k - s * corner_s])
		var tint := Color(2.6, 2.6, 2.6, 1.0) if white else Color.WHITE
		# Live flames out of the engines, behind the hull (user request 2026-10-21): they start under the picture's own painted flames.
		for nozzle: Array in nozzles(id, k):
			live_flame(canvas, at + f * float(nozzle[0]) + s * float(nozzle[1]), f, s, float(nozzle[2]) * k, time, flame, float(nozzle[1]), moving)
		canvas.draw_polygon(quad, PackedColorArray([tint, tint, tint, tint]), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), picture)
		return
	match id:
		"flare": _flare(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"splitter": _splitter(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"titan": _titan(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"swift": _swift(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"piercer": _piercer(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"swarm": _swarm(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"lumen": _lumen(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"mirror": _mirror(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"reaper": _reaper(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"oracle": _oracle(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"phantom": _phantom(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"graviton": _graviton(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"spectre": _spectre(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"bastion": _bastion(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"virus": _virus(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"chronos": _chronos(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"colossus": _colossus(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"seraphim": _seraphim(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"venom": _venom(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"flasker": _flasker(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		_: _orion(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)

## 스웜 (2026-12-12): a hive carrier -- a hexagonal comb body, two short stub wings with docking cradles and a ring of small hatch
## lights that blink in turn (the drones launch from them).
static func _swarm(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 13.0 + s * 6.0 * k, f, s, flare * 0.9, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([at + f * 2.0 + s * 9.0 * k, at - f * 3.0 + s * 21.0 * k, at - f * 11.0 + s * 20.0 * k, at - f * 10.0 + s * 9.0 * k])
		_fill(canvas, wing, mid if k > 0 else shade)
		_edge(canvas, wing, Color(neon, 0.9))
		var cradle := at - f * 4.0 + s * 18.0 * k
		canvas.draw_arc(cradle, 4.2, 0.0, TAU, 12, Color(neon, 0.85), 1.4, true)
		canvas.draw_circle(cradle, 1.6, Color(1, 1, 1, 0.8))
	var comb := PackedVector2Array()
	for i in 6: comb.append(at + f * 2.0 + (f * cos(float(i) * TAU / 6.0) + s * sin(float(i) * TAU / 6.0)) * 13.0)
	_fill(canvas, comb, hull)
	_fill(canvas, PackedVector2Array([comb[0], comb[1], comb[2], comb[3]]), mid)
	_edge(canvas, comb, Color(neon, 0.95))
	# Inner cells of the comb.
	for i in 3:
		var a: Vector2 = comb[i * 2]
		canvas.draw_line(at + f * 2.0, at + f * 2.0 + (a - (at + f * 2.0)) * 0.62, Color(deep, 0.9), 1.4, true)
	var nose := PackedVector2Array([at + f * 22.0, at + f * 12.0 + s * 5.0, at + f * 12.0 - s * 5.0])
	_fill(canvas, nose, shade)
	_edge(canvas, nose, Color(neon, 0.9))
	for i in 6:
		var lamp: Vector2 = at + f * 2.0 + (f * cos(float(i) * TAU / 6.0 + 0.52) + s * sin(float(i) * TAU / 6.0 + 0.52)) * 9.0
		var on := 0.4 + 0.6 * maxf(0.0, sin(time * 5.0 - float(i)))
		canvas.draw_circle(lamp, 1.5, Color(neon, on) if not white else Color.WHITE)
	_cockpit(canvas, at + f * 4.0, f, s, 8.0, 5.0, white, Color("caff7a"))

## 루멘 (2026-12-12): a lens ship -- a slim body ending in a ring-shaped lens at the nose, two thin crescent fins and a glowing core
## that heats up through orange to white.
static func _lumen(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 13.0, f, s, flare * 1.1, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		var fin := PackedVector2Array([at - f * 2.0 + s * 5.0 * k, at - f * 12.0 + s * 19.0 * k, at - f * 16.0 + s * 17.0 * k, at - f * 10.0 + s * 6.0 * k])
		_fill(canvas, fin, mid if k > 0 else shade)
		_edge(canvas, fin, Color(neon, 0.9))
	var body := PackedVector2Array([at + f * 12.0 + s * 4.0, at - f * 12.0 + s * 5.0, at - f * 14.0, at - f * 12.0 - s * 5.0, at + f * 12.0 - s * 4.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2]]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	var lens := at + f * 17.0
	canvas.draw_arc(lens, 7.0, 0.0, TAU, 24, Color(neon, 0.95), 2.4, true)
	canvas.draw_arc(lens, 4.2, 0.0, TAU, 20, Color(1.0, 0.9, 0.7, 0.8), 1.2, true)
	var heat := 0.5 + 0.5 * sin(time * 4.0)
	canvas.draw_circle(lens, 3.0, Color(1.0, 0.6 + 0.35 * heat, 0.25 + 0.6 * heat, 0.95) if not white else Color.WHITE)
	canvas.draw_circle(at - f * 4.0, 3.0, Color(neon, 0.6 + 0.4 * heat))
	_cockpit(canvas, at + f * 3.0, f, s, 9.0, 5.0, white, Color("ffd27a"))

## 스펙터 (2026-12-12): a ghostly hacker -- a slim hull with two thin forward antennae and a pair of trailing data fins whose edges
## scroll with code lights.
static func _spectre(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 13.0, f, s, flare * 0.95, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		var fin := PackedVector2Array([at + f * 3.0 + s * 5.0 * k, at - f * 10.0 + s * 18.0 * k, at - f * 14.0 + s * 15.0 * k, at - f * 8.0 + s * 5.0 * k])
		_fill(canvas, fin, mid if k > 0 else shade)
		_edge(canvas, fin, Color(neon, 0.9))
		for i in 3:
			var u := fposmod(time * 1.5 + float(i) / 3.0, 1.0)
			canvas.draw_rect(Rect2(at + f * (3.0 - 13.0 * u) + s * (5.0 + 12.0 * u) * k - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color.WHITE if white else Color(neon.lightened(0.4), 0.9))
		canvas.draw_line(at + f * 10.0 + s * 3.0 * k, at + f * 19.0 + s * 6.0 * k, Color(neon, 0.85), 1.3, true)
	var body := PackedVector2Array([at + f * 15.0, at + f * 2.0 + s * 6.0, at - f * 12.0 + s * 4.0, at - f * 12.0 - s * 4.0, at + f * 2.0 - s * 6.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2]]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	_cockpit(canvas, at + f * 4.0, f, s, 8.0, 4.5, white, Color("b8ffd8"))

## 그래비톤 (2026-12-12): a heavy ring ship -- a broad rounded hull holding a dark core inside a turning ring, two short stubby wings.
static func _graviton(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 14.0 + s * 6.0 * k, f, s, flare * 0.9, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([at + f * 2.0 + s * 11.0 * k, at - f * 6.0 + s * 20.0 * k, at - f * 12.0 + s * 17.0 * k, at - f * 9.0 + s * 10.0 * k])
		_fill(canvas, wing, mid if k > 0 else shade)
		_edge(canvas, wing, Color(neon, 0.9))
	var body := PackedVector2Array()
	for i in 10: body.append(at + (f * cos(float(i) * TAU / 10.0) * 15.0 + s * sin(float(i) * TAU / 10.0) * 12.0))
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2], body[3]]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	var core := at + f * 1.0
	canvas.draw_circle(core, 6.5, Color.WHITE if white else Color(0.08, 0.02, 0.16))
	canvas.draw_arc(core, 8.5, time * 3.0, time * 3.0 + 4.2, 16, Color(neon, 0.95), 2.0, true)
	canvas.draw_arc(core, 8.5, time * 3.0 + PI, time * 3.0 + PI + 1.2, 8, Color(1, 1, 1, 0.7), 1.4, true)

## 팬텀 (2026-12-12): a dagger -- a long narrow hull with a sharp nose, two thin fins swept far back, and a flickering electric core.
static func _phantom(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 14.0, f, s, flare, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		var fin := PackedVector2Array([at + f * 2.0 + s * 4.0 * k, at - f * 15.0 + s * 16.0 * k, at - f * 12.0 + s * 8.0 * k, at - f * 6.0 + s * 4.0 * k])
		_fill(canvas, fin, mid if k > 0 else shade)
		_edge(canvas, fin, Color(neon, 0.9))
	var body := PackedVector2Array([at + f * 20.0, at + f * 2.0 + s * 5.0, at - f * 13.0 + s * 3.0, at - f * 13.0 - s * 3.0, at + f * 2.0 - s * 5.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2]]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	var spark := 0.6 + 0.4 * sin(time * 12.0)
	canvas.draw_circle(at - f * 3.0, 2.6, Color.WHITE if white else Color(0.75, 0.9, 1.0, spark))
	_cockpit(canvas, at + f * 7.0, f, s, 8.0, 4.0, white, Color("b4c8ff"))

## 오라클 (2026-12-12): a seer -- a slim diamond hull with a halo ring round its cockpit and two thin swept wings whose tips carry
## little twinkling stars.
static func _oracle(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 13.0, f, s, flare * 0.9, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([at + f * 4.0 + s * 4.0 * k, at - f * 8.0 + s * 20.0 * k, at - f * 11.0 + s * 18.0 * k, at - f * 6.0 + s * 5.0 * k])
		_fill(canvas, wing, mid if k > 0 else shade)
		_edge(canvas, wing, Color(neon, 0.9))
		var twinkle := 0.6 + 0.4 * sin(time * 5.0 + k)
		canvas.draw_circle(at - f * 9.5 + s * 19.0 * k, 2.2, Color.WHITE if white else Color(1.0, 0.95, 0.7, twinkle))
	var body := PackedVector2Array([at + f * 17.0, at + s * 6.0, at - f * 13.0, at - s * 6.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2]]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	canvas.draw_arc(at + f * 3.0, 9.0, 0.0, TAU, 28, Color(neon, 0.85), 1.6, true)
	_cockpit(canvas, at + f * 3.0, f, s, 8.0, 5.0, white, Color("b9d4ff"))

## 리퍼 (2026-12-12): a hooded reaper -- a narrow dark body under a hood with one violet eye, and two scythe blades for wings that
## sweep back from the shoulders and hook forward at the tips.
static func _reaper(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 13.0, f, s, flare, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		# A curved centre line from the shoulder to the tip, the blade around it tapering to a point (one shared tip vertex: a
		# simple polygon whatever the heading).
		var line: Array[Vector2] = []
		for i in 9:
			var t := float(i) / 8.0
			line.append(at + f * (6.0 - 22.0 * t + 8.0 * t * t * t) + s * k * (5.0 + 16.0 * sin(t * PI * 0.62)))
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 9:
			var across: Vector2 = (line[mini(8, i + 1)] - line[maxi(0, i - 1)]).normalized().orthogonal()
			var half := 3.6 * pow(1.0 - float(i) / 8.0, 0.7)
			outer.append(line[i] + across * half)
			inner.append(line[i] - across * half)
		inner.reverse()
		var blade := outer
		blade.append_array(inner.slice(1))
		_fill(canvas, blade, mid if k > 0 else shade)
		_edge(canvas, blade, Color(neon, 0.9))
	var body := PackedVector2Array([at + f * 15.0, at + f * 5.0 + s * 6.0, at - f * 12.0 + s * 4.0, at - f * 14.0, at - f * 12.0 - s * 4.0, at + f * 5.0 - s * 6.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2], body[3]]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	var hood := at + f * 5.0
	var hood_shape := PackedVector2Array()
	for i in 9: hood_shape.append(hood + (f * cos(PI * float(i) / 8.0 - PI * 0.5) * 7.5 + s * sin(PI * float(i) / 8.0 - PI * 0.5) * 6.0))
	_fill(canvas, hood_shape, deep)
	_edge(canvas, hood_shape, Color(neon, 0.8), 1.0)
	var glow := 0.65 + 0.35 * sin(time * 3.0)
	canvas.draw_circle(hood + f * 2.5, 2.2, Color.WHITE if white else Color(neon.lightened(0.3), glow))

## 미러 (2026-12-12): a mirror shield -- a round faceted body like a polished buckler with two curved plates on the sides and a
## spinning disc cradle at the nose.
static func _mirror(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 13.0 + s * 5.0 * k, f, s, flare * 0.9, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var plate := PackedVector2Array([at + f * 8.0 + s * 10.0 * k, at + f * 2.0 + s * 19.0 * k, at - f * 10.0 + s * 18.0 * k, at - f * 12.0 + s * 9.0 * k])
		_fill(canvas, plate, mid if k > 0 else shade)
		_edge(canvas, plate, Color(neon, 0.9))
		canvas.draw_line(at + f * 2.0 + s * 19.0 * k, at - f * 10.0 + s * 18.0 * k, Color(1, 1, 1, 0.7), 1.2, true)
	var body := PackedVector2Array()
	for i in 8: body.append(at + (f * cos(float(i) * TAU / 8.0 + 0.39) + s * sin(float(i) * TAU / 8.0 + 0.39)) * 12.0)
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2], body[3]]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	var cradle := at + f * 17.0
	canvas.draw_arc(cradle, 6.0, 0.0, TAU, 20, Color(neon, 0.95), 2.0, true)
	for k in 3:
		var arm := (f * cos(time * 8.0 + float(k) * TAU / 3.0) + s * sin(time * 8.0 + float(k) * TAU / 3.0)) * 5.0
		canvas.draw_line(cradle, cradle + arm, Color(1, 1, 1, 0.85), 1.4, true)
	_cockpit(canvas, at + f * 1.0, f, s, 9.0, 6.0, white, Color("aee8ff"))

## 오리온: the balanced delta: a slim body, two swept wings with a fold, a gem cockpit.
static func _orion(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 12.0 + s * 4.5 * k, f, s, flare, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var front := at + f * 3.0 + s * 4.0 * k
		var fold := at - f * 4.0 + s * 12.0 * k
		var tip := at - f * 15.0 + s * 19.0 * k
		var back := at - f * 12.0 + s * 6.0 * k
		_fill(canvas, PackedVector2Array([front, fold, back]), mid if k > 0 else shade)
		_fill(canvas, PackedVector2Array([fold, tip, back]), shade if k > 0 else deep)
		canvas.draw_polyline(PackedVector2Array([front, fold, tip, back]), Color(neon, 0.9), 1.3, true)
		canvas.draw_circle(tip, 1.7, Color(1.0, 0.45, 0.55) if k < 0 else Color(0.5, 1.0, 0.7))
	var nose := at + f * 22.0
	var body_l := PackedVector2Array([nose, at + f + s * 6.5, at - f * 13.0 + s * 4.0, at - f * 11.0])
	var body_r := PackedVector2Array([nose, at + f - s * 6.5, at - f * 13.0 - s * 4.0, at - f * 11.0])
	_fill(canvas, body_l, hull)
	_fill(canvas, body_r, shade)
	_edge(canvas, PackedVector2Array([nose, at + f + s * 6.5, at - f * 13.0 + s * 4.0, at - f * 11.0, at - f * 13.0 - s * 4.0, at + f - s * 6.5]), Color(neon, 0.95))
	canvas.draw_line(nose, at - f * 11.0, Color(1, 1, 1, 0.8), 1.0, true)
	_cockpit(canvas, at + f * 7.0, f, s, 12.0, 6.0, white, Color("62d8ff"))

## 플레어: forward-swept blade wings like tongues of flame, a round body and one big burning engine.
static func _flare(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 12.0, f, s, flare * 1.5, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		var root := at - f * 8.0 + s * 4.0 * k
		var blade := PackedVector2Array([root, at - f * 14.0 + s * 12.0 * k, at - f * 4.0 + s * 21.0 * k, at + f * 10.0 + s * 19.0 * k, at + f * 2.0 + s * 9.0 * k])
		_fill(canvas, blade, mid if k > 0 else shade)
		_fill(canvas, PackedVector2Array([root, at + f * 2.0 + s * 9.0 * k, at + f * 10.0 + s * 19.0 * k]), hull if k > 0 else mid)
		_edge(canvas, blade, Color(neon, 0.95))
		canvas.draw_line(at - f * 4.0 + s * 21.0 * k, at + f * 10.0 + s * 19.0 * k, Color(1.0, 0.85, 0.5, 0.9), 2.0, true)
	var body := PackedVector2Array([at + f * 21.0, at + f * 6.0 + s * 7.0, at - f * 8.0 + s * 6.0, at - f * 13.0, at - f * 8.0 - s * 6.0, at + f * 6.0 - s * 7.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2], body[3]]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	canvas.draw_line(at + f * 21.0, at - f * 13.0, Color(1.0, 0.9, 0.6, 0.8), 1.0, true)
	canvas.draw_circle(at - f * 9.0, 3.2 + 0.6 * sin(time * 9.0), Color(neon, 0.95))
	_cockpit(canvas, at + f * 8.0, f, s, 11.0, 5.0, white, Color("ffb76a"))

## 스플리터: two slim hulls side by side joined by a bridge, a cannon on each nose and the cockpit between them.
static func _splitter(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 13.0 + s * 9.0 * k, f, s, flare, time, flame, k)
	var bridge := PackedVector2Array([at + f * 4.0 + s * 10.0, at + f * 4.0 - s * 10.0, at - f * 8.0 - s * 9.0, at - f * 8.0 + s * 9.0])
	_fill(canvas, bridge, deep)
	_edge(canvas, bridge, Color(neon, 0.7))
	for k: float in [-1.0, 1.0]:
		var pod := PackedVector2Array([at + f * 22.0 + s * 9.0 * k, at + f * 6.0 + s * 14.0 * k, at - f * 12.0 + s * 12.0 * k, at - f * 14.0 + s * 6.0 * k, at + f * 6.0 + s * 4.5 * k])
		_fill(canvas, pod, hull if k > 0 else mid)
		_fill(canvas, PackedVector2Array([pod[0], pod[4], pod[3], pod[2]]), shade)
		_edge(canvas, pod, Color(neon, 0.95))
		canvas.draw_line(at + f * 22.0 + s * 9.0 * k, at + f * 28.0 + s * 9.0 * k, Color(1, 1, 1, 0.9), 2.0, true)
		canvas.draw_circle(at + f * 28.0 + s * 9.0 * k, 1.6, Color(neon, 0.95))
	_cockpit(canvas, at + f * 3.0, f, s, 11.0, 6.0, white, Color("7dffb0"))

## 타이탄: a broad armoured hull of hexagonal plates, shoulder pods, three engines and a shield emblem.
static func _titan(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 0.0, 1.0]: _flame(canvas, at - f * 14.0 + s * 8.0 * k, f, s, flare * (1.2 if k == 0.0 else 0.9), time, flame, k)
	for k: float in [-1.0, 1.0]:
		var pod := PackedVector2Array([at + f * 6.0 + s * 12.0 * k, at + f * 3.0 + s * 21.0 * k, at - f * 10.0 + s * 21.0 * k, at - f * 13.0 + s * 12.0 * k])
		_fill(canvas, pod, mid if k > 0 else shade)
		_edge(canvas, pod, Color(neon, 0.9))
		canvas.draw_line(at + f * 2.0 + s * 21.0 * k, at - f * 8.0 + s * 21.0 * k, Color(1, 1, 1, 0.5), 1.5, true)
	var hull_poly := PackedVector2Array([at + f * 18.0 + s * 5.0, at + f * 9.0 + s * 13.0, at - f * 7.0 + s * 14.0, at - f * 14.0 + s * 9.0, at - f * 14.0 - s * 9.0, at - f * 7.0 - s * 14.0, at + f * 9.0 - s * 13.0, at + f * 18.0 - s * 5.0])
	_fill(canvas, hull_poly, hull)
	_fill(canvas, PackedVector2Array([hull_poly[0], hull_poly[1], hull_poly[2], hull_poly[3], at - f * 14.0, at + f * 18.0]), mid)
	_edge(canvas, hull_poly, Color(neon, 0.95), 1.6)
	canvas.draw_line(at + f * 9.0 + s * 13.0, at + f * 9.0 - s * 13.0, Color(neon, 0.5), 1.2, true)
	canvas.draw_line(at - f * 7.0 + s * 14.0, at - f * 7.0 - s * 14.0, Color(neon, 0.5), 1.2, true)
	var emblem := PackedVector2Array([at + f * 3.0 + s * 4.5, at - f * 2.0 + s * 3.5, at - f * 6.0, at - f * 2.0 - s * 3.5, at + f * 3.0 - s * 4.5, at + f * 6.0])
	_fill(canvas, emblem, Color(neon, 0.85))
	_cockpit(canvas, at + f * 11.0, f, s, 8.0, 5.0, white, Color("9ad0ff"))

## 스위프트: a needle body with big swept-back wings, little canards in front and long thin engine tails.
static func _swift(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 14.0 + s * 3.0 * k, f, s, flare * 1.25, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([at + f * 2.0 + s * 3.0 * k, at - f * 20.0 + s * 24.0 * k, at - f * 17.0 + s * 8.0 * k, at - f * 8.0 + s * 3.0 * k])
		_fill(canvas, wing, mid if k > 0 else shade)
		_fill(canvas, PackedVector2Array([wing[0], wing[1], wing[2]]), hull if k > 0 else mid)
		_edge(canvas, wing, Color(neon, 0.95))
		canvas.draw_circle(at - f * 20.0 + s * 24.0 * k, 1.8, Color(neon, 1.0))
		var canard := PackedVector2Array([at + f * 13.0 + s * 2.0 * k, at + f * 9.0 + s * 9.0 * k, at + f * 7.0 + s * 2.0 * k])
		_fill(canvas, canard, mid)
		_edge(canvas, canard, Color(neon, 0.8), 1.0)
	var body := PackedVector2Array([at + f * 26.0, at + f * 6.0 + s * 4.0, at - f * 13.0 + s * 3.0, at - f * 13.0 - s * 3.0, at + f * 6.0 - s * 4.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2], at - f * 11.0]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	_cockpit(canvas, at + f * 9.0, f, s, 10.0, 4.5, white, Color("fff1a0"))

## 피어서: a long lance with a glowing needle tip, rail fins and small back wings.
static func _piercer(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 14.0, f, s, flare * 1.2, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([at - f * 4.0 + s * 3.0 * k, at - f * 14.0 + s * 14.0 * k, at - f * 15.0 + s * 4.0 * k])
		_fill(canvas, wing, mid if k > 0 else shade)
		_edge(canvas, wing, Color(neon, 0.9))
		var rail := PackedVector2Array([at + f * 8.0 + s * 2.5 * k, at + f * 15.0 + s * 8.0 * k, at - f * 2.0 + s * 8.5 * k, at - f * 4.0 + s * 3.0 * k])
		_fill(canvas, rail, deep)
		_edge(canvas, rail, Color(neon, 0.8), 1.0)
	var lance := PackedVector2Array([at + f * 31.0, at + f * 10.0 + s * 4.5, at - f * 13.0 + s * 3.5, at - f * 13.0 - s * 3.5, at + f * 10.0 - s * 4.5])
	_fill(canvas, lance, hull)
	_fill(canvas, PackedVector2Array([lance[0], lance[1], lance[2], at - f * 11.0]), mid)
	_edge(canvas, lance, Color(neon, 0.95))
	canvas.draw_line(at + f * 31.0, at - f * 11.0, Color(1, 1, 1, 0.8), 1.0, true)
	canvas.draw_line(at + f * 22.0, at + f * 33.0, Color(neon, 1.0), 2.4, true)
	_glow(canvas, at + f * 31.0, 10.0, Color(neon, 0.55))
	_cockpit(canvas, at + f * 4.0, f, s, 10.0, 4.5, white, Color("c9a8ff"))

## 캐슬러 (bastion): heavy fortress carrier with twin turret pylons and a broad hexagonal armoured prow.
static func _bastion(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 14.0 + s * 7.5 * k, f, s, flare * 0.95, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var pylon := PackedVector2Array([at + f * 12.0 + s * 10.0 * k, at + f * 7.0 + s * 20.0 * k, at - f * 11.0 + s * 19.0 * k, at - f * 13.0 + s * 10.0 * k])
		_fill(canvas, pylon, mid if k > 0 else shade)
		_edge(canvas, pylon, Color(neon, 0.95))
		canvas.draw_circle(at + f * 2.0 + s * 15.0 * k, 3.0, Color.WHITE if white else Color(flame, 0.95))
	var core := PackedVector2Array([at + f * 20.0 + s * 6.0, at + f * 10.0 + s * 12.0, at - f * 12.0 + s * 11.0, at - f * 15.0, at - f * 12.0 - s * 11.0, at + f * 10.0 - s * 12.0, at + f * 20.0 - s * 6.0])
	_fill(canvas, core, hull)
	_fill(canvas, PackedVector2Array([core[0], core[1], core[2], core[3]]), mid)
	_edge(canvas, core, Color(neon, 0.98), 1.5)
	canvas.draw_arc(at + f * 1.0, 6.0, 0.0, TAU, 18, Color(neon, 0.9), 1.5, true)
	_cockpit(canvas, at + f * 10.0, f, s, 9.0, 5.5, white, Color("7ef2ff"))

## 바이러스: sharp bio-hacker needle with serrated data wings and pulsing emerald malware nodes.
static func _virus(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 13.0, f, s, flare * 1.0, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([at + f * 6.0 + s * 4.0 * k, at + f * 14.0 + s * 14.0 * k, at - f * 6.0 + s * 19.0 * k, at - f * 14.0 + s * 11.0 * k, at - f * 9.0 + s * 4.0 * k])
		_fill(canvas, wing, mid if k > 0 else shade)
		_edge(canvas, wing, Color(neon, 0.95))
		var pulse := 0.55 + 0.45 * sin(time * 7.0 + k)
		canvas.draw_circle(at + f * 2.0 + s * 12.5 * k, 2.2, Color(neon, pulse) if not white else Color.WHITE)
	var body := PackedVector2Array([at + f * 25.0, at + f * 7.0 + s * 6.0, at - f * 12.0 + s * 4.5, at - f * 14.0, at - f * 12.0 - s * 4.5, at + f * 7.0 - s * 6.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2], body[3]]), mid)
	_edge(canvas, body, Color(neon, 0.98))
	_cockpit(canvas, at + f * 6.0, f, s, 10.0, 4.5, white, Color("7dffb0"))

## 크로노스: sleek hourglass wing frame with a rotating chrono-dial ring at its heart.
static func _chronos(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 14.0 + s * 4.5 * k, f, s, flare * 1.0, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var crescent := PackedVector2Array([at + f * 16.0 + s * 9.0 * k, at + f * 4.0 + s * 19.0 * k, at - f * 13.0 + s * 16.0 * k, at - f * 6.0 + s * 8.0 * k])
		_fill(canvas, crescent, mid if k > 0 else shade)
		_edge(canvas, crescent, Color(neon, 0.95))
	var body := PackedVector2Array([at + f * 24.0, at + f * 8.0 + s * 5.5, at - f * 13.0 + s * 5.0, at - f * 13.0 - s * 5.0, at + f * 8.0 - s * 5.5])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2], at - f * 12.0]), mid)
	_edge(canvas, body, Color(neon, 0.95))
	var dial := at + f * 1.0
	canvas.draw_arc(dial, 7.5, time * 2.0, time * 2.0 + PI * 1.4, 20, Color(neon, 0.95), 1.8, true)
	canvas.draw_line(dial, dial + (f * cos(time * 3.0) + s * sin(time * 3.0)) * 5.5, Color.WHITE, 1.4, true)
	_cockpit(canvas, at + f * 10.0, f, s, 9.0, 4.5, white, Color("b8f0ff"))

## 콜로서스: massive crimson juggernaut hull with heavy shoulder bulwarks and a beating crimson core.
static func _colossus(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 0.0, 1.0]: _flame(canvas, at - f * 15.0 + s * 8.5 * k, f, s, flare * (1.2 if k == 0.0 else 0.95), time, flame, k)
	for k: float in [-1.0, 1.0]:
		var pauldron := PackedVector2Array([at + f * 14.0 + s * 10.0 * k, at + f * 8.0 + s * 22.0 * k, at - f * 10.0 + s * 21.0 * k, at - f * 14.0 + s * 11.0 * k])
		_fill(canvas, pauldron, mid if k > 0 else shade)
		_edge(canvas, pauldron, Color(neon, 0.95), 1.6)
	var body := PackedVector2Array([at + f * 20.0 + s * 7.0, at + f * 12.0 + s * 13.0, at - f * 13.0 + s * 12.0, at - f * 16.0, at - f * 13.0 - s * 12.0, at + f * 12.0 - s * 13.0, at + f * 20.0 - s * 7.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2], body[3]]), mid)
	_edge(canvas, body, Color(neon, 0.98), 1.8)
	var beat := 5.0 + 1.4 * sin(time * 6.0)
	canvas.draw_circle(at + f * 2.0, beat, Color.WHITE if white else Color(neon, 0.92))
	_cockpit(canvas, at + f * 11.0, f, s, 8.0, 6.0, white, Color("ff8088"))

## 세라핌: angelic golden-white winged craft with dual feathered wings and a glowing halo ring.
static func _seraphim(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 14.0 + s * 5.0 * k, f, s, flare * 0.95, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var wing_top := PackedVector2Array([at + f * 8.0 + s * 5.0 * k, at + f * 10.0 + s * 22.0 * k, at - f * 3.0 + s * 19.0 * k, at - f * 2.0 + s * 6.0 * k])
		var wing_low := PackedVector2Array([at - f * 2.0 + s * 5.0 * k, at - f * 6.0 + s * 18.0 * k, at - f * 15.0 + s * 13.0 * k, at - f * 10.0 + s * 5.0 * k])
		_fill(canvas, wing_top, mid if k > 0 else shade)
		_edge(canvas, wing_top, Color(neon, 0.95))
		_fill(canvas, wing_low, shade)
		_edge(canvas, wing_low, Color(neon, 0.85))
	var body := PackedVector2Array([at + f * 22.0, at + f * 6.0 + s * 6.0, at - f * 14.0 + s * 4.5, at - f * 16.0, at - f * 14.0 - s * 4.5, at + f * 6.0 - s * 6.0])
	_fill(canvas, body, hull)
	_edge(canvas, body, Color(neon, 0.98), 1.5)
	canvas.draw_arc(at + f * 12.0, 8.5, 0.0, TAU, 28, Color(neon, 0.92), 1.8, true)
	_cockpit(canvas, at + f * 5.0, f, s, 9.0, 5.0, white, Color("fff0a8"))

## 베놈: sleek venomous scorpion-stinger craft with curved pincer fangs and an emerald poison tail.
static func _venom(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	_flame(canvas, at - f * 14.0, f, s, flare * 1.05, time, flame, 0.0)
	for k: float in [-1.0, 1.0]:
		var fang := PackedVector2Array([at + f * 10.0 + s * 5.0 * k, at + f * 22.0 + s * 11.0 * k, at + f * 8.0 + s * 16.0 * k, at - f * 10.0 + s * 13.0 * k, at - f * 8.0 + s * 5.0 * k])
		_fill(canvas, fang, mid if k > 0 else shade)
		_edge(canvas, fang, Color(neon, 0.95))
	var body := PackedVector2Array([at + f * 24.0, at + f * 4.0 + s * 6.0, at - f * 14.0 + s * 4.0, at - f * 14.0 - s * 4.0, at + f * 4.0 - s * 6.0])
	_fill(canvas, body, hull)
	_fill(canvas, PackedVector2Array([body[0], body[1], body[2]]), mid)
	_edge(canvas, body, Color(neon, 0.98))
	var drip := 0.55 + 0.45 * sin(time * 8.0)
	canvas.draw_circle(at + f * 22.0, 2.8, Color.WHITE if white else Color(neon, drip))
	_cockpit(canvas, at + f * 5.0, f, s, 9.0, 4.5, white, Color("8cff70"))

## 플라시커: alchemical round-flask bomber with glowing twin toxic vials on its wings.
static func _flasker(canvas: CanvasItem, at: Vector2, f: Vector2, s: Vector2, time: float, flare: float, white: bool, hull: Color, mid: Color, shade: Color, deep: Color, neon: Color, flame: Color) -> void:
	for k: float in [-1.0, 1.0]: _flame(canvas, at - f * 13.0 + s * 6.0 * k, f, s, flare * 0.95, time, flame, k)
	for k: float in [-1.0, 1.0]:
		var arm := PackedVector2Array([at + f * 6.0 + s * 7.0 * k, at + f * 2.0 + s * 19.0 * k, at - f * 10.0 + s * 18.0 * k, at - f * 10.0 + s * 7.0 * k])
		_fill(canvas, arm, mid if k > 0 else shade)
		_edge(canvas, arm, Color(neon, 0.9))
		var vial := at - f * 3.0 + s * 14.5 * k
		canvas.draw_circle(vial, 4.5, Color.WHITE if white else Color(neon, 0.85))
		canvas.draw_arc(vial, 5.2, 0.0, TAU, 16, Color(1, 1, 1, 0.75), 1.3, true)
	var flask := PackedVector2Array()
	for i in 8: flask.append(at + (f * cos(float(i) * TAU / 8.0) * 14.0 + s * sin(float(i) * TAU / 8.0) * 10.5))
	_fill(canvas, flask, hull)
	_fill(canvas, PackedVector2Array([flask[0], flask[1], flask[2], flask[3]]), mid)
	_edge(canvas, flask, Color(neon, 0.98), 1.5)
	_cockpit(canvas, at + f * 4.0, f, s, 8.5, 5.5, white, Color("baff5c"))
