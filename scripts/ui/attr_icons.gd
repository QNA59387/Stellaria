extends RefCounted
## Attribute icons and card motifs (user request 2026-10-16: icons instead of the "[화염]" text, and a design that shows each
## attribute's character). `draw_icon` paints a badge (a dark disc, a ring in the attribute colour and a small vector glyph);
## `draw_motif` lays a faint animated pattern on a card face: embers rising for 화염, drifting snow for 빙결, flickering arcs for 전기,
## a hex lattice for 방벽, orbiting dots for 소환, falling drops for 흡수 and a heartbeat line for 체력.

const COLORS := {
	"화염": Color("ff7048"), "빙결": Color("7fe0ff"), "전기": Color("ffe45c"), "방벽": Color("5aa8ff"),
	"소환": Color("b58cff"), "흡수": Color("ff5c8a"), "체력": Color("7dff9c"),
	"특성": Color("ffc94d"),
}

static func has_icon(group: String) -> bool:
	return COLORS.has(group)

static func colour_of(group: String) -> Color:
	return COLORS.get(group, Color(0.85, 0.9, 1.0))

static func _heart(c: Vector2, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 28:
		var t := float(i) / 28.0 * TAU
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		points.append(c + Vector2(x, y) * r / 17.0)
	return points

## The badge: `r` is the radius of the disc.
static func draw_icon(canvas: CanvasItem, group: String, c: Vector2, r: float, time: float = 0.0) -> void:
	if not COLORS.has(group): return
	var col: Color = COLORS[group]
	canvas.draw_circle(c, r + 2.5, Color(col, 0.25))
	canvas.draw_circle(c, r, Color(0.03, 0.04, 0.09, 0.96))
	canvas.draw_arc(c, r, 0.0, TAU, 32, col, 2.2, true)
	var u := r * 0.62
	match group:
		"화염":
			var flame := PackedVector2Array([c + Vector2(0, -u * 1.25), c + Vector2(u * 0.55, -u * 0.35), c + Vector2(u * 0.8, u * 0.25), c + Vector2(u * 0.45, u * 0.85), c + Vector2(0, u), c + Vector2(-u * 0.45, u * 0.85), c + Vector2(-u * 0.8, u * 0.25), c + Vector2(-u * 0.45, -u * 0.3), c + Vector2(-u * 0.12, -u * 0.55)])
			canvas.draw_colored_polygon(flame, col)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -u * 0.25), c + Vector2(u * 0.35, u * 0.4), c + Vector2(0, u * 0.85), c + Vector2(-u * 0.35, u * 0.4)]), Color(1.0, 0.92, 0.6))
		"빙결":
			for k in 6:
				var d := Vector2.from_angle(float(k) * TAU / 6.0 - PI * 0.5)
				canvas.draw_line(c, c + d * u * 1.2, col, 2.0, true)
				var b := c + d * u * 0.78
				canvas.draw_line(b, b + d.rotated(0.8) * u * 0.34, col, 1.6, true)
				canvas.draw_line(b, b + d.rotated(-0.8) * u * 0.34, col, 1.6, true)
			canvas.draw_circle(c, u * 0.18, Color.WHITE)
		"전기":
			var bolt := PackedVector2Array([c + Vector2(u * 0.25, -u * 1.25), c + Vector2(-u * 0.7, u * 0.15), c + Vector2(-u * 0.05, u * 0.15), c + Vector2(-u * 0.3, u * 1.25), c + Vector2(u * 0.75, -u * 0.25), c + Vector2(u * 0.08, -u * 0.25)])
			canvas.draw_colored_polygon(bolt, col)
			canvas.draw_polyline(bolt + PackedVector2Array([bolt[0]]), Color(1, 1, 0.85), 1.2, true)
		"방벽":
			var shield := PackedVector2Array([c + Vector2(0, -u * 1.2), c + Vector2(u * 0.95, -u * 0.7), c + Vector2(u * 0.85, u * 0.35), c + Vector2(0, u * 1.25), c + Vector2(-u * 0.85, u * 0.35), c + Vector2(-u * 0.95, -u * 0.7)])
			canvas.draw_colored_polygon(shield, Color(col, 0.9))
			canvas.draw_line(c + Vector2(0, -u * 0.95), c + Vector2(0, u * 0.95), Color(1, 1, 1, 0.8), 1.6, true)
			canvas.draw_line(c + Vector2(-u * 0.7, -u * 0.2), c + Vector2(u * 0.7, -u * 0.2), Color(1, 1, 1, 0.8), 1.6, true)
		"소환":
			canvas.draw_circle(c, u * 0.32, col)
			canvas.draw_arc(c, u * 0.95, 0.0, TAU, 24, Color(col, 0.55), 1.4, true)
			for k in 3:
				var a := time * 1.6 + float(k) * TAU / 3.0
				canvas.draw_circle(c + Vector2.from_angle(a) * u * 0.95, u * 0.2, Color.WHITE)
		"흡수":
			var drop := PackedVector2Array([c + Vector2(0, -u * 1.25), c + Vector2(u * 0.7, u * 0.1), c + Vector2(u * 0.6, u * 0.75), c + Vector2(0, u * 1.1), c + Vector2(-u * 0.6, u * 0.75), c + Vector2(-u * 0.7, u * 0.1)])
			canvas.draw_colored_polygon(drop, col)
			canvas.draw_line(c + Vector2(-u * 0.25, u * 0.2), c + Vector2(-u * 0.12, u * 0.65), Color(1, 1, 1, 0.8), 2.0, true)
		"특성":
			var star := PackedVector2Array()
			for i in 10:
				star.append(c + Vector2.from_angle(float(i) * TAU / 10.0 - PI * 0.5) * (u * 1.3 if i % 2 == 0 else u * 0.55))
			canvas.draw_colored_polygon(star, col)
			canvas.draw_circle(c, u * 0.18, Color.WHITE)
		"체력":
			canvas.draw_colored_polygon(_heart(c + Vector2(0, -u * 0.05), u * 1.35), col)

