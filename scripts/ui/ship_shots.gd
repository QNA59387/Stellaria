extends RefCounted
## Each ship's shot (user request 2026-10-22: colour, trail and shape per ship; the hitbox follows the drawn size, see ShipKits):
##   오리온   a cyan needle with a short three-step trail (the old look)
##   플레어   tongues of flame in a short cone (the Ember rework, 2026-10-23)
##   스플리터 a green diamond with two thin side trails (과충전: splitter_charged, bigger, white core, zigzag sparks; 레일건: splitter_rail)
##   타이탄   a heavy blue slug: a rounded capsule, bright core, short thick trail (요새 포격's shell: titan_shell)
##   스위프트 a thin yellow dart with a long fine streak
##   스펙터   a hack grenade: a dark round shell in a turning green code ring, its fuse light blinking faster as it slows
##   피어서   a violet lance whose light trail grows with its speed, a ring turning round its tip; it runs hotter with every wall it
##            has hit (violet, pink, white-pink: 다중 반사) and has a crimson core with 흡혈 창

const Visuals = preload("res://scripts/ui/visuals.gd")
## 피어서's lance after 0, 1 and 2+ walls (다중 반사): violet, pink, white-pink.
const LANCE_HEAT: Array[Color] = [Color(0.72, 0.45, 1.0), Color(1.0, 0.5, 0.85), Color(1.0, 0.82, 0.96)]

