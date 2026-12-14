extends RefCounted
## P8-00/01 UI Component Kit for the D6 Mobile-Game-Style Lobby:
## theme palette, Minecraft Nether Star gem vector icon, Coin icon, glowing Hexagon Ship Portal,
## and Neon Scanline Launch CTA button.

const Fonts = preload("res://scripts/ui/fonts.gd")
const Visuals = preload("res://scripts/ui/visuals.gd")
const DailyShop = preload("res://scripts/meta/daily_shop.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Badges = preload("res://scripts/meta/badges.gd")

static var preview_theme_id := ""

static func palette(profile: Dictionary) -> Dictionary:
	if preview_theme_id != "":
		return DailyShop.theme_by_id(preview_theme_id)
	return DailyShop.active_theme(profile)

static func box(fill: Color, border: Color, border_w: int = 2, radius: int = 10, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

static func style_button(btn: Button, bg: Color, border: Color, text_col: Color = Color("f4f2ff"), radius: int = 8, font_size: int = 16) -> void:
	btn.add_theme_stylebox_override("normal", box(bg, border, 2, radius, 12, 6))
	btn.add_theme_stylebox_override("hover", box(bg.lightened(0.14), border.lightened(0.2), 2, radius, 12, 6))
	btn.add_theme_stylebox_override("pressed", box(bg.darkened(0.12), border, 2, radius, 12, 6))
	btn.add_theme_stylebox_override("focus", box(bg.lightened(0.1), Color.WHITE, 2, radius, 12, 6))
	btn.add_theme_stylebox_override("disabled", box(Color(bg, 0.45), Color(border, 0.3), 1, radius, 12, 6))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.65, 0.68, 0.78, 0.6))
	btn.add_theme_font_override("font", Fonts.button())
	btn.add_theme_font_size_override("font_size", font_size)

