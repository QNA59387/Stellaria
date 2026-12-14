extends Control
## Lightweight full-screen atmospheric particles driven by the active UI theme:
## - "snow": gently drifting snowflakes (+ warm holiday twinkle dots along top edge for christmas_eve)
## - "petals": softly swaying sakura petals
## - "aurora": translucent aurora borealis light bands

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
	rng.seed = 20261225 if is_holiday else 20260401
	var count := 68 if atmosphere == "snow" else (42 if atmosphere == "petals" else 0)
	for i in count:
		_particles.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(0.0, 720.0),
			"vy": rng.randf_range(22.0, 62.0),
			"vx": rng.randf_range(-16.0, 16.0),
			"r": rng.randf_range(1.8, 4.6),
			"phase": rng.randf_range(0.0, TAU),
			"alpha": rng.randf_range(0.35, 0.88),
		})
	queue_redraw()

func _process(dt: float) -> void:
	if not visible: return
	_clock += dt
	for p: Dictionary in _particles:
		p.y = float(p.y) + float(p.vy) * dt
		p.x = float(p.x) + (float(p.vx) + sin(_clock * 1.6 + float(p.phase)) * 14.0) * dt
		if float(p.y) > 730.0:
			p.y = -10.0
			p.x = fposmod(float(p.x) + 1280.0, 1280.0)
		elif float(p.x) < -12.0: p.x = 1290.0
		elif float(p.x) > 1292.0: p.x = -10.0
	queue_redraw()

func _draw() -> void:
	if not visible: return
	if atmosphere == "aurora":
		for i in 3:
			var y := 70.0 + float(i) * 48.0 + sin(_clock * 0.7 + float(i)) * 16.0
			var col := Color(0.28, 0.96, 0.72, 0.06) if i % 2 == 0 else Color(0.66, 0.42, 1.0, 0.06)
			draw_rect(Rect2(0.0, y, size.x, 54.0), col)
		return
	if is_holiday:
		# Subtle festive string lights along the top bar edge
		var lights := [Color("ff5266"), Color("ffdf6b"), Color("52f497"), Color("7ce8ff")]
		for i in 22:
			var lx := 28.0 + float(i) * 58.0
			var ly := 58.0 + sin(float(i) * 0.9) * 3.0
			var c: Color = lights[i % lights.size()]
			var tw := 0.55 + 0.45 * sin(_clock * 3.4 + float(i) * 0.8)
			draw_circle(Vector2(lx, ly), 7.5, Color(c, 0.16 * tw))
			draw_circle(Vector2(lx, ly), 2.8, Color(c, 0.85 * tw))
	for p: Dictionary in _particles:
		var pos := Vector2(float(p.x), float(p.y))
		var r := float(p.r)
		var a := float(p.alpha)
		if atmosphere == "snow":
			draw_circle(pos, r * 1.4, Color(0.85, 0.95, 1.0, a * 0.22))
			draw_circle(pos, r, Color(0.96, 0.99, 1.0, a))
		elif atmosphere == "petals":
			draw_circle(pos, r * 1.2, Color(1.0, 0.68, 0.84, a * 0.85))
			draw_circle(pos + Vector2(r * 0.5, -r * 0.3), r * 0.7, Color(1.0, 0.86, 0.94, a * 0.7))
