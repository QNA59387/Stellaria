extends Control
## Full-screen bespoke visual atmosphere & decorations driven by the active (or previewed!) UI theme:
## - "snow" (+ christmas_eve): drifting snowflakes + festive curved string lights + snowy horizon hills + holiday ornaments
## - "aurora": layered wavy aurora borealis curtains + twinkling stars
## - "solar": upper solar corona glow + rising golden embers
## - "matrix": falling neon emerald digital code rain columns
## - "frost": rotating 6-point ice crystal snowflakes + glacial shimmer
## - "petals": wind-swept swaying two-tone sakura petals
## - "crimson": pulsing bloodmoon halo rings + rising crimson void shards
## - "royal": Art-Deco champagne gold corner filigree frames + diamond stardust

var atmosphere := ""
var is_holiday := false
var _particles: Array[Dictionary] = []
var _clock := 0.0

func _init() -> void:
	name = "ThemeAtmosphere"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func configure(theme_dict: Dictionary) -> void:
	atmosphere = String(theme_dict.get("atmosphere", ""))
	is_holiday = String(theme_dict.get("id", "")) == "christmas_eve"
	visible = atmosphere != ""
	_particles.clear()
	if not visible: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225 if is_holiday else hash(atmosphere)
	var count := 0
	match atmosphere:
		"snow": count = 78
		"petals": count = 48
		"solar": count = 52
		"matrix": count = 34
		"frost": count = 36
		"crimson": count = 44
		"royal": count = 46
		"aurora": count = 32
	for i in count:
		var vy := rng.randf_range(22.0, 62.0)
		var vx := rng.randf_range(-16.0, 16.0)
		if atmosphere in ["solar", "crimson"]:
			vy = rng.randf_range(-58.0, -20.0) # rising embers / void shards!
			vx = rng.randf_range(-14.0, 14.0)
		elif atmosphere == "matrix":
			vy = rng.randf_range(95.0, 210.0)
			vx = 0.0
		elif atmosphere == "petals":
			vy = rng.randf_range(26.0, 52.0)
			vx = rng.randf_range(16.0, 38.0)
		elif atmosphere == "royal" or atmosphere == "aurora":
			vy = rng.randf_range(-10.0, 10.0)
			vx = rng.randf_range(-8.0, 8.0)
		_particles.append({
			"x": rng.randf_range(0.0, 1280.0) if atmosphere != "matrix" else (float(i) * 38.0 + rng.randf_range(-6.0, 6.0)),
			"y": rng.randf_range(0.0, 720.0),
			"vy": vy,
			"vx": vx,
			"r": rng.randf_range(2.0, 5.2),
			"phase": rng.randf_range(0.0, TAU),
			"alpha": rng.randf_range(0.32, 0.88),
			"len": rng.randf_range(44.0, 120.0),
		})
	queue_redraw()

func _process(dt: float) -> void:
	if not visible: return
	_clock += dt
	for p: Dictionary in _particles:
		var sway := 0.0 if atmosphere == "matrix" else sin(_clock * 1.6 + float(p.phase)) * (18.0 if atmosphere == "petals" else 11.0)
		p.y = float(p.y) + float(p.vy) * dt
		p.x = float(p.x) + (float(p.vx) + sway) * dt
		if float(p.y) > 760.0:
			p.y = -40.0
			if atmosphere != "matrix": p.x = fposmod(float(p.x) + 1280.0, 1280.0)
		elif float(p.y) < -45.0:
			p.y = 740.0
		if float(p.x) < -20.0: p.x = 1295.0
		elif float(p.x) > 1298.0: p.x = -18.0
	queue_redraw()