static func draw_coin(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	CurrencyPill.draw_coin_icon(canvas, center, radius)

static func draw_nether_star(canvas: CanvasItem, center: Vector2, radius: float, time: float = 0.0) -> void:
	CurrencyPill.draw_nether_star_icon(canvas, center, radius, time)

## Self-drawing currency pill for Coin or Nether-Star Gem.
class CurrencyPill extends Control:
	var kind := "coins" # "coins" | "gems" | "tickets"
	var amount := 0
	var accent := Color("b85cff")
	var bg := Color("1a163d")
	func _init() -> void:
		custom_minimum_size = Vector2(138, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func set_value(new_amount: int) -> void:
		amount = new_amount
		queue_redraw()
	func _process(_dt: float) -> void:
		if kind == "gems": queue_redraw()
	static func draw_coin_icon(canvas: CanvasItem, center: Vector2, radius: float) -> void:
		canvas.draw_circle(center, radius + 2.5, Color(1.0, 0.80, 0.25, 0.22))
		canvas.draw_circle(center, radius, Color("f6c343"))
		canvas.draw_circle(center, radius * 0.78, Color("ffe38a"))
		canvas.draw_arc(center, radius * 0.72, 0.0, TAU, 24, Color("c48216"), 1.6, true)
		var font := Fonts.ui_bold()
		var sz := int(maxf(10.0, radius * 1.15))
		canvas.draw_string(font, center + Vector2(-radius * 0.44, radius * 0.42), "C", HORIZONTAL_ALIGNMENT_CENTER, radius * 0.88, sz, Color("6e3f05"))
	static func draw_nether_star_icon(canvas: CanvasItem, center: Vector2, radius: float, time: float = 0.0) -> void:
		var pulse := 0.92 + 0.08 * sin(time * 3.8)
		canvas.draw_circle(center, radius * 1.45 * pulse, Color(0.68, 0.48, 1.0, 0.16))
		canvas.draw_circle(center, radius * 1.05 * pulse, Color(0.55, 0.92, 1.0, 0.24))
		var outer := PackedVector2Array()
		var long_r := radius * 1.25
		var diag_r := radius * 0.68
		var waist_r := radius * 0.26
		for i in 16:
			var ang := -PI * 0.5 + float(i) * TAU / 16.0
			var r := waist_r
			if i % 4 == 0: r = long_r
			elif i % 4 == 2: r = diag_r
			outer.append(center + Vector2.from_angle(ang) * r)
		canvas.draw_colored_polygon(outer, Color(0.76, 0.88, 1.0, 0.96))
		var outline := PackedVector2Array(outer)
		outline.append(outer[0])
		canvas.draw_polyline(outline, Color(0.72, 0.45, 1.0, 0.95), 1.5, true)
		var inner := PackedVector2Array()
		for i in 8:
			var ang := -PI * 0.5 + float(i) * TAU / 8.0
			var r := radius * (0.82 if i % 2 == 0 else 0.22)
			inner.append(center + Vector2.from_angle(ang) * r)
		canvas.draw_colored_polygon(inner, Color(0.95, 0.98, 1.0, 1.0))
		canvas.draw_circle(center, radius * 0.26 * pulse, Color(1.0, 1.0, 1.0, 1.0))
		canvas.draw_line(center + Vector2(-radius * 0.5, 0), center + Vector2(radius * 0.5, 0), Color(0.60, 0.95, 1.0, 0.75), 1.2, true)
		canvas.draw_line(center + Vector2(0, -radius * 0.5), center + Vector2(0, radius * 0.5), Color(0.82, 0.60, 1.0, 0.75), 1.2, true)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var border := Color("f6c343") if kind == "coins" else (Color("8fd8ff") if kind == "gems" else accent)
		draw_rect(r, Color(bg, 0.92), true)
		draw_rect(r, Color(border, 0.55), false, 1.5)
		var icon_at := Vector2(20.0, size.y * 0.5)
		if kind == "coins":
			draw_coin_icon(self, icon_at, 11.0)
		elif kind == "gems":
			draw_nether_star_icon(self, icon_at, 11.0, Time.get_ticks_msec() * 0.001)
		else:
			# Crisp notched ticket icon
			var tr := Rect2(icon_at - Vector2(10, 7), Vector2(20, 14))
			draw_rect(tr, Color("ff9e5e"), true)
			draw_rect(tr, Color("ffe3b8"), false, 1.4)
			draw_circle(Vector2(tr.position.x, icon_at.y), 3.0, bg)
			draw_circle(Vector2(tr.end.x, icon_at.y), 3.0, bg)
			draw_line(Vector2(icon_at.x + 2, tr.position.y + 2), Vector2(icon_at.x + 2, tr.end.y - 2), Color("6e3410"), 1.2)
		var txt := Badges.with_commas(amount)
		draw_string(Fonts.ui_bold(), Vector2(36.0, size.y * 0.5 + 6.0), txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 42.0, 17, Color.WHITE)

## Centerpiece neon hexagon portal with the selected ship floating live inside (user reference UI).
class HexPortal extends Control:
	var ship_id := "orion"
	var accent := Color("40dfe8")
	var accent2 := Color("b85cff")
	var ship_scale := 2.15
	func _init() -> void:
		custom_minimum_size = Vector2(270, 224)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func set_ship(id: String) -> void:
		ship_id = Ships.safe_id(id)
		queue_redraw()
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var t := Time.get_ticks_msec() * 0.001
		var c := size * 0.5 + Vector2(0, 4)
		var radius := minf(size.x, size.y) * 0.44
		# Outer soft glow behind hexagon
		draw_circle(c, radius * 1.12, Color(accent, 0.09))
		draw_circle(c, radius * 0.78, Color(accent2, 0.12))
		# Outer neon hexagon (flat-top matching The Tower reference)
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 6:
			var a := float(i) * TAU / 6.0
			outer.append(c + Vector2.from_angle(a) * radius)
			inner.append(c + Vector2.from_angle(a) * (radius * 0.87))
		draw_colored_polygon(outer, Color(0.06, 0.05, 0.16, 0.72))
		var outer_loop := PackedVector2Array(outer); outer_loop.append(outer[0])
		var inner_loop := PackedVector2Array(inner); inner_loop.append(inner[0])
		# Multi-layer neon glow stroke
		draw_polyline(outer_loop, Color(accent, 0.25), 9.0, true)
		draw_polyline(outer_loop, Color(accent, 0.55), 4.5, true)
		draw_polyline(outer_loop, Color.WHITE.lerp(accent, 0.45), 2.2, true)
		draw_polyline(inner_loop, Color(accent2, 0.35), 1.3, true)
		# Slowly rotating energy arcs inside the portal
		var rot := t * 0.55
		for k in 3:
			var a0 := rot + float(k) * TAU / 3.0
			draw_arc(c, radius * 0.64, a0, a0 + 0.9, 16, Color(accent, 0.35), 1.8, true)
		# Floating selected ship right in the center!
		var bob := sin(t * 2.4) * 4.0
		var style := Ships.style_of(ship_id)
		draw_set_transform(c + Vector2(0, bob + 4.0), 0.0, Vector2.ONE * ship_scale)
		Visuals.ship(self, Vector2.ZERO, -PI * 0.5, t, false, true, style)
		draw_set_transform(Vector2.ZERO)

## Glowing Neon Scanline Launch CTA Button (matching the reference screenshot's bottom button).
class ScanlineButton extends Button:
	var neon := Color("c864ff")
	var fill_col := Color("180f33")
	func _init() -> void:
		flat = true
		custom_minimum_size = Vector2(340, 58)
		add_theme_font_override("font", Fonts.button())
		add_theme_font_size_override("font_size", 22)
		# Hide native Button text underneath custom _draw(); we render crisp glowing text on top.
		var clear := Color(0, 0, 0, 0)
		add_theme_color_override("font_color", clear)
		add_theme_color_override("font_hover_color", clear)
		add_theme_color_override("font_focus_color", clear)
		add_theme_color_override("font_pressed_color", clear)
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var hovered := is_hovered() or has_focus()
		var glow_a := 0.45 if hovered else 0.28
		draw_rect(r.grow(3), Color(neon, glow_a), false, 6.0)
		draw_rect(r, fill_col.lightened(0.14 if hovered else 0.04), true)
		var y := r.position.y + 4.0
		while y < r.end.y - 3.0:
			draw_line(Vector2(r.position.x + 6, y), Vector2(r.end.x - 6, y), Color(neon, 0.22 if hovered else 0.13), 1.0)
			y += 4.0
		draw_rect(r, neon.lightened(0.30 if hovered else 0.05), false, 2.6)
		if has_focus():
			draw_rect(r.grow(-3), Color(1.0, 1.0, 1.0, 0.45), false, 1.2)
		var font := Fonts.button()
		var fsize := 21
		var baseline := size.y * 0.5 + float(fsize) * 0.35
		draw_string(font, Vector2(0, baseline + 1.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fsize, Color(neon, 0.55))
		draw_string(font, Vector2(0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fsize, Color.WHITE)
