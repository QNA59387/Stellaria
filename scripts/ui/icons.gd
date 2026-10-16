extends RefCounted
## One icon set for the HUD and the field (user request 2026-10-16): the nine buffs, the status effects shown over enemies, and the six
## ultimates in the manner of Overwatch (a round badge with an emblem). Every icon is a small vector drawing in a dark disc with a ring in
## its colour so it reads on any background.

const BUFF_NAMES := {"explosion": "폭발", "repair": "수리", "phase": "무적", "rapid": "가속", "triple": "다중 사격", "pierce": "관통", "overcharge": "강화 사격", "absorb": "흡수"}
const BUFF_COLORS := {
	"explosion": Color("ff7048"), "repair": Color("52f497"), "phase": Color("b385ff"), "rapid": Color("48e6e7"),
	"triple": Color("ffbd47"), "pierce": Color("68b5ff"), "overcharge": Color("ff5ca5"), "absorb": Color("be82ff"),
}
const STATUS_COLORS := {"burn": Color("ff8a3c"), "slow": Color("8fe3ff"), "stun": Color("ffe45c"), "exposed": Color("ff6b6b")}
const ULT_COLORS := {
	"orion": Color("5cf0ff"), "flare": Color("ff8a3c"), "splitter": Color("ffe45c"), "titan": Color("6fb4ff"), "swift": Color("b6f0ff"), "piercer": Color("c58cff"),
}

static func is_buff(kind: String) -> bool:
	return BUFF_COLORS.has(kind)

static func _badge(canvas: CanvasItem, c: Vector2, r: float, col: Color, back_alpha: float = 0.92) -> void:
	canvas.draw_circle(c, r + 2.0, Color(col, 0.28))
	canvas.draw_circle(c, r, Color(0.03, 0.05, 0.10, back_alpha))
	canvas.draw_arc(c, r, 0.0, TAU, 32, col, maxf(1.6, r * 0.12), true)