## A faint pattern for the face of a card, inside `rect`. `time` is the card clock.
static func draw_motif(canvas: CanvasItem, group: String, rect: Rect2, time: float, strength: float = 1.0) -> void:
	if not COLORS.has(group): return
	var col: Color = COLORS[group]
	var a := 0.20 * strength
	match group:
		"화염":
			for k in 14:
				var cycle := fposmod(time * 0.35 + float(k) * 0.173, 1.0)
				var x := rect.position.x + rect.size.x * fposmod(float(k) * 0.37 + 0.08 * sin(time + float(k)), 1.0)
				var y := rect.end.y - 8.0 - cycle * rect.size.y * 0.75
				canvas.draw_circle(Vector2(x, y), 2.4 * (1.0 - cycle) + 0.6, Color(col, a * 2.2 * sin(cycle * PI)))
		"빙결":
			for k in 10:
				var cycle := fposmod(time * 0.18 + float(k) * 0.231, 1.0)
				var x := rect.position.x + rect.size.x * fposmod(float(k) * 0.29 + 0.05 * sin(time * 0.8 + float(k)), 1.0)
				var y := rect.position.y + 20.0 + cycle * (rect.size.y - 30.0)
				var p := Vector2(x, y)
				for arm in 3:
					var d := Vector2.from_angle(float(arm) * PI / 3.0 + time * 0.2 + float(k))
					canvas.draw_line(p - d * 4.0, p + d * 4.0, Color(col, a * 2.4 * sin(cycle * PI)), 1.2, true)
		"전기":
			# Not a bolt (too loud): a few tiny sparks that flick on and off, each a short crooked stroke.
			for k in 10:
				var flick := fposmod(time * 1.1 + float(k) * 0.173, 1.0)
				if flick > 0.28: continue
				var base := Vector2(rect.position.x + rect.size.x * fposmod(float(k) * 0.37 + 0.11, 1.0), rect.position.y + 30.0 + (rect.size.y - 60.0) * fposmod(float(k) * 0.61 + floorf(time * 1.1 + float(k) * 0.173) * 0.23, 1.0))
				var fade := 1.0 - flick / 0.28
				var mid := base + Vector2(3.0 * sin(float(k) * 3.1), 3.5)
				canvas.draw_polyline(PackedVector2Array([base, mid, mid + Vector2(-2.5 * cos(float(k)), 4.0)]), Color(col, a * 3.2 * fade), 1.2, true)
				canvas.draw_circle(base, 1.2, Color(col, a * 3.0 * fade))
		"방벽":
			var size := 22.0
			# Laid out from the card's middle so it is mirror-symmetric (2026-10-29 user).
			for row in range(-6, 7):
				for column in range(-4, 5):
					var centre := rect.get_center() + Vector2(float(column) * size * 1.5, float(row) * size * 0.88 + (size * 0.44 if absi(column) % 2 == 1 else 0.0))
					if not rect.grow(-6.0 - size * 0.5).has_point(centre): continue # the whole hexagon stays inside the card (2026-10-29)
					var pulse := 0.5 + 0.5 * sin(time * 1.4 - float(row + column) * 0.5)
					var hex := PackedVector2Array()
					for i in 7: hex.append(centre + Vector2.from_angle(float(i) * TAU / 6.0) * size * 0.5)
					canvas.draw_polyline(hex, Color(col, a * (0.5 + 1.1 * pulse)), 1.0, true)
		"소환":
			var centre := rect.get_center() + Vector2(0, 8.0)
			for ring in 2:
				for k in 4:
					var ang := time * (0.6 + 0.3 * float(ring)) * (1.0 if ring == 0 else -1.0) + float(k) * TAU / 4.0
					canvas.draw_circle(centre + Vector2.from_angle(ang) * (rect.size.x * (0.30 + 0.14 * float(ring))), 2.6, Color(col, a * 2.4))
		"흡수":
			for k in 9:
				var cycle := fposmod(time * 0.45 + float(k) * 0.213, 1.0)
				var x := rect.position.x + rect.size.x * fposmod(float(k) * 0.43, 1.0)
				var y := rect.position.y + 24.0 + cycle * (rect.size.y - 40.0)
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 4.0), Vector2(x + 2.6, y + 1.0), Vector2(x, y + 3.5), Vector2(x - 2.6, y + 1.0)]), Color(col, a * 2.2 * sin(cycle * PI)))
		"특성":
			for k in 16:
				var cycle := fposmod(time * 0.4 + float(k) * 0.137, 1.0)
				var x := rect.position.x + rect.size.x * fposmod(float(k) * 0.31, 1.0)
				var y := rect.end.y - 10.0 - cycle * rect.size.y * 0.8
				var sparkle := 1.2 + 2.2 * sin(cycle * PI)
				canvas.draw_line(Vector2(x - sparkle, y), Vector2(x + sparkle, y), Color(col, a * 3.0 * sin(cycle * PI)), 1.2, true)
				canvas.draw_line(Vector2(x, y - sparkle), Vector2(x, y + sparkle), Color(col, a * 3.0 * sin(cycle * PI)), 1.2, true)
		"체력":
			# Small green crosses rising like the 화염 embers (2026-10-22: the heartbeat line ran over the card's text).
			for k in 12:
				var cycle := fposmod(time * 0.3 + float(k) * 0.193, 1.0)
				var x := rect.position.x + rect.size.x * fposmod(float(k) * 0.41 + 0.05 * sin(time * 0.8 + float(k)), 1.0)
				var y := rect.end.y - 6.0 - cycle * rect.size.y * 0.8
				var arm := 3.2 * (1.0 - cycle) + 1.2
				var c := Color(col, a * 2.4 * sin(cycle * PI))
				canvas.draw_line(Vector2(x - arm, y), Vector2(x + arm, y), c, 1.6, true)
				canvas.draw_line(Vector2(x, y - arm), Vector2(x, y + arm), c, 1.6, true)
