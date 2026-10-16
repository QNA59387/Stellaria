extends RefCounted
## One icon set for the HUD and the field (user request 2026-10-16): the nine buffs, the status effects shown over enemies, and the six
## ultimates in the manner of Overwatch (a round badge with an emblem). Every icon is a small vector drawing in a dark disc with a ring in
## its colour so it reads on any background.

const BUFF_NAMES := {"luck": "행운", "explosion": "폭발", "repair": "수리", "phase": "위상", "rapid": "급속", "triple": "삼중", "pierce": "관통", "overcharge": "과충전", "absorb": "흡수"}
const BUFF_COLORS := {
	"luck": Color("97ff8b"), "explosion": Color("ff7048"), "repair": Color("52f497"), "phase": Color("b385ff"), "rapid": Color("48e6e7"),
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
		"luck":
			for k in 4:
				canvas.draw_circle(c + Vector2.from_angle(float(k) * PI * 0.5 + PI * 0.25) * u * 0.5, u * 0.48, col)
			canvas.draw_line(c + Vector2(0, u * 0.3), c + Vector2(u * 0.25, u * 1.1), bright, 2.0, true)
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
	var c := at + Vector2(0, sin(time * 3.2 + at.x * 0.03) * 3.0)
	var pulse := 0.5 + 0.5 * sin(time * 5.0 + at.y * 0.02)
	canvas.draw_polygon(PackedVector2Array([c + Vector2(-12, 0), c + Vector2(12, 0), c + Vector2(4, -80), c + Vector2(-4, -80)]), PackedColorArray([Color(col, 0.35), Color(col, 0.35), Color(col, 0.0), Color(col, 0.0)]))
	for k in 3: canvas.draw_circle(c, 40.0 + 6.0 * pulse - float(k) * 9.0, Color(col, 0.07))
	draw_buff(canvas, kind, c, 22.0)
	canvas.draw_arc(c, 29.0 + 2.0 * pulse, time * 2.0, time * 2.0 + PI * 1.2, 16, Color(1, 1, 1, 0.8), 2.0, true)
	canvas.draw_arc(c, 29.0 + 2.0 * pulse, time * 2.0 + PI, time * 2.0 + PI * 2.2, 16, Color(1, 1, 1, 0.8), 2.0, true)
	var label := String(BUFF_NAMES.get(kind, kind))
	canvas.draw_string_outline(font, c + Vector2(-40, 46), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, 5, Color(0, 0, 0, 0.9))
	canvas.draw_string(font, c + Vector2(-40, 46), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, col.lightened(0.5))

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

## The ultimate badge of a ship (Overwatch style): the emblem is the ability in one picture.
static func draw_ult(canvas: CanvasItem, ship_id: String, c: Vector2, r: float, ready_glow: float = 0.0) -> void:
	var col: Color = ULT_COLORS.get(ship_id, Color("5cf0ff"))
	if ready_glow > 0.0: canvas.draw_circle(c, r + 5.0 + 3.0 * ready_glow, Color(col, 0.25 + 0.15 * ready_glow))
	_badge(canvas, c, r, col, 0.95)
	var u := r * 0.62
	match ship_id:
		"flare":
			canvas.draw_circle(c, u * 0.55, col)
			for i in 12:
				var d := Vector2.from_angle(float(i) * TAU / 12.0)
				canvas.draw_colored_polygon(PackedVector2Array([c + d * u * 0.75 + d.orthogonal() * u * 0.14, c + d * u * (1.2 if i % 2 == 0 else 1.0), c + d * u * 0.75 - d.orthogonal() * u * 0.14]), col)
			canvas.draw_circle(c, u * 0.28, Color(1, 0.95, 0.7))
		"splitter":
			for offset: float in [-0.7, 0.0, 0.7]:
				var x := offset * u
				var bolt := PackedVector2Array([c + Vector2(x + u * 0.2, -u * 1.1), c + Vector2(x - u * 0.35, u * 0.1), c + Vector2(x, u * 0.1), c + Vector2(x - u * 0.2, u * 1.1), c + Vector2(x + u * 0.4, -u * 0.2), c + Vector2(x + u * 0.05, -u * 0.2)])
				canvas.draw_colored_polygon(bolt, col if offset == 0.0 else Color(col, 0.7))
		"titan":
			var hexagon := PackedVector2Array()
			for i in 6: hexagon.append(c + Vector2.from_angle(float(i) * TAU / 6.0 + PI / 6.0) * u * 1.2)
			canvas.draw_colored_polygon(hexagon, Color(col, 0.35))
			canvas.draw_polyline(hexagon + PackedVector2Array([hexagon[0]]), col, 2.6, true)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u * 0.7), c + Vector2(u * 0.6, -u * 0.35), c + Vector2(u * 0.5, u * 0.35), c + Vector2(0, u * 0.8), c + Vector2(-u * 0.5, u * 0.35), c + Vector2(-u * 0.6, -u * 0.35)]), col)
		"swift":
			for k in 6:
				var d := Vector2.from_angle(float(k) * TAU / 6.0 - PI * 0.5)
				canvas.draw_line(c, c + d * u * 1.2, col, 2.2, true)
				var b := c + d * u * 0.75
				canvas.draw_line(b, b + d.rotated(0.8) * u * 0.32, col, 1.8, true)
				canvas.draw_line(b, b + d.rotated(-0.8) * u * 0.32, col, 1.8, true)
			canvas.draw_arc(c, u * 1.3, -PI * 0.5, PI * 0.9, 20, Color(1, 1, 1, 0.8), 1.6, true)
		"piercer":
			canvas.draw_arc(c, u * 1.1, 0.0, TAU, 24, col, 2.4, true)
			canvas.draw_arc(c, u * 0.6, PI * 0.2, PI * 1.5, 14, col, 2.4, true)
			canvas.draw_polyline(PackedVector2Array([c + Vector2(-u * 0.1, -u * 1.3), c + Vector2(u * 0.25, -u * 0.4), c + Vector2(-u * 0.2, u * 0.1), c + Vector2(u * 0.2, u * 1.3)]), Color.WHITE, 2.4, true)
		_:
			# 오리온: a cross inside two arcs (restore and guard).
			canvas.draw_rect(Rect2(c + Vector2(-u * 0.22, -u * 0.8), Vector2(u * 0.44, u * 1.6)), col)
			canvas.draw_rect(Rect2(c + Vector2(-u * 0.8, -u * 0.22), Vector2(u * 1.6, u * 0.44)), col)
			canvas.draw_arc(c, u * 1.25, PI * 0.15, PI * 0.85, 10, Color(1, 1, 1, 0.8), 2.0, true)
			canvas.draw_arc(c, u * 1.25, PI * 1.15, PI * 1.85, 10, Color(1, 1, 1, 0.8), 2.0, true)
