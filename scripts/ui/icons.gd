extends RefCounted
## One icon set for the HUD and the field (user request 2026-10-16): the nine buffs, the status effects shown over enemies, and the six
## ultimates in the manner of Overwatch (a round badge with an emblem). Every icon is a small vector drawing in a dark disc with a ring in
## its colour so it reads on any background.

const BUFF_NAMES := {"explosion": "폭발", "repair": "수리", "phase": "무적", "rapid": "가속", "triple": "다중 사격", "pierce": "관통", "overcharge": "강화 사격", "absorb": "흡수"}
const BUFF_COLORS := {
	"explosion": Color("ff7048"), "repair": Color("52f497"), "phase": Color("b385ff"), "rapid": Color("48e6e7"),
	"triple": Color("ffbd47"), "pierce": Color("68b5ff"), "overcharge": Color("ff5ca5"), "absorb": Color("be82ff"),
}
const STATUS_COLORS := {"burn": Color("ff8a3c"), "slow": Color("8fe3ff"), "stun": Color("ffe45c"), "exposed": Color("ff6b6b"),
	"frozen_0": Color("d8f6ff"), "frozen_1": Color("d8f6ff"), "frozen_2": Color("ffffff"), "thaw": Color("7fc8ff")}
const ULT_COLORS := {
	"orion": Color("5cf0ff"), "flare": Color("ff8a3c"), "splitter": Color("ffe45c"), "titan": Color("6fb4ff"), "swift": Color("b6f0ff"), "piercer": Color("c58cff"),
	"swarm": Color("9dff3d"), "lumen": Color("ffb13d"), "mirror": Color("9de8ff"), "reaper": Color("ff4d6d"), "oracle": Color("ffd76a"), "phantom": Color("8fb0ff"), "graviton": Color("b48cff"), "spectre": Color("4dffa8"), "nova_core": Color("ffe46b"), "valkyrie": Color("ff6b98"), "eclipse": Color("9b75ff"), "bastion": Color("40dfe8"), "virus": Color("4dff88"), "chronos": Color("7fe0ff"), "colossus": Color("ff4b5c"), "seraphim": Color("ffe680"), "venom": Color("6bff4d"), "flasker": Color("a4ff3d"),
}

static func is_buff(kind: String) -> bool:
	return BUFF_COLORS.has(kind)

## A filled shape with an antialiased edge (filled polygons are not antialiased, so icons drawn at
## different sizes looked unevenly crisp, user report 2026-10-20).
static func _fill(canvas: CanvasItem, points: PackedVector2Array, col: Color) -> void:
	if Geometry2D.triangulate_polygon(points).is_empty(): return
	canvas.draw_colored_polygon(points, col)
	canvas.draw_polyline(points + PackedVector2Array([points[0]]), col, 1.0, false)

static func _box(canvas: CanvasItem, rect: Rect2, col: Color) -> void:
	_fill(canvas, PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), col)

static func _badge(canvas: CanvasItem, c: Vector2, r: float, col: Color, back_alpha: float = 0.92) -> void:
	canvas.draw_circle(c, r + 2.0, Color(col, 0.28), true, -1.0, false)
	canvas.draw_circle(c, r, Color(0.03, 0.05, 0.10, back_alpha), true, -1.0, false)
	canvas.draw_arc(c, r, 0.0, TAU, 32, col, maxf(1.6, r * 0.12), false)

