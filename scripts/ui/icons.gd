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
static func draw_pickup(canvas: CanvasItem, font: Font, kind: String, at: Vector2, time: float, with_label: bool = true) -> void:
	var col: Color = BUFF_COLORS.get(kind, Color.WHITE)
	var c := at + Vector2(0, sin(time * 3.2 + at.x * 0.03) * 2.5)
	var pulse := 0.5 + 0.5 * sin(time * 4.0 + at.y * 0.02)
	# Soft light behind it: wide faint layers, then a short column.
	for k in 7: canvas.draw_circle(c, 46.0 + 4.0 * pulse - float(k) * 6.0, Color(col, 0.028))
	canvas.draw_polygon(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(9, 0), c + Vector2(3, -52), c + Vector2(-3, -52)]), PackedColorArray([Color(col, 0.22), Color(col, 0.22), Color(col, 0.0), Color(col, 0.0)]))
	draw_buff(canvas, kind, c, 14.0)
	canvas.draw_arc(c, 19.0 + 1.5 * pulse, time * 2.0, time * 2.0 + PI * 0.8, 12, Color(1, 1, 1, 0.6), 1.5, true)
	canvas.draw_arc(c, 19.0 + 1.5 * pulse, time * 2.0 + PI, time * 2.0 + PI * 1.8, 12, Color(1, 1, 1, 0.6), 1.5, true)
	if not with_label: return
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
	canvas.draw_polyline(plate + PackedVector2Array([plate[0]]), Color(col, 0.9), 1.8, true)
	var picture := _ult_texture(ship_id)
	if picture != null:
		var side := r * 1.85
		canvas.draw_texture_rect(picture, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1, 1, 1, 0.98))