## The bare pictogram (no badge), `u` is the unit size (about the radius of the picture).
static func buff_glyph(canvas: CanvasItem, kind: String, c: Vector2, u: float, col: Color) -> void:
	var bright := col.lightened(0.35)
	match kind:
		"explosion":
			var star := PackedVector2Array()
			for i in 16: star.append(c + Vector2.from_angle(float(i) * TAU / 16.0) * u * (1.15 if i % 2 == 0 else 0.55))
			canvas.draw_colored_polygon(star, col)
			canvas.draw_circle(c, u * 0.3, Color(1.0, 0.95, 0.7))
		"repair":
			canvas.draw_rect(Rect2(c + Vector2(-u * 0.25, -u * 0.95), Vector2(u * 0.5, u * 1.9)), col)
			canvas.draw_rect(Rect2(c + Vector2(-u * 0.95, -u * 0.25), Vector2(u * 1.9, u * 0.5)), col)
			canvas.draw_rect(Rect2(c + Vector2(-u * 0.12, -u * 0.6), Vector2(u * 0.24, u * 1.2)), Color.WHITE)
		"phase":
			canvas.draw_arc(c, u * 0.95, 0.0, TAU, 24, bright, 2.4, true)
			for k in 6:
				var a := float(k) * TAU / 6.0
				canvas.draw_arc(c, u * 0.55, a, a + 0.55, 6, col, 2.4, true)
			canvas.draw_circle(c, u * 0.18, Color.WHITE)
		"rapid":
			for offset: float in [-0.55, 0.45]:
				canvas.draw_polyline(PackedVector2Array([c + Vector2(offset - 0.45, -0.9) * u, c + Vector2(offset + 0.45, 0) * u, c + Vector2(offset - 0.45, 0.9) * u]), bright, maxf(2.2, u * 0.28), true)
		"triple":
			for offset: float in [-0.7, 0.0, 0.7]:
				canvas.draw_line(c + Vector2(offset * u, u * 0.95), c + Vector2(offset * u, -u * 0.7), bright, maxf(2.4, u * 0.3), true)
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(offset * u, -u * 1.1), c + Vector2(offset * u - u * 0.22, -u * 0.6), c + Vector2(offset * u + u * 0.22, -u * 0.6)]), bright)
		"pierce":
			canvas.draw_line(c + Vector2(-u * 0.9, 0), c + Vector2(u * 0.7, 0), bright, maxf(2.4, u * 0.26), true)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(u * 1.15, 0), c + Vector2(u * 0.55, -u * 0.45), c + Vector2(u * 0.55, u * 0.45)]), bright)
			for x: float in [-0.25, 0.25]:
				canvas.draw_line(c + Vector2(x * u, -u * 0.8), c + Vector2(x * u, u * 0.8), col, 2.2, true)
		"overcharge":
			var bolt := PackedVector2Array([c + Vector2(u * 0.25, -u * 1.15), c + Vector2(-u * 0.6, u * 0.1), c + Vector2(-u * 0.05, u * 0.1), c + Vector2(-u * 0.25, u * 1.15), c + Vector2(u * 0.6, -u * 0.2), c + Vector2(u * 0.05, -u * 0.2)])
			canvas.draw_colored_polygon(bolt, bright)
		"absorb":
			canvas.draw_arc(c + Vector2(0, -u * 0.1), u * 0.7, 0.0, PI, 14, col, maxf(3.0, u * 0.42), true)
			canvas.draw_line(c + Vector2(-u * 0.7, -u * 0.1), c + Vector2(-u * 0.7, u * 0.85), col, maxf(3.0, u * 0.42), true)
			canvas.draw_line(c + Vector2(u * 0.7, -u * 0.1), c + Vector2(u * 0.7, u * 0.85), col, maxf(3.0, u * 0.42), true)
			canvas.draw_rect(Rect2(c + Vector2(-u * 0.95, u * 0.5), Vector2(u * 0.5, u * 0.35)), Color.WHITE)
			canvas.draw_rect(Rect2(c + Vector2(u * 0.45, u * 0.5), Vector2(u * 0.5, u * 0.35)), Color.WHITE)
		_:
			canvas.draw_circle(c, u * 0.6, col)

static func draw_buff(canvas: CanvasItem, kind: String, c: Vector2, r: float) -> void:
	var col: Color = BUFF_COLORS.get(kind, Color.WHITE)
	_badge(canvas, c, r, col)
	buff_glyph(canvas, kind, c, r * 0.58, col)

## A buff lying on the field: the badge, a ring turning round it, a light column and its name underneath.
static func draw_pickup(canvas: CanvasItem, font: Font, kind: String, at: Vector2, time: float) -> void:
	var col: Color = BUFF_COLORS.get(kind, Color.WHITE)
	var c := at + Vector2(0, sin(time * 3.2 + at.x * 0.03) * 2.5)
	var pulse := 0.5 + 0.5 * sin(time * 4.0 + at.y * 0.02)
	# Soft light behind it: wide faint layers, then a short column.
	for k in 7: canvas.draw_circle(c, 46.0 + 4.0 * pulse - float(k) * 6.0, Color(col, 0.028))
	canvas.draw_polygon(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(9, 0), c + Vector2(3, -52), c + Vector2(-3, -52)]), PackedColorArray([Color(col, 0.22), Color(col, 0.22), Color(col, 0.0), Color(col, 0.0)]))
	draw_buff(canvas, kind, c, 14.0)
	canvas.draw_arc(c, 19.0 + 1.5 * pulse, time * 2.0, time * 2.0 + PI * 0.8, 12, Color(1, 1, 1, 0.6), 1.5, true)
	canvas.draw_arc(c, 19.0 + 1.5 * pulse, time * 2.0 + PI, time * 2.0 + PI * 1.8, 12, Color(1, 1, 1, 0.6), 1.5, true)
	var label := String(BUFF_NAMES.get(kind, kind))
	canvas.draw_string_outline(font, c + Vector2(-45, 33), label, HORIZONTAL_ALIGNMENT_CENTER, 90, 12, 4, Color(0, 0, 0, 0.9))
	canvas.draw_string(font, c + Vector2(-45, 33), label, HORIZONTAL_ALIGNMENT_CENTER, 90, 12, col.lightened(0.5))