static func draw(canvas: CanvasItem, style: String, at: Vector2, velocity: Vector2, radius: float, time: float, glows: Array, shot: Dictionary = {}) -> void:
	var dir := velocity.normalized() if velocity.length_squared() > 0.001 else Vector2.RIGHT
	var side := dir.orthogonal()
	var r := maxf(radius, 3.0)
	match style:
		"flare":
			# A tongue of flame (2026-10-23, the Ember cone): it swells and fades as it flies, white-hot at the root, red at the edge.
			var grow := 1.0
			for k in 3:
				var back := at - dir * r * (0.5 + 0.9 * float(k)) + side * sin(time * 40.0 + float(k) * 2.1) * r * 0.25
				canvas.draw_circle(back, r * grow * (0.9 - 0.2 * float(k)), Color(1.0, 0.35 + 0.15 * float(k), 0.08, 0.45 - 0.12 * float(k)))
			canvas.draw_circle(at, r * 0.8, Color(1.0, 0.5, 0.12, 0.85))
			canvas.draw_circle(at + dir * r * 0.15, r * 0.45, Color(1.0, 0.88, 0.5, 0.95))
			glows.append([at, r * 2.6, Color(1.0, 0.45, 0.1, 0.35)])
		"splitter":
			for k in [-1.0, 1.0]:
				canvas.draw_line(at + side * r * 0.6 * k, at + side * r * 0.6 * k - dir * r * 6.0, Color(0.45, 1.0, 0.6, 0.5), 1.5, false)
			var diamond := PackedVector2Array([at + dir * r * 2.2, at + side * r, at - dir * r * 1.4, at - side * r])
			canvas.draw_colored_polygon(diamond, Color(0.35, 0.95, 0.55))
			canvas.draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(0.9, 1.0, 0.9), 1.2, false)
			glows.append([at, r * 3.0, Color(0.4, 1.0, 0.55, 0.3)])
		"titan":
			canvas.draw_line(at - dir * r * 1.0, at - dir * r * 3.6, Color(0.35, 0.6, 1.0, 0.45), r * 1.6, false)
			canvas.draw_line(at - dir * r * 0.6, at + dir * r * 0.6, Color(0.30, 0.55, 1.0), r * 2.0, false)
			canvas.draw_circle(at + dir * r * 0.6, r, Color(0.30, 0.55, 1.0))
			canvas.draw_circle(at - dir * r * 0.6, r, Color(0.30, 0.55, 1.0))
			canvas.draw_line(at - dir * r * 0.5, at + dir * r * 0.7, Color(0.85, 0.95, 1.0), r * 0.9, false)
			glows.append([at, r * 3.2, Color(0.35, 0.6, 1.0, 0.4)])
		"swift":
			canvas.draw_line(at - dir * r * 12.0, at, Color(1.0, 0.9, 0.35, 0.35), 1.2, false)
			canvas.draw_line(at - dir * r * 4.0, at + dir * r * 1.5, Color(1.0, 0.95, 0.6), r * 0.9, false)
			canvas.draw_colored_polygon(PackedVector2Array([at + dir * r * 2.6, at + side * r * 0.5, at - side * r * 0.5]), Color(1.0, 1.0, 0.85))
			glows.append([at, r * 2.6, Color(1.0, 0.85, 0.3, 0.3)])
		"piercer":
			var speed := velocity.length()
			var trail := clampf(speed / 1100.0, 0.1, 1.0)
			# Walls hit so far (bounced, not on the split pieces): longer trail, wider glow, hotter body.
			var heat := 0 if bool(shot.get("split", false)) else mini(2, int(shot.get("bounced", 0)))
			var body: Color = LANCE_HEAT[heat]
			var stretch := 1.0 + 0.35 * float(heat)
			canvas.draw_line(at, at - dir * r * (3.0 + 14.0 * trail) * stretch, Color(body.lerp(Color(0.75, 0.5, 1.0), 0.5), 0.45), r * 1.2, false)
			canvas.draw_line(at, at - dir * r * (2.0 + 8.0 * trail) * stretch, Color(0.95, 0.85, 1.0, 0.8), r * 0.5, false)
			var lance := PackedVector2Array([at + dir * r * 3.0, at + side * r * 0.6, at - dir * r * 1.5, at - side * r * 0.6])
			canvas.draw_colored_polygon(lance, body)
			canvas.draw_line(at - dir * r * 1.2, at + dir * r * 2.8, Color(0.86, 0.32, 0.62) if bool(shot.get("vamp", false)) else Color(1, 1, 1), 1.2, false)
			var spin := time * 14.0
			canvas.draw_arc(at + dir * r * 0.5, r * 1.3, spin, spin + 4.0, 12, Color(0.85, 0.7, 1.0, 0.8), 1.2, false)
			glows.append([at, r * (2.5 + 2.0 * trail) * (1.0 + 0.3 * float(heat)), Color(body, 0.35)])
		"splitter_charged":
			# 과충전 (2026-12-12): the green diamond 1.4x bigger (the radius carries it) with a white core, brighter side trails and two
			# tiny zigzag sparks flickering on its sides.
			for k in [-1.0, 1.0]:
				canvas.draw_line(at + side * r * 0.6 * k, at + side * r * 0.6 * k - dir * r * 6.5, Color(0.6, 1.0, 0.72, 0.8), 2.0, false)
			var charged := PackedVector2Array([at + dir * r * 2.2, at + side * r, at - dir * r * 1.4, at - side * r])
			canvas.draw_colored_polygon(charged, Color(0.45, 1.0, 0.62))
			canvas.draw_polyline(charged + PackedVector2Array([charged[0]]), Color(0.95, 1.0, 0.95), 1.4, false)
			canvas.draw_circle(at + dir * r * 0.3, r * 0.42, Color(1, 1, 1))
			var flick := 1.0 if fmod(time * 18.0, 2.0) < 1.0 else -1.0
			for k in [-1.0, 1.0]:
				var base: Vector2 = at + side * r * 1.35 * k
				canvas.draw_polyline(PackedVector2Array([base - dir * r * 0.8, base + side * r * 0.35 * k * flick - dir * r * 0.2,
					base + dir * r * 0.3, base + side * r * 0.35 * k * flick + dir * r * 0.8]), Color(0.85, 1.0, 0.9, 0.9), 1.0, false)
			glows.append([at, r * 3.4, Color(0.5, 1.0, 0.65, 0.42)])
		"splitter_rail":
			# 레일건 (2026-12-12): a long white-green bolt with a wide glow.
			canvas.draw_line(at - dir * r * 16.0, at + dir * r * 2.0, Color(0.45, 1.0, 0.6, 0.4), r * 1.9, false)
			canvas.draw_line(at - dir * r * 14.0, at + dir * r * 2.0, Color(0.92, 1.0, 0.94), r * 0.7, false)
			glows.append([at, r * 4.5, Color(0.4, 1.0, 0.55, 0.5)])
		"titan_shell":
			# 요새 포격 (2026-12-12): a heavy capsule slug with a white-hot core, a turning hexagonal rim and a short trail of three rings.
			for k in 3: canvas.draw_circle(at - dir * r * (1.6 + 1.3 * float(k)), r * (0.75 - 0.18 * float(k)), Color(0.24, 0.55, 1.0, 0.45 - 0.12 * float(k)))
			canvas.draw_line(at - dir * r * 0.5, at + dir * r * 0.5, Color(0.24, 0.55, 1.0), r * 1.6, false)
			canvas.draw_circle(at + dir * r * 0.5, r * 0.8, Color(0.24, 0.55, 1.0))
			canvas.draw_circle(at - dir * r * 0.5, r * 0.8, Color(0.24, 0.55, 1.0))
			canvas.draw_line(at - dir * r * 0.4, at + dir * r * 0.6, Color(0.95, 0.98, 1.0), r * 0.7, false)
			var turn := time * 6.0
			var rim := PackedVector2Array()
			for k in 7: rim.append(at + Vector2.from_angle(turn + float(k) * TAU / 6.0) * r * 1.45)
			canvas.draw_polyline(rim, Color(0.75, 0.88, 1.0, 0.85), 1.5, false)
			glows.append([at, 36.0, Color(0.35, 0.6, 1.0, 0.45)])
		"spectre":
			# A hack grenade (스펙터, 2026-12-13): a dark round shell in a turning ring of green code, a trail of bits, and a fuse light
			# that blinks faster as the shell slows to its stop.
			for k in 3: canvas.draw_rect(Rect2(at - dir * r * (1.5 + 0.8 * float(k)) - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.4, 1.0, 0.7, 0.55 - 0.16 * float(k)))
			canvas.draw_circle(at, r, Color(0.05, 0.14, 0.1, 0.95))
			var turn := time * 4.0
			for k in 6:
				var a0 := turn + float(k) * TAU / 6.0
				canvas.draw_arc(at, r, a0, a0 + TAU / 6.0 * 0.6, 4, Color(0.3, 1.0, 0.66), 2.0, true)
			var spent := clampf(float(shot.get("age", 0.0)) / maxf(0.01, float(shot.get("life_max", 1.0))), 0.0, 1.0)
			var blink := 0.5 + 0.5 * sin(time * (8.0 + 30.0 * spent))
			canvas.draw_circle(at, r * 0.42, Color(0.75, 0.4, 1.0).lerp(Color.WHITE, blink * 0.6))
			glows.append([at, r * 2.6, Color(0.3, 1.0, 0.6, 0.35 + 0.2 * blink)])
		"phantom":
			# A short electric blade (팬텀, 2026-12-12): a pale diamond edge with a white spine and a faint wake.
			canvas.draw_line(at - dir * r * 4.5, at - dir * r * 1.2, Color(0.55, 0.72, 1.0, 0.35), r * 1.1, false)
			canvas.draw_colored_polygon(PackedVector2Array([at + dir * r * 2.8, at + side * r * 0.8, at - dir * r * 1.4, at - side * r * 0.8]), Color(0.62, 0.78, 1.0, 0.92))
			canvas.draw_line(at - dir * r * 1.1, at + dir * r * 2.6, Color(1, 1, 1, 0.95), 1.4, false)
			glows.append([at, r * 2.8, Color(0.5, 0.7, 1.0, 0.35)])
		"oracle":
			# A turning four-pointed star with a faint trail (오라클, 2026-12-12).
			canvas.draw_line(at - dir * r * 7.0, at, Color(0.7, 0.85, 1.0, 0.35), r * 0.9, false)
			var star := PackedVector2Array()
			for k in 8: star.append(at + Vector2.from_angle(time * 9.0 + float(k) * TAU / 8.0) * r * (2.3 if k % 2 == 0 else 0.75))
			canvas.draw_colored_polygon(star, Color(1.0, 0.95, 0.72))
			canvas.draw_circle(at, r * 0.5, Color.WHITE)
			glows.append([at, r * 3.2, Color(0.75, 0.85, 1.0, 0.4)])
		_:
			Visuals.player_bullet(canvas, at, velocity, radius, time)
