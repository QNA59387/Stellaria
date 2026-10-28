extends RefCounted
## A death burst per meteor kind (user request 2026-10-22: each meteor bursts in its own character). `u` runs 0 -> 1 over the burst.
##   ordinary (0-2)     crystal shards scattering in the gem's colour, a thin ring
##   rush / chain (4,5) a streak shooting on along the heading, sparks peeling off it
##   shooters (6,7,8,22) barrel pieces flung out, an orange flash ring, smoke puffs
##   laser (9)          a column of violet light collapsing into the middle, a ring
##   black hole (15)    rings falling inward, then a white pop
##   void mine (16)     red pyramid shards flying out, a red shock ring
##   prism (17)         hexagon shards in rainbow tints, turning
##   pulse / wave (18,25) three expanding pulse rings
##   orbit (23)         its plates flung outward, spinning
##   comet (20)         a spray of blue sparks
##   hatching (21)      green splashes
##   amplifier (10)     golden rays
##   treasure (24)      gold coins tumbling out with glints
## Anything else: shards in its colour.

const NeonKinds = preload("res://scripts/ui/neon_kinds.gd")

static func draw(c: CanvasItem, kind: int, at: Vector2, r: float, u: float, seed_value: int, glows: Array) -> void:
	var fade := 1.0 - u
	var colour: Color = NeonKinds.colour_of(kind) if kind in NeonKinds.KINDS else [Color(0.55, 0.85, 1.0), Color(0.6, 0.75, 1.0), Color(0.75, 0.55, 1.0)][clampi(kind, 0, 2)]
	match kind:
		4, 5:
			var heading := Vector2.from_angle(float(seed_value % 360) * 0.0174533)
			c.draw_line(at, at + heading * r * (2.0 + 6.0 * u), Color(colour.lerp(Color.WHITE, 0.5), fade), 6.0 * fade + 1.0, false)
			for k in 8:
				var d := heading.rotated((float(k) - 3.5) * 0.25)
				var p := at + d * r * (1.0 + 4.0 * u)
				c.draw_line(p, p - d * 10.0 * fade, Color(colour, fade), 2.0, false)
			glows.append([at, r * 3.0, Color(colour, 0.4 * fade)])
		6, 7, 8, 22:
			c.draw_arc(at, r * (1.0 + 2.2 * u), 0.0, TAU, 40, Color(1.0, 0.6, 0.25, 0.8 * fade), 4.0 * fade + 1.0, false)
			for k in 5:
				var d := Vector2.from_angle(float(k) * 1.3 + float(seed_value))
				var p := at + d * r * (0.5 + 2.5 * u) + Vector2(0, 30.0 * u * u)
				var spin := u * 8.0 + float(k)
				var piece := PackedVector2Array([p + Vector2.from_angle(spin) * 7.0, p + Vector2.from_angle(spin + 0.4) * 7.0, p + Vector2.from_angle(spin + PI) * 7.0, p + Vector2.from_angle(spin + PI + 0.4) * 7.0])
				c.draw_colored_polygon(piece, Color(colour.darkened(0.3), fade))
			for k in 4:
				var p := at + Vector2.from_angle(float(k) * 1.7 + 0.4) * r * 0.9 * u - Vector2(0, 14.0 * u)
				c.draw_circle(p, r * 0.5 * (0.5 + u), Color(0.35, 0.33, 0.38, 0.35 * fade))
			glows.append([at, r * 2.8, Color(1.0, 0.55, 0.2, 0.5 * fade)])
		9:
			var height := r * 6.0 * fade
			c.draw_rect(Rect2(at - Vector2(r * 0.35 * fade, height), Vector2(r * 0.7 * fade, height * 2.0)), Color(colour.lerp(Color.WHITE, 0.4), 0.7 * fade))
			c.draw_arc(at, r * (0.8 + 2.0 * u), 0.0, TAU, 40, Color(colour, 0.8 * fade), 3.0, false)
			glows.append([at, r * 3.0, Color(colour, 0.5 * fade)])
		15:
			for k in 3:
				var ring := clampf(1.0 - u * 1.6 + float(k) * 0.2, 0.0, 1.0)
				c.draw_arc(at, r * (0.2 + 2.6 * ring), 0.0, TAU, 48, Color(1.0, 0.75, 0.45, 0.7 * (1.0 - ring) * fade), 3.0, false)
			if u > 0.55: c.draw_circle(at, r * 1.4 * (u - 0.55) / 0.45, Color(1, 1, 1, 0.8 * fade))
			glows.append([at, r * 3.0, Color(1.0, 0.7, 0.4, 0.5 * fade)])
		16:
			for k in 10:
				var d := Vector2.from_angle(float(k) * TAU / 10.0 + float(seed_value % 7))
				var p := at + d * r * (0.8 + 2.8 * u)
				var side := d.orthogonal() * 5.0 * fade
				c.draw_colored_polygon(PackedVector2Array([p + d * 12.0 * fade, p + side, p - side]), Color(0.95, 0.42, 0.44, fade))
			c.draw_arc(at, r * (1.0 + 3.0 * u), 0.0, TAU, 48, Color(1.0, 0.5, 0.5, 0.9 * fade), 5.0 * fade + 1.0, false)
			c.draw_circle(at, r * 0.6 * fade, Color(0.08, 0.0, 0.03, fade))
			glows.append([at, r * 3.5, Color(1.0, 0.15, 0.1, 0.5 * fade)])
		17:
			# At the last animation sample every vertex collapses to `p`; Godot
			# rejects that zero-area polygon and logs a triangulation error.
			if fade > 0.02:
				for k in 9:
					var d := Vector2.from_angle(float(k) * TAU / 9.0 + 0.3)
					var p := at + d * r * (0.6 + 2.4 * u)
					var hexagon := PackedVector2Array()
					for i in 6: hexagon.append(p + Vector2.from_angle(u * 6.0 + float(i) * TAU / 6.0) * 6.0 * fade)
					c.draw_colored_polygon(hexagon, Color.from_hsv(fposmod(float(k) / 9.0 + u * 0.3, 1.0), 0.5, 1.0, 0.85 * fade))
			glows.append([at, r * 3.0, Color(colour, 0.45 * fade)])
		18, 25:
			for k in 3:
				var ring := clampf(u * 1.4 - float(k) * 0.2, 0.0, 1.0)
				if ring > 0.0: c.draw_arc(at, r * (0.8 + 3.2 * ring), 0.0, TAU, 56, Color(colour, 0.85 * (1.0 - ring)), 4.0 * (1.0 - ring) + 1.0, false)
			glows.append([at, r * 3.0, Color(colour, 0.45 * fade)])
		23:
			for k in 3:
				var d := Vector2.from_angle(float(k) * TAU / 3.0 + u * 4.0)
				var p := at + d * r * (1.2 + 3.0 * u)
				c.draw_arc(p, r * 0.5, d.angle() - 1.2, d.angle() + 1.2, 12, Color(colour, fade), 5.0 * fade + 1.0, false)
			glows.append([at, r * 2.5, Color(colour, 0.4 * fade)])
		20:
			for k in 18:
				var d := Vector2.from_angle(float(k) * 0.35 + float(seed_value))
				var p := at + d * r * (0.5 + (2.0 + float(k % 4)) * u)
				c.draw_line(p, p - d * 8.0 * fade, Color(0.6, 0.85, 1.0, fade), 2.0, false)
			glows.append([at, r * 3.0, Color(0.35, 0.6, 1.0, 0.5 * fade)])
		21:
			for k in 7:
				var d := Vector2.from_angle(float(k) * 0.9 + float(seed_value))
				var p := at + d * r * (0.6 + 1.8 * u)
				c.draw_circle(p, r * 0.35 * fade + 1.0, Color(0.5, 1.0, 0.45, 0.8 * fade))
			glows.append([at, r * 2.4, Color(0.4, 1.0, 0.4, 0.4 * fade)])
		10:
			for k in 12:
				var d := Vector2.from_angle(float(k) * TAU / 12.0)
				c.draw_line(at + d * r * 0.6, at + d * r * (1.2 + 3.0 * u), Color(1.0, 0.85, 0.35, 0.8 * fade), 3.0 * fade + 1.0, false)
			glows.append([at, r * 3.0, Color(1.0, 0.8, 0.3, 0.5 * fade)])
		24:
			for k in 10:
				var d := Vector2.from_angle(float(k) * 0.63 + float(seed_value))
				var p := at + d * r * (0.5 + 2.4 * u) + Vector2(0, 40.0 * u * u)
				var squash := absf(sin(u * 12.0 + float(k)))
				c.draw_set_transform(p, 0.0, Vector2(maxf(0.15, squash), 1.0))
				c.draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.82, 0.25, fade))
				c.draw_set_transform(Vector2.ZERO)
			glows.append([at, r * 3.0, Color(1.0, 0.85, 0.3, 0.5 * fade)])
		_:
			for k in 9:
				var d := Vector2.from_angle(float(k) * TAU / 9.0 + float(seed_value % 11) * 0.3)
				var p := at + d * r * (0.5 + 2.2 * u)
				var spin := u * 6.0 + float(k)
				var shard := PackedVector2Array([p + Vector2.from_angle(spin) * 7.0 * fade, p + Vector2.from_angle(spin + 2.3) * 4.0 * fade, p + Vector2.from_angle(spin + 4.0) * 5.0 * fade])
				if fade > 0.05: c.draw_colored_polygon(shard, Color(colour.lerp(Color.WHITE, 0.3), fade))
			c.draw_arc(at, r * (0.8 + 1.6 * u), 0.0, TAU, 40, Color(colour, 0.6 * fade), 2.0, false)
			glows.append([at, r * 2.4, Color(colour, 0.4 * fade)])