## Status over an enemy: burning, slowed, stunned, exposed. `r` is the badge radius.
static func draw_status(canvas: CanvasItem, kind: String, c: Vector2, r: float, time: float) -> void:
	var col: Color = STATUS_COLORS.get(kind, Color.WHITE)
	_badge(canvas, c, r, col)
	var u := r * 0.6
	match kind:
		"burn":
			var flame := PackedVector2Array([c + Vector2(0, -u * 1.25), c + Vector2(u * 0.55, -u * 0.35), c + Vector2(u * 0.8, u * 0.25), c + Vector2(u * 0.45, u * 0.85), c + Vector2(0, u), c + Vector2(-u * 0.45, u * 0.85), c + Vector2(-u * 0.8, u * 0.25), c + Vector2(-u * 0.45, -u * 0.3)])
			canvas.draw_colored_polygon(flame, col)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u * 0.2), c + Vector2(u * 0.35, u * 0.4), c + Vector2(0, u * 0.8), c + Vector2(-u * 0.35, u * 0.4)]), Color(1.0, 0.92, 0.6))
		"slow":
			for k in 6:
				var d := Vector2.from_angle(float(k) * TAU / 6.0 - PI * 0.5)
				canvas.draw_line(c, c + d * u * 1.15, col, 1.6, true)
				var b := c + d * u * 0.7
				canvas.draw_line(b, b + d.rotated(0.8) * u * 0.3, col, 1.3, true)
				canvas.draw_line(b, b + d.rotated(-0.8) * u * 0.3, col, 1.3, true)
		"stun":
			for k in 3:
				var a := time * 5.0 + float(k) * TAU / 3.0
				var p := c + Vector2.from_angle(a) * u * 0.7
				canvas.draw_line(p - Vector2(u * 0.35, 0), p + Vector2(u * 0.35, 0), col, 1.8, true)
				canvas.draw_line(p - Vector2(0, u * 0.35), p + Vector2(0, u * 0.35), col, 1.8, true)
			canvas.draw_circle(c, u * 0.25, Color.WHITE)
		"exposed":
			canvas.draw_arc(c, u * 0.8, 0.0, TAU, 14, col, 1.6, true)
			canvas.draw_line(c + Vector2(-u * 1.15, 0), c + Vector2(u * 1.15, 0), col, 1.6, true)
			canvas.draw_line(c + Vector2(0, -u * 1.15), c + Vector2(0, u * 1.15), col, 1.6, true)

## A polygon with a dark drop shadow, so the white pictures hold their shape on any ground.
static func _solid(canvas: CanvasItem, points: PackedVector2Array, col: Color) -> void:
	var shadow := PackedVector2Array()
	for p in points: shadow.append(p + Vector2(1.5, 2.0))
	if not Geometry2D.triangulate_polygon(points).is_empty():
		canvas.draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
		canvas.draw_colored_polygon(points, col)

static func _bolt(c: Vector2, u: float, s: float = 1.0) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(u * 0.3, -u * 1.2) * s, c + Vector2(-u * 0.55, u * 0.12) * s, c + Vector2(-u * 0.02, u * 0.12) * s, c + Vector2(-u * 0.3, u * 1.2) * s, c + Vector2(u * 0.6, -u * 0.25) * s, c + Vector2(u * 0.06, -u * 0.25) * s])