## The bare pictogram (no badge), `u` is the unit size (about the radius of the picture).
static func buff_glyph(canvas: CanvasItem, kind: String, c: Vector2, u: float, col: Color) -> void:
	var bright := col.lightened(0.35)
	match kind:
		"explosion":
			var star := PackedVector2Array()
			for i in 16: star.append(c + Vector2.from_angle(float(i) * TAU / 16.0) * u * (1.15 if i % 2 == 0 else 0.55))
			_fill(canvas, star, col)
			canvas.draw_circle(c, u * 0.3, Color(1.0, 0.95, 0.7), true, -1.0, false)
		"repair":
			_box(canvas, Rect2(c + Vector2(-u * 0.25, -u * 0.95), Vector2(u * 0.5, u * 1.9)), col)
			_box(canvas, Rect2(c + Vector2(-u * 0.95, -u * 0.25), Vector2(u * 1.9, u * 0.5)), col)
			_box(canvas, Rect2(c + Vector2(-u * 0.12, -u * 0.6), Vector2(u * 0.24, u * 1.2)), Color.WHITE)
		"phase":
			canvas.draw_arc(c, u * 0.95, 0.0, TAU, 40, bright, maxf(2.0, u * 0.2), false)
			for k in 6:
				var a := float(k) * TAU / 6.0
				canvas.draw_arc(c, u * 0.55, a, a + 0.55, 10, col, maxf(2.0, u * 0.2), false)
			canvas.draw_circle(c, u * 0.18, Color.WHITE, true, -1.0, false)
		"rapid":
			for offset: float in [-0.55, 0.45]:
				canvas.draw_polyline(PackedVector2Array([c + Vector2(offset - 0.45, -0.9) * u, c + Vector2(offset + 0.45, 0) * u, c + Vector2(offset - 0.45, 0.9) * u]), bright, maxf(2.2, u * 0.28), false)
		"triple":
			# Three identical arrows; each head is sized from its own shaft (at least half again as wide),
			# so small icons no longer get heads thinner than their shafts (user report 2026-10-20).
			var shaft := maxf(2.0, u * 0.26)
			var head := maxf(shaft * 1.6, u * 0.42) * 0.5
			for offset: float in [-0.68, 0.0, 0.68]:
				var x := c.x + offset * u
				canvas.draw_line(Vector2(x, c.y + u * 0.95), Vector2(x, c.y - u * 0.52), bright, shaft, false)
				_fill(canvas, PackedVector2Array([Vector2(x, c.y - u * 1.12), Vector2(x - head, c.y - u * 0.5), Vector2(x + head, c.y - u * 0.5)]), bright)
		"pierce":
			canvas.draw_line(c + Vector2(-u * 0.9, 0), c + Vector2(u * 0.7, 0), bright, maxf(2.4, u * 0.26), false)
			_fill(canvas, PackedVector2Array([c + Vector2(u * 1.15, 0), c + Vector2(u * 0.55, -u * 0.45), c + Vector2(u * 0.55, u * 0.45)]), bright)
			for x: float in [-0.25, 0.25]:
				canvas.draw_line(c + Vector2(x * u, -u * 0.8), c + Vector2(x * u, u * 0.8), col, maxf(1.8, u * 0.18), false)
		"overcharge":
			var bolt := PackedVector2Array([c + Vector2(u * 0.25, -u * 1.15), c + Vector2(-u * 0.6, u * 0.1), c + Vector2(-u * 0.05, u * 0.1), c + Vector2(-u * 0.25, u * 1.15), c + Vector2(u * 0.6, -u * 0.2), c + Vector2(u * 0.05, -u * 0.2)])
			_fill(canvas, bolt, bright)
		"absorb":
			canvas.draw_arc(c + Vector2(0, -u * 0.1), u * 0.7, 0.0, PI, 24, col, maxf(3.0, u * 0.42), false)
			canvas.draw_line(c + Vector2(-u * 0.7, -u * 0.1), c + Vector2(-u * 0.7, u * 0.85), col, maxf(3.0, u * 0.42), false)
			canvas.draw_line(c + Vector2(u * 0.7, -u * 0.1), c + Vector2(u * 0.7, u * 0.85), col, maxf(3.0, u * 0.42), false)
			_box(canvas, Rect2(c + Vector2(-u * 0.95, u * 0.5), Vector2(u * 0.5, u * 0.35)), Color.WHITE)
			_box(canvas, Rect2(c + Vector2(u * 0.45, u * 0.5), Vector2(u * 0.5, u * 0.35)), Color.WHITE)
		_:
			canvas.draw_circle(c, u * 0.6, col, true, -1.0, false)

static func draw_buff(canvas: CanvasItem, kind: String, c: Vector2, r: float) -> void:
	var col: Color = BUFF_COLORS.get(kind, Color.WHITE)
	_badge(canvas, c, r, col)
	buff_glyph(canvas, kind, c, r * 0.58, col)