func _draw() -> void:
	if not visible: return
	if atmosphere == "aurora":
		for i in 4:
			var pts := PackedVector2Array()
			var base_y := 86.0 + float(i) * 44.0
			for s in 25:
				var x := float(s) / 24.0 * size.x
				var y := base_y + sin(_clock * 0.85 + float(s) * 0.45 + float(i) * 1.4) * 22.0
				pts.append(Vector2(x, y))
			var col := Color(0.24, 0.98, 0.72, 0.14) if i % 2 == 0 else Color(0.68, 0.42, 1.0, 0.13)
			draw_polyline(pts, col, 28.0, true)
			draw_polyline(pts, Color(col.r, col.g, col.b, 0.28), 6.0, true)
		for p: Dictionary in _particles:
			var tw := 0.4 + 0.6 * sin(_clock * 2.8 + float(p.phase))
			draw_circle(Vector2(float(p.x), float(p.y)), float(p.r) * 0.6, Color(0.85, 1.0, 0.96, float(p.alpha) * tw))
		return

	if atmosphere == "solar":
		# Warm solar corona glow from top center
		var sun_c := Vector2(size.x * 0.5, 42.0)
		draw_circle(sun_c, 280.0, Color(1.0, 0.68, 0.18, 0.055))
		draw_circle(sun_c, 160.0, Color(1.0, 0.82, 0.35, 0.075))
		for ray in 10:
			var a := float(ray) * 0.31 + sin(_clock * 0.4 + float(ray)) * 0.06
			draw_line(sun_c, sun_c + Vector2.from_angle(a) * 520.0, Color(1.0, 0.76, 0.28, 0.045), 14.0, true)
		for p: Dictionary in _particles:
			var pos := Vector2(float(p.x), float(p.y))
			var r := float(p.r)
			var a := float(p.alpha) * (0.65 + 0.35 * sin(_clock * 4.0 + float(p.phase)))
			draw_circle(pos, r * 1.8, Color(1.0, 0.52, 0.12, a * 0.25))
			draw_circle(pos, r * 0.85, Color(1.0, 0.88, 0.45, a))
		return

	if atmosphere == "matrix":
		for p: Dictionary in _particles:
			var x := float(p.x)
			var y := float(p.y)
			var seg_l := float(p.len)
			var a := float(p.alpha)
			draw_line(Vector2(x, y - seg_l), Vector2(x, y), Color(0.18, 0.95, 0.58, a * 0.22), 2.2, true)
			draw_line(Vector2(x, y - seg_l * 0.4), Vector2(x, y), Color(0.32, 1.0, 0.68, a * 0.48), 2.4, true)
			draw_circle(Vector2(x, y), 2.6, Color(0.85, 1.0, 0.94, a * 0.9))
			for d in 3:
				draw_rect(Rect2(x - 1.5, y - float(d + 1) * 16.0, 3.0, 6.0), Color(0.30, 1.0, 0.66, a * (0.45 - float(d) * 0.12)))
		return

	if atmosphere == "crimson":
		# Pulsing bloodmoon rings behind center portal
		var center := Vector2(size.x * 0.5, size.y * 0.46)
		var pulse := 1.0 + 0.04 * sin(_clock * 1.8)
		draw_arc(center, 250.0 * pulse, 0.0, TAU, 64, Color(1.0, 0.22, 0.38, 0.14), 3.0, true)
		draw_arc(center, 310.0 / pulse, 0.0, TAU, 64, Color(1.0, 0.42, 0.24, 0.09), 2.0, true)
		for p: Dictionary in _particles:
			var pos := Vector2(float(p.x), float(p.y))
			var r := float(p.r)
			var a := float(p.alpha)
			var diamond := PackedVector2Array([
				pos + Vector2(0, -r * 1.6), pos + Vector2(r, 0),
				pos + Vector2(0, r * 1.6), pos + Vector2(-r, 0),
			])
			draw_colored_polygon(diamond, Color(1.0, 0.28, 0.45, a * 0.65))
		return

	if atmosphere == "royal":
		# Art-Deco champagne gold corner filigree brackets + diamond stardust
		var gc := Color(0.96, 0.80, 0.44, 0.45)
		var gc2 := Color(0.89, 0.70, 1.0, 0.25)
		for corner: Array in [[Vector2(14, 66), 1.0, 1.0], [Vector2(size.x - 14, 66), -1.0, 1.0], [Vector2(14, size.y - 86), 1.0, -1.0], [Vector2(size.x - 14, size.y - 86), -1.0, -1.0]]:
			var o: Vector2 = corner[0]
			var sx: float = corner[1]
			var sy: float = corner[2]
			draw_line(o, o + Vector2(52.0 * sx, 0.0), gc, 2.0, true)
			draw_line(o, o + Vector2(0.0, 42.0 * sy), gc, 2.0, true)
			draw_line(o + Vector2(8.0 * sx, 8.0 * sy), o + Vector2(30.0 * sx, 8.0 * sy), gc2, 1.5, true)
			draw_line(o + Vector2(8.0 * sx, 8.0 * sy), o + Vector2(8.0 * sx, 24.0 * sy), gc2, 1.5, true)
		for p: Dictionary in _particles:
			var pos := Vector2(float(p.x), float(p.y))
			var r := float(p.r) * 0.9
			var tw := 0.35 + 0.65 * absf(sin(_clock * 2.2 + float(p.phase)))
			var col := Color(0.98, 0.86, 0.54, float(p.alpha) * tw)
			draw_line(pos - Vector2(r * 1.4, 0), pos + Vector2(r * 1.4, 0), col, 1.3, true)
			draw_line(pos - Vector2(0, r * 1.4), pos + Vector2(0, r * 1.4), col, 1.3, true)
		return

	if atmosphere == "frost":
		# Rotating 6-point hexagonal ice crystals
		for p: Dictionary in _particles:
			var pos := Vector2(float(p.x), float(p.y))
			var r := float(p.r) * 1.6
			var a := float(p.alpha)
			var rot := _clock * 0.7 + float(p.phase)
			var col := Color(0.72, 0.94, 1.0, a * 0.72)
			for arm in 3:
				var d := Vector2.from_angle(rot + float(arm) * PI / 3.0) * r
				draw_line(pos - d, pos + d, col, 1.4, true)
			draw_circle(pos, r * 0.25, Color(1.0, 1.0, 1.0, a * 0.8))
		return

	if is_holiday:
		# Snowy bottom hills silhouette
		var hill := PackedVector2Array([Vector2(0, size.y), Vector2(0, size.y - 108)])
		for s in 21:
			var hx := float(s) / 20.0 * size.x
			var hy := size.y - 92.0 - sin(float(s) * 0.65) * 18.0 - cos(float(s) * 0.3) * 10.0
			hill.append(Vector2(hx, hy))
		hill.append(Vector2(size.x, size.y))
		draw_colored_polygon(hill, Color(0.86, 0.96, 1.0, 0.11))
		# Festive curved string light wire + glowing holiday bulbs along top bar!
		var wire := PackedVector2Array()
		var lights := [Color("ff5266"), Color("ffdf6b"), Color("52f497"), Color("7ce8ff")]
		for i in 23:
			var lx := 20.0 + float(i) * 56.0
			var ly := 59.0 + absf(sin(float(i) * 0.65)) * 10.0
			wire.append(Vector2(lx, ly))
		draw_polyline(wire, Color(0.25, 0.55, 0.40, 0.75), 2.2, true)
		for i in wire.size():
			var pt := wire[i]
			var c: Color = lights[i % lights.size()]
			var tw := 0.55 + 0.45 * sin(_clock * 3.4 + float(i) * 0.8)
			draw_circle(pt + Vector2(0, 4.0), 11.0, Color(c, 0.18 * tw))
			draw_circle(pt + Vector2(0, 4.0), 3.6, Color(c, 0.92 * tw))
			draw_circle(pt + Vector2(0, 3.5), 1.4, Color(1.0, 1.0, 1.0, 0.9 * tw))

	for p: Dictionary in _particles:
		var pos := Vector2(float(p.x), float(p.y))
		var r := float(p.r)
		var a := float(p.alpha)
		if atmosphere == "snow":
			draw_circle(pos, r * 1.4, Color(0.85, 0.95, 1.0, a * 0.22))
			draw_circle(pos, r, Color(0.96, 0.99, 1.0, a))
		elif atmosphere == "petals":
			var rot := _clock * 1.4 + float(p.phase)
			var f := Vector2.from_angle(rot)
			var side := Vector2(-f.y, f.x)
			var petal := PackedVector2Array([
				pos + f * r * 1.6,
				pos + side * r * 0.85,
				pos - f * r * 1.4,
				pos - side * r * 0.85,
			])
			draw_colored_polygon(petal, Color(1.0, 0.70, 0.86, a * 0.88))
			draw_circle(pos + f * r * 0.4, r * 0.45, Color(1.0, 0.90, 0.96, a * 0.7))