## The ultimate emblem of a ship, drawn in the manner of Overwatch: no round buff badge but a dark angular plate with a bold white picture of
## the ability itself and one accent colour. Each one shows what it does: repair shield, sun burst, thunderhead, fortress, snowflake, rift.
static func draw_ult(canvas: CanvasItem, ship_id: String, c: Vector2, r: float, ready_glow: float = 0.0) -> void:
	var col: Color = ULT_COLORS.get(ship_id, Color("5cf0ff"))
	var plate := PackedVector2Array()
	for i in 6: plate.append(c + Vector2.from_angle(float(i) * TAU / 6.0 + PI / 6.0) * (r + 1.0))
	if ready_glow > 0.0:
		var halo := PackedVector2Array()
		for p in plate: halo.append(c + (p - c) * (1.18 + 0.06 * ready_glow))
		canvas.draw_colored_polygon(halo, Color(col, 0.22 + 0.18 * ready_glow))
	canvas.draw_colored_polygon(plate, Color(0.02, 0.03, 0.07, 0.95))
	var inner := PackedVector2Array()
	for p in plate: inner.append(c + (p - c) * 0.82)
	canvas.draw_colored_polygon(inner, Color(col, 0.20))
	canvas.draw_polyline(plate + PackedVector2Array([plate[0]]), Color(col, 0.9), 1.8, true)
	var u := r * 0.7
	var white := Color(1, 1, 1, 0.98)
	match ship_id:
		"flare":
			# A bursting sun: a jagged blast star with a hot core and flame tongues.
			var star := PackedVector2Array()
			for i in 24: star.append(c + Vector2.from_angle(float(i) * TAU / 24.0 - PI * 0.5) * u * (1.35 if i % 2 == 0 else 0.7))
			_solid(canvas, star, col.lightened(0.15))
			canvas.draw_circle(c, u * 0.62, Color(1.0, 0.97, 0.8))
			canvas.draw_circle(c, u * 0.36, col)
		"splitter":
			# A thunderhead with three bolts falling out of it.
			var cloud := col.lightened(0.1)
			for part: Array in [[Vector2(-0.75, -0.55), 0.5], [Vector2(-0.1, -0.85), 0.62], [Vector2(0.65, -0.55), 0.5]]:
				canvas.draw_circle(c + part[0] * u + Vector2(1.5, 2.0), float(part[1]) * u, Color(0, 0, 0, 0.5))
			for part: Array in [[Vector2(-0.75, -0.55), 0.5], [Vector2(-0.1, -0.85), 0.62], [Vector2(0.65, -0.55), 0.5]]:
				canvas.draw_circle(c + part[0] * u, float(part[1]) * u, cloud)
			canvas.draw_rect(Rect2(c + Vector2(-1.25, -0.6) * u, Vector2(2.5, 0.5) * u), cloud)
			_solid(canvas, _bolt(c + Vector2(-0.7, 0.55) * u, u * 0.55), white)
			_solid(canvas, _bolt(c + Vector2(0.0, 0.7) * u, u * 0.75), Color(1.0, 0.95, 0.5))
			_solid(canvas, _bolt(c + Vector2(0.7, 0.55) * u, u * 0.55), white)
		"titan":
			# A fortress shield: heavy plate with a rim, a central boss and rivets.
			var shield := PackedVector2Array([c + Vector2(-1.05, -1.1) * u, c + Vector2(1.05, -1.1) * u, c + Vector2(1.05, 0.2) * u, c + Vector2(0.0, 1.35) * u, c + Vector2(-1.05, 0.2) * u])
			_solid(canvas, shield, white)
			var face := PackedVector2Array()
			for p in shield: face.append(c + (p - c) * 0.72 + Vector2(0, -u * 0.05))
			canvas.draw_colored_polygon(face, col.darkened(0.15))
			canvas.draw_rect(Rect2(c + Vector2(-0.16, -0.85) * u, Vector2(0.32, 1.7) * u), white)
			canvas.draw_rect(Rect2(c + Vector2(-0.7, -0.25) * u, Vector2(1.4, 0.3) * u), white)
			for rivet: Vector2 in [Vector2(-0.85, -0.9), Vector2(0.85, -0.9)]: canvas.draw_circle(c + rivet * u, u * 0.09, col.darkened(0.3))
		"swift":
			# A snowflake in white with a stopped clock hand: time frozen.
			for k in 6:
				var d := Vector2.from_angle(float(k) * TAU / 6.0 - PI * 0.5)
				canvas.draw_line(c - d * u * 0.15 + Vector2(1.5, 2.0), c + d * u * 1.4 + Vector2(1.5, 2.0), Color(0, 0, 0, 0.5), 4.2, true)
			for k in 6:
				var d := Vector2.from_angle(float(k) * TAU / 6.0 - PI * 0.5)
				canvas.draw_line(c, c + d * u * 1.4, white, 3.4, true)
				var b := c + d * u * 0.85
				canvas.draw_line(b, b + d.rotated(0.75) * u * 0.5, white, 2.6, true)
				canvas.draw_line(b, b + d.rotated(-0.75) * u * 0.5, white, 2.6, true)
			canvas.draw_circle(c, u * 0.42, col)
			canvas.draw_circle(c, u * 0.22, white)
		"piercer":
			# A rift: a purple void torn open between two jagged lips, with matter streaming in.
			var left := PackedVector2Array([c + Vector2(0.0, -1.4) * u, c + Vector2(-0.45, -0.7) * u, c + Vector2(0.1, -0.2) * u, c + Vector2(-0.5, 0.45) * u, c + Vector2(0.0, 1.4) * u, c + Vector2(-1.2, 0.8) * u, c + Vector2(-1.35, -0.6) * u])
			var right := PackedVector2Array([c + Vector2(0.0, -1.4) * u, c + Vector2(1.35, -0.6) * u, c + Vector2(1.2, 0.8) * u, c + Vector2(0.0, 1.4) * u, c + Vector2(0.5, 0.45) * u, c + Vector2(-0.1, -0.2) * u, c + Vector2(0.45, -0.7) * u])
			_solid(canvas, left, col.lightened(0.55))
			_solid(canvas, right, col.lightened(0.55))
			var rift := PackedVector2Array([c + Vector2(0.0, -1.4) * u, c + Vector2(0.45, -0.7) * u, c + Vector2(-0.1, -0.2) * u, c + Vector2(0.5, 0.45) * u, c + Vector2(0.0, 1.4) * u, c + Vector2(-0.5, 0.45) * u, c + Vector2(0.1, -0.2) * u, c + Vector2(-0.45, -0.7) * u])
			canvas.draw_colored_polygon(rift, col.darkened(0.25))
			canvas.draw_line(c + Vector2(0.0, -1.1) * u, c + Vector2(0.0, 1.1) * u, Color(0.95, 0.8, 1.0), 1.6, true)
		_:
			# 오리온: a repair shield, a cross cut into it and two arrows lifting.
			var shield := PackedVector2Array([c + Vector2(-0.95, -1.1) * u, c + Vector2(0.95, -1.1) * u, c + Vector2(0.95, 0.15) * u, c + Vector2(0.0, 1.35) * u, c + Vector2(-0.95, 0.15) * u])
			_solid(canvas, shield, white)
			canvas.draw_rect(Rect2(c + Vector2(-0.17, -0.7) * u, Vector2(0.34, 1.3) * u), col.darkened(0.1))
			canvas.draw_rect(Rect2(c + Vector2(-0.6, -0.22) * u, Vector2(1.2, 0.34) * u), col.darkened(0.1))
			for side: float in [-1.0, 1.0]:
				_solid(canvas, PackedVector2Array([c + Vector2(side * 1.4, -0.9) * u, c + Vector2(side * 1.15, -0.45) * u, c + Vector2(side * 1.65, -0.45) * u]), col.lightened(0.2))