## A buff lying on the field: the badge, a ring turning round it, a light column and its name underneath.
## `scale` draws it bigger at full resolution (the codex picture) instead of magnifying a small drawing.
static func draw_pickup(canvas: CanvasItem, font: Font, kind: String, at: Vector2, time: float, with_label: bool = true, scale: float = 1.0) -> void:
	var col: Color = BUFF_COLORS.get(kind, Color.WHITE)
	var s := scale
	var c := at + Vector2(0, sin(time * 3.2 + at.x * 0.03) * 2.5 * s)
	var pulse := 0.5 + 0.5 * sin(time * 4.0 + at.y * 0.02)
	# Soft light behind it: wide faint layers, then a short column.
	for k in 7: canvas.draw_circle(c, (46.0 + 4.0 * pulse - float(k) * 6.0) * s, Color(col, 0.028), true, -1.0, false)
	canvas.draw_polygon(PackedVector2Array([c + Vector2(-9, 0) * s, c + Vector2(9, 0) * s, c + Vector2(3, -52) * s, c + Vector2(-3, -52) * s]), PackedColorArray([Color(col, 0.22), Color(col, 0.22), Color(col, 0.0), Color(col, 0.0)]))
	draw_buff(canvas, kind, c, 14.0 * s)
	canvas.draw_arc(c, (19.0 + 1.5 * pulse) * s, time * 2.0, time * 2.0 + PI * 0.8, 24, Color(1, 1, 1, 0.6), 1.5 * s, false)
	canvas.draw_arc(c, (19.0 + 1.5 * pulse) * s, time * 2.0 + PI, time * 2.0 + PI * 1.8, 24, Color(1, 1, 1, 0.6), 1.5 * s, false)
	if not with_label: return
	var label := String(BUFF_NAMES.get(kind, kind))
	canvas.draw_string_outline(font, c + Vector2(-45, 33), label, HORIZONTAL_ALIGNMENT_CENTER, 90, 14, 4, Color(0, 0, 0, 0.9))
	canvas.draw_string(font, c + Vector2(-45, 33), label, HORIZONTAL_ALIGNMENT_CENTER, 90, 14, col.lightened(0.5))

## Status over an enemy: burning, slowed, stunned, exposed. `r` is the badge radius.
static var _flame_order := PackedInt32Array()

