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
}
static var _textures := {}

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
	if picture != null and FLAMES.has(id):
		# The pictures already carry their flames; the engines only glow brighter when the ship moves.
		for entry: Array in FLAMES[id]: _glow(canvas, at + f * (float(entry[0]) - 6.0) + s * float(entry[1]), 9.0 * flare, Color(flame, 0.0))
		# The sprite is a square picture (any resolution: assets/ships/ship_*.png, see tools/ships_from_masters.py); `scale` in the
		# style resizes the ship on screen (App.ship_scale).
		var k: float = float(style.get("scale", 1.0))
		var corner_s := 32.0 * k
		var quad := PackedVector2Array([at + f * 37.5 * k - s * corner_s, at + f * 37.5 * k + s * corner_s, at - f * 26.5 * k + s * corner_s, at - f * 26.5 * k - s * corner_s])
		var tint := Color(2.6, 2.6, 2.6, 1.0) if white else Color.WHITE
		canvas.draw_polygon(quad, PackedColorArray([tint, tint, tint, tint]), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), picture)
		return
	match id:
		"flare": _flare(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"splitter": _splitter(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"titan": _titan(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"swift": _swift(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		"piercer": _piercer(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)
		_: _orion(canvas, at, f, s, time, flare, white, hull, mid, shade, deep, neon, flame)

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