static func draw_status(canvas: CanvasItem, kind: String, c: Vector2, r: float, time: float) -> void:
	var col: Color = STATUS_COLORS.get(kind, Color.WHITE)
	_badge(canvas, c, r, col)
	var u := r * 0.6
	match kind:
		"burn":
			var flame := PackedVector2Array([c + Vector2(0, -u * 1.25), c + Vector2(u * 0.55, -u * 0.35), c + Vector2(u * 0.8, u * 0.25), c + Vector2(u * 0.45, u * 0.85), c + Vector2(0, u), c + Vector2(-u * 0.45, u * 0.85), c + Vector2(-u * 0.8, u * 0.25), c + Vector2(-u * 0.45, -u * 0.3)])
			# The flame's triangulation never changes (it only scales): computed once (performance, 2026-10-22: every burning
			# enemy shows this icon each frame).
			if _flame_order.is_empty(): _flame_order = Geometry2D.triangulate_polygon(flame)
			var core := PackedVector2Array([c + Vector2(0, -u * 0.2), c + Vector2(u * 0.35, u * 0.4), c + Vector2(0, u * 0.8), c + Vector2(-u * 0.35, u * 0.4)])
			var points := PackedVector2Array()
			var colours := PackedColorArray()
			for index in _flame_order:
				points.append(flame[index]); colours.append(col)
			for index in [0, 1, 2, 0, 2, 3]:
				points.append(core[index]); colours.append(Color(1.0, 0.92, 0.6))
			var order := PackedInt32Array()
			for k in points.size(): order.append(k)
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, colours)
		"slow":
			for k in 6:
				var d := Vector2.from_angle(float(k) * TAU / 6.0 - PI * 0.5)
				canvas.draw_line(c, c + d * u * 1.15, col, 1.6, false)
				var b := c + d * u * 0.7
				canvas.draw_line(b, b + d.rotated(0.8) * u * 0.3, col, 1.3, false)
				canvas.draw_line(b, b + d.rotated(-0.8) * u * 0.3, col, 1.3, false)
		"stun":
			for k in 3:
				var a := time * 5.0 + float(k) * TAU / 3.0
				var p := c + Vector2.from_angle(a) * u * 0.7
				canvas.draw_line(p - Vector2(u * 0.35, 0), p + Vector2(u * 0.35, 0), col, 1.8, false)
				canvas.draw_line(p - Vector2(0, u * 0.35), p + Vector2(0, u * 0.35), col, 1.8, false)
			canvas.draw_circle(c, u * 0.25, Color.WHITE)
		"frozen_0", "frozen_1", "frozen_2":
			# 빙결 (Freeze): an ice block, and under it one pip per hit it has taken (three break it).
			var block := PackedVector2Array()
			for k in 6: block.append(c + Vector2.from_angle(float(k) * TAU / 6.0 + PI / 6.0) * u * 0.95 + Vector2(0, -u * 0.15))
			canvas.draw_colored_polygon(block, Color(col, 0.55))
			block.append(block[0])
			canvas.draw_polyline(block, col, 1.4, false)
			var hits := int(kind.substr(7))
			for k in 2:
				canvas.draw_circle(c + Vector2((float(k) - 0.5) * u * 0.9, u * 1.05), u * 0.22, col if k < hits else Color(col, 0.25))
		"thaw":
			# Thawing after broken ice: a cracked flake (takes more damage, slower).
			for k in 6:
				var d := Vector2.from_angle(float(k) * TAU / 6.0 - PI * 0.5)
				canvas.draw_line(c, c + d * u * (1.15 if k % 2 == 0 else 0.7), col, 1.6, false)
			canvas.draw_line(c + Vector2(-u, -u * 0.2), c + Vector2(u, u * 0.3), Color(1, 1, 1, 0.9), 1.3, false)
		"exposed":
			canvas.draw_arc(c, u * 0.8, 0.0, TAU, 14, col, 1.6, false)
			canvas.draw_line(c + Vector2(-u * 1.15, 0), c + Vector2(u * 1.15, 0), col, 1.6, false)
			canvas.draw_line(c + Vector2(0, -u * 1.15), c + Vector2(0, u * 1.15), col, 1.6, false)

static var _ult_textures := {}

static func _ult_texture(id: String) -> Texture2D:
	if _ult_textures.has(id): return _ult_textures[id]
	var path := "res://assets/ults/ult_%s.png" % id
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_ult_textures[id] = texture
	return texture

## The bare emblem of a ship's ultimate (no plate), for the small HUD icons of an ultimate that is running.
static func ult_glyph(canvas: CanvasItem, ship_id: String, c: Vector2, u: float) -> void:
	var picture := _ult_texture(ship_id)
	if picture != null: canvas.draw_texture_rect(picture, Rect2(c - Vector2(u, u) * 0.5, Vector2(u, u)), false, Color(1, 1, 1, 0.98))

## The ultimate emblem of a ship, in the manner of Overwatch: a dark hexagonal plate and a single-colour (white) painted picture of the ability
## (assets/ults, made by tools/ult_icons.py): repair shield, sun burst, thunderhead, fortress, snowflake and time ring, rift.
static func draw_ult(canvas: CanvasItem, ship_id: String, c: Vector2, r: float, ready_glow: float = 0.0) -> void:
	var col: Color = ULT_COLORS.get(ship_id, Color("5cf0ff"))
	var plate := PackedVector2Array()
	for i in 6: plate.append(c + Vector2.from_angle(float(i) * TAU / 6.0 + PI / 6.0) * (r + 1.0))
	if ready_glow > 0.0:
		var halo := PackedVector2Array()
		for p in plate: halo.append(c + (p - c) * (1.16 + 0.06 * ready_glow))
		canvas.draw_colored_polygon(halo, Color(col, 0.22 + 0.18 * ready_glow))
	canvas.draw_colored_polygon(plate, Color(0.03, 0.05, 0.10, 0.96))
	canvas.draw_polyline(plate + PackedVector2Array([plate[0]]), Color(col, 0.9), 1.8, false)
	var picture := _ult_texture(ship_id)
	if picture != null:
		var side := r * 1.85
		canvas.draw_texture_rect(picture, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1, 1, 1, 0.98))
