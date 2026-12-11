extends ProgressBar
const TriBatch = preload("res://scripts/ui/tri_batch.gd")
## The boss's health bar (user requests 2026-10-16): not a plain bar but an ornate, imposing frame in the manner of the big boss-bar packs:
##  a long steel groove, a centrepiece (crystal gem / horned eye / blades) that overlaps it, spikes or wings running out to both ends,
##  glow that breathes, the boss name over the groove and the phase beside it;
##  - the health runs inside the groove with a bright upper edge and a slow shimmer; the part just lost stays WHITE (`ghost_value`) and
##    collapses when the hits stop; a hit also flashes the end of the fill;
##  - a diamond and a tick at every phase threshold (lit once passed);
##  - when the bar appears it opens from the middle.
## It stays a ProgressBar (value / max_value) so the rest of the HUD code keeps working; only the drawing is its own.

var boss_name := ""
var epithet := ""
var phase := 1
var phases := 1
var accent := Color("ff8f5f")
## "crusher" (crystal shards and a gem), "eye" (horns, wings and an eye in a socket) or "rush" (blades); chosen by the run from the boss kind.
var style := "crusher"
var ghost_value := 0.0
var _recent_damage := 0.0
var _damage_window := 0.0
const DAMAGE_WINDOW := 0.3
var marks: Array = [] # health fractions of the phase thresholds (descending)
## Boss redesign v2 (BOSS_DESIGN.md section 7): the bar changes with every phase. `bar_index` / `bars`
## for the final boss's two bars, `transform` 0..1 while it transforms (the bar breaks and a new one
## rises), `crystals` living healing crystals during its last stand (-1: none), `heal_flash` 0..1.
var bar_index := 1
var bars := 1
var transform := 0.0
var crystals := -1
var heal_flash := 0.0
## Fraction of the maximum taken away by 절대 균열 (shown as a corrupted end of the groove).
var cut := 0.0
var _last_cut := 0.0
var _last_value := -1.0
## A phase change sweeps light across the bar for PHASE_BURST seconds (user request 2026-10-20).
var _last_phase := 1
var _burst := 0.0
const PHASE_BURST := 1.4
var _flash := 0.0
var _tremble := 0.0
## The health the boss had before 절대 균열 cut it (0: no cut); the bar is measured against it so the cut part and the lost part add up.
var origin := 0.0
var _intro := 0.0
const NAME_FONT = preload("res://assets/fonts/BlackHanSans-Regular.ttf")
const NUMBER_FONT = preload("res://assets/fonts/Orbitron-Bold.ttf")
const EnemyBars = preload("res://scripts/ui/enemy_bars.gd")
var _font: Font

func _init() -> void:
	show_percentage = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style_name: String in ["background", "fill"]:
		add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	visibility_changed.connect(func() -> void:
		if visible: _intro = 0.0
		_last_value = -1.0
		_last_cut = cut
		_recent_damage = 0.0
		_damage_window = 0.0)

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_intro = minf(1.4, _intro + dt)
	_damage_window = maxf(0.0, _damage_window - dt)
	if _damage_window <= 0.0: _recent_damage = 0.0
	if _last_value >= 0.0 and value < _last_value - 0.01:
		_flash = 1.0
		_recent_damage += _last_value - value
		if _damage_window <= 0.0: _damage_window = DAMAGE_WINDOW
	if _last_value >= 0.0 and _last_value - value >= max_value * 0.01: _tremble = 1.0 # a big hit shakes the bar a little
	_tremble = maxf(0.0, _tremble - dt * 4.0)
	# Health cut by 절대 균열 shows as the violet stretch, not as the white "just lost" ghost (2026-12-11 user).
	if cut > _last_cut + 0.0001 and origin > 0.0: _recent_damage = maxf(0.0, _recent_damage - (cut - _last_cut) * origin)
	_last_cut = cut
	_last_value = value
	_flash = maxf(0.0, _flash - dt * 3.2)
	if phase > _last_phase: _burst = PHASE_BURST
	_last_phase = phase
	_burst = maxf(0.0, _burst - dt)
	ghost_value = value + _recent_damage
	queue_redraw()

## 절대 균열's cut of the maximum: violet with drifting stripes and a magenta seam, as on the meteors' bars (EnemyBars.corrupted).
func _corrupted(rect: Rect2, time: float) -> void:
	if rect.size.x < 1.0: return
	var pulse := 0.5 + 0.5 * sin(time * 4.0)
	_b_rect(rect, Color(0.30, 0.06, 0.40, 0.97))
	_b_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.5)), Color(0.46, 0.12, 0.62, 0.9))
	var step := 7.0
	var x := rect.position.x - rect.size.y + fposmod(time * 14.0, step) - step
	while x < rect.end.x:
		var a := Vector2(maxf(rect.position.x, x), rect.end.y - (maxf(rect.position.x, x) - x))
		var b := Vector2(minf(rect.end.x, x + rect.size.y), rect.end.y - (minf(rect.end.x, x + rect.size.y) - x))
		if b.x > a.x: _b_line(a, b, Color(0.85, 0.35, 1.0, 0.55 + 0.25 * pulse), 1.6)
		x += step
	_b_line(rect.position, Vector2(rect.position.x, rect.end.y), Color(1.0, 0.4, 0.95, 0.95), 2.0)

func _poly(points: PackedVector2Array, fill: Color, edge: Color, edge_width: float = 1.5) -> void:
	if Geometry2D.triangulate_polygon(points).is_empty(): return
	_b_polygon(points, fill)
	var loop := PackedVector2Array(points)
	loop.append(points[0])
	_b_polyline(loop, edge, edge_width, false)

## A tapering blade from `base` along `dir` (unit), `length` long and `width` wide at the base, bent sideways by `curl`.
func _blade(base: Vector2, dir: Vector2, length: float, width: float, curl: float, fill: Color, edge: Color) -> void:
	var side := dir.orthogonal()
	var mid := base + dir * length * 0.55 + side * curl * 0.5
	var tip := base + dir * length + side * curl
	_poly(PackedVector2Array([base + side * width * 0.5, mid + side * width * 0.28, tip, mid - side * width * 0.28, base - side * width * 0.5]), fill, edge, 1.2)

func _glow_disc(at: Vector2, radius: float, colour: Color) -> void:
	for k in 3: _b_circle(at, radius * (1.0 - float(k) * 0.28), Color(colour, colour.a * 0.36)) # three soft discs (six until 2026-10-30, perf)

## The ornaments: behind the groove (wings, shards, horns) with `front` false, the centrepiece over it with `front` true.
func _ornaments(cx: float, cy: float, half: float, time: float, front: bool) -> void:
	var pulse := 0.5 + 0.5 * sin(time * 2.2)
	var dark := accent.darkened(0.72)
	var mid := accent.darkened(0.35)
	var bright := accent.lightened(0.35)
	var centre := Vector2(cx, cy)
	match style:
		"eye":
			if not front:
				# Bat-like wings at both ends (a fan of ribs with a membrane between them) and two horns curving up from the middle.
				for side: float in [-1.0, 1.0]:
					var root := Vector2(cx + side * (half - 44.0), cy)
					var tips: Array[Vector2] = []
					for k in 6:
						var ang := (-62.0 + float(k) * 24.0) * PI / 180.0
						var dir := Vector2(side * cos(ang), sin(ang))
						tips.append(root + dir * (54.0 + 18.0 * sin(float(k) * 1.3)) + Vector2(side * 22.0, 0.0))
					var membrane := PackedVector2Array([root])
					for tip in tips: membrane.append(tip)
					_poly(membrane, Color(mid, 0.78), Color(bright, 0.9), 1.4)
					for tip in tips:
						_b_line(root, tip, Color(dark, 0.95), 3.0, false)
						_b_line(root, tip, Color(bright, 0.8), 1.0, false)
						_blade(tip, (tip - root).normalized(), 12.0, 7.0, 0.0, Color(0.94, 0.90, 0.96), Color(0.2, 0.1, 0.2))
				for side: float in [-1.0, 1.0]:
					var inner := PackedVector2Array()
					var outer := PackedVector2Array()
					for k in 15:
						var t := float(k) / 14.0
						var c0 := Vector2(cx + side * 30.0, cy - 8.0)
						var c1 := Vector2(cx + side * 70.0, cy - 54.0)
						var c2 := Vector2(cx + side * 104.0, cy - 40.0)
						var pt := c0.lerp(c1, t).lerp(c1.lerp(c2, t), t)
						var tangent := (c1.lerp(c2, t) - c0.lerp(c1, t)).normalized()
						inner.append(pt + tangent.orthogonal() * 7.0 * (1.0 - t))
						outer.append(pt - tangent.orthogonal() * 7.0 * (1.0 - t))
					outer.reverse()
					inner.append_array(outer)
					_poly(inner, Color(0.10, 0.06, 0.12), Color(bright, 0.85), 1.5)
			else:
				# The socket and the eye.
				_glow_disc(centre, 46.0 + 5.0 * pulse, Color(accent, 0.55))
				_b_circle(centre, 27.0, Color(0.05, 0.02, 0.07))
				_b_arc(centre, 27.0, 0.0, TAU, 40, Color(bright, 0.95), 3.0, false)
				_b_arc(centre, 21.0, 0.0, TAU, 36, Color(accent, 0.6), 1.5, false)
				for k in 8:
					var a := float(k) * TAU / 8.0 + PI / 8.0
					_blade(centre + Vector2.from_angle(a) * 27.0, Vector2.from_angle(a), 9.0, 6.0, 0.0, Color(0.92, 0.88, 0.94), Color(0.2, 0.1, 0.2))
				var lens := PackedVector2Array()
				for k in 21:
					var t := -1.0 + 2.0 * float(k) / 20.0
					lens.append(Vector2(cx + 19.0 * t, cy - 11.0 * (1.0 - t * t)))
				for k in range(20, -1, -1):
					var t := -1.0 + 2.0 * float(k) / 20.0
					lens.append(Vector2(cx + 19.0 * t, cy + 11.0 * (1.0 - t * t)))
				for tri in 41:
					if tri == 20: continue
					_b_polygon_colours(PackedVector2Array([centre, lens[tri], lens[tri + 1]]), PackedColorArray([Color(1.0, 0.96, 0.9), Color(0.7, 0.0, 0.1), Color(0.7, 0.0, 0.1)]))
				_b_rect(Rect2(cx - 1.6, cy - 9.0, 3.2, 18.0), Color(0.03, 0.0, 0.05))
				_b_circle(Vector2(cx - 5.0, cy - 3.0), 1.8, Color(1, 1, 1, 0.9))
		"rush":
			if not front:
				for side: float in [-1.0, 1.0]:
					var root := Vector2(cx + side * (half - 44.0), cy)
					for k in 3:
						_blade(root, Vector2(side, (float(k) - 1.0) * 0.32).normalized(), 46.0 - 8.0 * absf(float(k) - 1.0), 12.0, 0.0, Color(mid, 0.95), Color(bright, 0.95))
			else:
				_glow_disc(centre, 30.0 + 4.0 * pulse, Color(accent, 0.45))
				_poly(PackedVector2Array([Vector2(cx - 20, cy), Vector2(cx - 8, cy - 14), Vector2(cx + 22, cy), Vector2(cx - 8, cy + 14)]), Color(0.08, 0.02, 0.08), Color(bright, 0.95), 2.0)
				_poly(PackedVector2Array([Vector2(cx - 8, cy), Vector2(cx, cy - 7), Vector2(cx + 12, cy), Vector2(cx, cy + 7)]), Color(accent, 0.9), Color(1, 1, 1, 0.8), 1.0)
		_:
			if not front:
				# Crystal shards standing out of the groove, tall in the middle and shorter toward the ends, with a cluster at each end.
				for side: float in [-1.0, 1.0]:
					for k in 7:
						var x := cx + side * (46.0 + float(k) * (half - 70.0) / 7.0)
						var h := 30.0 - float(k) * 2.6 + 4.0 * sin(float(k) * 2.3)
						var lean := side * (3.0 + float(k) * 0.4)
						_blade(Vector2(x, cy - 6.0), Vector2(lean * 0.12, -1.0).normalized(), h, 11.0, lean, Color(mid, 0.96), Color(bright, 0.95))
						_blade(Vector2(x, cy + 6.0), Vector2(lean * 0.10, 1.0).normalized(), h * 0.55, 8.0, lean * 0.5, Color(dark, 0.96), Color(accent, 0.7))
					var root := Vector2(cx + side * (half - 44.0), cy)
					for k in 3:
						_blade(root, Vector2(side * cos(float(k - 1) * 0.55), sin(float(k - 1) * 0.55)).normalized(), 44.0 - 10.0 * absf(float(k - 1)), 15.0, 0.0, Color(mid, 0.98), Color(bright, 0.95))
			else:
				_glow_disc(centre, 44.0 + 5.0 * pulse, Color(accent, 0.55))
				var gem := PackedVector2Array()
				var facets := PackedVector2Array()
				for k in 6:
					gem.append(centre + Vector2.from_angle(float(k) * TAU / 6.0 + PI / 6.0) * 26.0)
					facets.append(centre + Vector2.from_angle(float(k) * TAU / 6.0 + PI / 6.0) * 16.0)
				_poly(gem, Color(dark, 0.98), Color(bright, 0.95), 2.4)
				_poly(facets, Color(accent, 0.9), Color(1, 1, 1, 0.8), 1.2)
				for k in 6: _b_line(gem[k], facets[k], Color(bright, 0.8), 1.2, false)
				_b_circle(centre, 5.0 + 1.5 * pulse, Color(1.0, 0.97, 0.95))

func _draw() -> void:
	_draw_bar()
	_flush()

func _draw_bar() -> void:
	if _font == null: _font = get_theme_default_font()
	var open := 1.0 - pow(1.0 - clampf(_intro / 0.9, 0.0, 1.0), 3.0)
	var half := size.x * 0.5 * open
	var cx := size.x * 0.5
	var cy := 46.0
	var time := Time.get_ticks_msec() * 0.001
	if half < 40.0: return
	if _tremble > 0.0: draw_set_transform(Vector2(sin(time * 90.0), cos(time * 77.0)) * 3.0 * _tremble)
	var groove := Rect2(cx - half + 56.0, cy - 8.0, (half - 56.0) * 2.0, 16.0)
	var steel := Rect2(groove.position.x - 7.0, groove.position.y - 6.0, groove.size.x + 14.0, groove.size.y + 12.0)
	_aura(steel, cx, cy, time)
	_ornaments(cx, cy, half, time, false)
	# The steel frame and the groove.
	_b_rect(steel, Color(0.06, 0.05, 0.09, 0.96))
	_b_rect(steel, Color(accent.lightened(0.25), 0.95), false, 2.0)
	_b_line(steel.position + Vector2(0, 2.5), steel.position + Vector2(steel.size.x, 2.5), Color(1, 1, 1, 0.18), 1.0)
	_b_rect(groove, Color(0.03, 0.0, 0.02, 0.97))
	if open < 0.98: return
	var whole := origin if origin > max_value else max_value
	var fraction := clampf(value / maxf(1.0, whole), 0.0, 1.0)
	# On arrival the health fills the groove from empty to full (design section 7).
	fraction = minf(fraction, clampf((_intro - 0.9) / 0.5, 0.0, 1.0))
	var ghost := clampf(ghost_value / maxf(1.0, whole), 0.0, 1.0)
	var live_width := groove.size.x * (1.0 - clampf(cut, 0.0, 0.95))
	var full_width := groove.size.x if whole > max_value else live_width
	if ghost > fraction:
		# Pure white (2026-10-24): drawn with the bar's tint undone.
		_b_rect(Rect2(groove.position.x + full_width * fraction, groove.position.y, full_width * (ghost - fraction), groove.size.y), Color(1, 1, 1, 0.95))
	# Drawn with the bar's own batched shapes: EnemyBars.corrupted drew straight away and the groove, sent later in the batch, covered it
	# (the cut showed black on bosses, 2026-12-11 user).
	if cut > 0.0: _corrupted(Rect2(groove.position + Vector2(live_width, 0), Vector2(groove.size.x - live_width, groove.size.y)), time)
	var fill := Rect2(groove.position, Vector2(full_width * fraction, groove.size.y))
	if fill.size.x > 0.5:
		var hot := accent.lerp(Color(1.0, 0.15, 0.15), clampf((0.35 - fraction) / 0.35, 0.0, 1.0))
		_b_rect(fill, hot.darkened(0.35))
		_b_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.55)), hot)
		_b_rect(Rect2(fill.position, Vector2(fill.size.x, 2.0)), Color(1, 1, 1, 0.55))
		var shimmer := fposmod(time * 0.35, 1.4) - 0.2
		var shine_x := fill.position.x + fill.size.x * shimmer
		if shine_x > fill.position.x and shine_x < fill.end.x:
			_b_rect(Rect2(shine_x - 16.0, fill.position.y, 32.0, fill.size.y), Color(1, 1, 1, 0.16))
		if _flash > 0.0:
			_b_rect(Rect2(fill.end.x - 6.0 - 26.0 * _flash, fill.position.y - 1.0, 6.0 + 26.0 * _flash, fill.size.y + 2.0), Color(1, 1, 1, 0.75 * _flash))
		_energy(fill, hot, time)
	if heal_flash > 0.0 and fill.size.x > 0.5: _b_rect(fill, Color(0.35, 1.0, 0.55, 0.65 * heal_flash))
	# Segment ticks every tenth (every twentieth from the final boss's second phase).
	var segments := 20 if style == "eye" and phase >= 2 else 10
	for k in range(1, segments):
		var tick_x := groove.position.x + groove.size.x * float(k) / float(segments)
		_b_line(Vector2(tick_x, groove.position.y + 11.0), Vector2(tick_x, groove.end.y), Color(0, 0, 0, 0.45), 1.0)
	# Phase marks.
	for i in marks.size():
		var mark_x := groove.position.x + groove.size.x * float(marks[i])
		var passed := fraction <= float(marks[i]) + 0.0001
		var col := Color(1, 1, 1, 0.95) if not passed else Color(accent.lightened(0.4), 0.9)
		_b_line(Vector2(mark_x, groove.position.y - 4.0), Vector2(mark_x, groove.end.y + 4.0), col, 2.0)
		var diamond := PackedVector2Array([Vector2(mark_x, groove.position.y - 12.0), Vector2(mark_x + 5.0, groove.position.y - 7.0), Vector2(mark_x, groove.position.y - 2.0), Vector2(mark_x - 5.0, groove.position.y - 7.0)])
		_b_polygon(diamond, col)
	_ornaments(cx, cy, half, time, true)
	_stage(groove, steel, cx, cy, half, time)
	_phase_sweep(groove, steel, cx, cy)
	# Name, phase and numbers.
	var name_y := groove.position.y - 14.0
	if boss_name != "":
		# The final boss's title changes on its second bar (design section 7).
		var title := boss_name + (" · 각성" if style == "eye" and bar_index >= 2 else "")
		_flush(); draw_string_outline(NAME_FONT, Vector2(groove.position.x + 40.0, name_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.9))
		draw_string(NAME_FONT, Vector2(groove.position.x + 40.0, name_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.96, 0.9))
	if phases > 1:
		var phase_text := "PHASE %s" % ["I", "II", "III", "IV"][clampi(phase - 1, 0, 3)]
		draw_string(_font, Vector2(groove.end.x - 40.0 - 130.0, name_y), phase_text, HORIZONTAL_ALIGNMENT_RIGHT, 130, 14, Color(accent.lightened(0.5), 0.95))
	# Numbers in Orbitron with a comma every three digits (user request 2026-10-20).
	var numbers := "%s / %s" % [grouped(ceili(value)), grouped(int(max_value))]
	var at := Vector2(groove.end.x - 190.0, groove.end.y + 21.0)
	_flush(); draw_string_outline(NUMBER_FONT, at, numbers, HORIZONTAL_ALIGNMENT_RIGHT, 184, 13, 4, Color(0, 0, 0, 0.85))
	draw_string(NUMBER_FONT, at, numbers, HORIZONTAL_ALIGNMENT_RIGHT, 184, 13, Color(1, 0.95, 0.92, 0.95))

## 15000 -> "15,000".
static func grouped(number: int) -> String:
	var digits := str(absi(number))
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0: out += ","
		out += digits[i]
	return ("-" if number < 0 else "") + out

## What changes with the phase (design section 7), drawn over the frame.
func _stage(groove: Rect2, steel: Rect2, cx: float, cy: float, half: float, time: float) -> void:
	var pulse := 0.5 + 0.5 * sin(time * 5.0)
	if style == "crusher" and phase >= 2:
		# Mid boss phase 2: a cracked groove, flames along the top and a pulsing border.
		_b_rect(steel.grow(2.0 + 2.0 * pulse), Color(1.0, 0.45, 0.15, 0.35 + 0.35 * pulse), false, 2.0)
		for k in 6:
			var x := groove.position.x + groove.size.x * (0.1 + 0.16 * float(k))
			var crack := PackedVector2Array([Vector2(x, groove.position.y), Vector2(x + 6.0, groove.position.y + 6.0), Vector2(x - 2.0, groove.position.y + 10.0), Vector2(x + 5.0, groove.end.y)])
			_b_polyline(crack, Color(1.0, 0.8, 0.5, 0.8), 1.2)
		for k in 14:
			var x := steel.position.x + steel.size.x * (float(k) + 0.5) / 14.0
			var flick := 0.6 + 0.4 * sin(time * 13.0 + float(k) * 2.3)
			_b_polygon(PackedVector2Array([Vector2(x - 5.0, steel.position.y), Vector2(x, steel.position.y - 12.0 * flick), Vector2(x + 5.0, steel.position.y)]), Color(1.0, 0.55 + 0.3 * flick, 0.15, 0.85))
	if style == "eye":
		if phase >= 2:
			# Final phase 2: the eye socket lights red; wider wings.
			_glow_disc(Vector2(cx, cy), 30.0 + 4.0 * pulse, Color(1.0, 0.1, 0.15, 0.45))
			for side in [-1.0, 1.0]:
				for k in 3:
					var base := Vector2(cx + side * (half - 30.0 - 22.0 * float(k)), cy)
					_blade(base, Vector2(side, -0.35 - 0.2 * float(k)).normalized(), 34.0 - 6.0 * float(k), 6.0, 0.3 * side, Color(accent.darkened(0.3), 0.9), accent.lightened(0.3))
		if bar_index >= 2:
			# Final phase 3: a violet and gold crown of spikes round the frame.
			for k in 17:
				var x := steel.position.x + steel.size.x * float(k) / 16.0
				var tall := 14.0 if k % 2 == 0 else 8.0
				_b_polygon(PackedVector2Array([Vector2(x - 5.0, steel.position.y), Vector2(x, steel.position.y - tall), Vector2(x + 5.0, steel.position.y)]), Color(0.62, 0.35, 1.0, 0.95) if k % 2 == 0 else Color(1.0, 0.8, 0.35, 0.95))
			_b_rect(steel, Color(1.0, 0.8, 0.35, 0.8), false, 1.5)
		if phase >= 4 or bar_index >= 2:
			# The evolved bar: the frame splits and red lightning runs along it.
			for k in 3:
				var start := steel.position.x + steel.size.x * fposmod(time * 0.6 + float(k) / 3.0, 1.0)
				var bolt := PackedVector2Array()
				for j in 8: bolt.append(Vector2(start + float(j) * 9.0, steel.position.y + (steel.size.y if j % 2 == 0 else 0.0) * (0.3 + 0.4 * sin(time * 30.0 + float(j)))))
				_b_polyline(bolt, Color(1.0, 0.2, 0.25, 0.9), 2.0)
			_b_line(Vector2(cx - 40.0, steel.position.y), Vector2(cx - 30.0, steel.end.y), Color(1, 0.3, 0.3, 0.9), 2.0)
			_b_line(Vector2(cx + 60.0, steel.position.y), Vector2(cx + 52.0, steel.end.y), Color(1, 0.3, 0.3, 0.9), 2.0)
		if bar_index >= 2:
			# The evolved bar (2026-10-21): flames along both long edges, sparks rising off the top and a
			# double gold frame, so the second form's bar is unmistakably greater.
			for edge_y: float in [steel.position.y, steel.end.y]:
				var up := -1.0 if edge_y == steel.position.y else 1.0
				for k in 40:
					var x := steel.position.x + steel.size.x * (float(k) + 0.5) / 40.0
					var flick := 0.5 + 0.5 * sin(time * 11.0 + float(k) * 1.9)
					var tall := (10.0 + 10.0 * flick) * (1.0 if up < 0.0 else 0.6)
					_b_polygon(PackedVector2Array([Vector2(x - 6.0, edge_y), Vector2(x, edge_y + up * tall), Vector2(x + 6.0, edge_y)]), Color(1.0, 0.3 + 0.4 * flick, 0.2, 0.85))
			for k in 18:
				var rise := fposmod(time * 0.9 + float(k) * 0.055, 1.0)
				var x := steel.position.x + steel.size.x * fposmod(float(k) * 0.618, 1.0)
				_b_circle(Vector2(x, steel.position.y - 6.0 - rise * 30.0), 2.0 * (1.0 - rise) + 0.5, Color(1.0, 0.8, 0.4, 1.0 - rise))
			_b_rect(steel.grow(5.0), Color(1.0, 0.82, 0.4, 0.9), false, 2.0)
			_b_rect(steel.grow(9.0), Color(1.0, 0.3, 0.35, 0.6 + 0.3 * pulse), false, 1.5)
		if bars > 1:
			# Which bar this is: two pips under the left end.
			for k in bars:
				var at := Vector2(groove.position.x + 10.0 + 14.0 * float(k), groove.end.y + 14.0)
				_b_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)]), Color(accent.lightened(0.3), 1.0) if k < bar_index else Color(0.2, 0.15, 0.25, 0.9))
	if transform > 0.0:
		# The transformation: the old bar breaks into pieces; the new one rises from below.
		for k in 16:
			var x := groove.position.x + groove.size.x * (float(k) + 0.5) / 16.0
			var fall := transform * transform * (60.0 + 20.0 * float(k % 4))
			_b_rect(Rect2(Vector2(x - 12.0, groove.position.y + fall), Vector2(20.0, 8.0)).grow(-1.0), Color(accent, 1.0 - transform))
		_b_rect(Rect2(groove.position + Vector2(0, 40.0 * (1.0 - transform)), groove.size), Color(accent.lightened(0.3), 0.6 * transform), false, 2.0)
	if crystals >= 0:
		# The last stand: five crystal sockets under the bar, lit while their crystal lives.
		for k in 5:
			var at := Vector2(cx - 60.0 + 30.0 * float(k), groove.end.y + 18.0)
			var lit := k < crystals
			_b_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(6, 0), at + Vector2(0, 8), at + Vector2(-6, 0)]), Color(0.35, 1.0, 0.6, 0.95) if lit else Color(0.12, 0.2, 0.15, 0.9))
			if lit: _glow_disc(at, 12.0, Color(0.35, 1.0, 0.6, 0.35))

## How grand the bar is: 1 for the first phase, up to 4 (the final boss's last phase).
func _tier() -> int:
	if style == "eye" and bar_index >= 2: return 4 # the evolved final boss: the grandest bar
	return clampi(phase + (1 if style == "crusher" and phase >= 2 else 0), 1, 4)

## Colour of the bar's light by tier: the boss accent, hot red, violet-gold, white-hot crimson.
func _tier_colour() -> Color:
	match _tier():
		2: return accent.lerp(Color(1.0, 0.25, 0.2), 0.6)
		3: return Color(0.78, 0.45, 1.0).lerp(Color(1.0, 0.8, 0.35), 0.35)
		4: return Color(1.0, 0.3, 0.35)
	return accent

## Behind the frame: a halo that grows and breathes faster with every phase, and from the second
## phase on, beams of light fanning out behind the centrepiece.
func _aura(steel: Rect2, cx: float, cy: float, time: float) -> void:
	var tier := _tier()
	var light := _tier_colour()
	var beat := 0.5 + 0.5 * sin(time * (2.0 + 1.5 * float(tier)))
	for k in 3 + tier:
		var grow := 3.0 + float(k) * (2.5 + float(tier))
		_b_rect(steel.grow(grow), Color(light, (0.10 + 0.05 * float(tier)) * (1.0 - float(k) / float(3 + tier)) * (0.6 + 0.4 * beat)), false, 2.5)
	if tier >= 2:
		for k in 6 + 4 * tier:
			var angle := float(k) * TAU / float(6 + 4 * tier) + time * (0.15 + 0.08 * float(tier))
			var reach := 40.0 + 14.0 * float(tier) + 10.0 * sin(time * 3.0 + float(k) * 1.7)
			var d := Vector2.from_angle(angle)
			var tip := Vector2(cx, cy) + Vector2(d.x * reach * 1.6, d.y * reach * 0.8)
			_b_polygon(PackedVector2Array([Vector2(cx, cy) + d.orthogonal() * 4.0, tip, Vector2(cx, cy) - d.orthogonal() * 4.0]), Color(light, 0.16 + 0.05 * float(tier)))

## Over the fill: from the second phase on, energy flows along it (slanted bands moving right to
## left), sparks rise from its top edge, and in the last phase it beats like a heart.
func _energy(fill: Rect2, hot: Color, time: float) -> void:
	var tier := _tier()
	if tier < 2: return
	var speed := 60.0 + 40.0 * float(tier)
	var gap := 22.0
	var shift := fposmod(-time * speed, gap)
	var x := fill.position.x + shift - gap
	while x < fill.end.x:
		var x0 := maxf(fill.position.x, x)
		var x1 := minf(fill.end.x, x + 7.0)
		if x1 > x0: _b_rect(Rect2(x0, fill.position.y + 2.0, x1 - x0, fill.size.y - 4.0), Color(1, 1, 1, 0.06 + 0.03 * float(tier)))
		x += gap
	for k in 4 * tier:
		var scatter := float(k) * 7.31
		var life := fposmod(time * (0.8 + 0.1 * float(k % 3)) + scatter * 0.13, 1.0)
		var at_x := fill.position.x + fposmod(scatter * 97.0 + time * 20.0, maxf(1.0, fill.size.x))
		var at := Vector2(at_x, fill.position.y - life * (10.0 + 4.0 * float(tier)))
		_b_circle(at, 1.6 * (1.0 - life) + 0.6, Color(hot.lightened(0.5), 0.9 * (1.0 - life)))
	if tier >= 4:
		var heart := pow(maxf(0.0, sin(time * 5.5)), 6.0)
		_b_rect(fill.grow(2.0 + 3.0 * heart), Color(1.0, 0.85, 0.85, 0.35 * heart), false, 2.0)
	if tier >= 3:
		# Runes of light running round the frame.
		var steel := fill.grow(8.0)
		steel.size.x = maxf(steel.size.x, 1.0)
		for k in 10:
			var along := fposmod(time * 0.18 + float(k) / 10.0, 1.0)
			var top := Vector2(steel.position.x + steel.size.x * along, steel.position.y - 1.0)
			_b_line(top, top + Vector2(10.0, 0.0), Color(_tier_colour().lightened(0.4), 0.9), 2.0)

## The moment of a phase change on the bar: a white sweep runs from the centre out to both ends,
## the frame flashes and rings burst from the centrepiece.
func _phase_sweep(groove: Rect2, steel: Rect2, cx: float, cy: float) -> void:
	if _burst <= 0.0: return
	var t := 1.0 - _burst / PHASE_BURST
	var reach := groove.size.x * 0.5 * minf(1.0, t * 1.8)
	_b_rect(Rect2(cx - reach, groove.position.y - 2.0, reach * 2.0, groove.size.y + 4.0), Color(1, 1, 1, 0.55 * (1.0 - t)))
	_b_rect(steel.grow(2.0 + 10.0 * t), Color(_tier_colour().lightened(0.3), 0.9 * (1.0 - t)), false, 3.0)
	for k in 3:
		var ring := clampf(t * 1.6 - float(k) * 0.2, 0.0, 1.0)
		if ring > 0.0 and ring < 1.0:
			_b_arc(Vector2(cx, cy), 20.0 + 90.0 * ring, 0.0, TAU, 48, Color(_tier_colour().lightened(0.4), 0.8 * (1.0 - ring)), 3.0 * (1.0 - ring) + 1.0, false)

## --- One draw call for the whole bar (2026-10-29 optimisation): every shape is gathered as triangles and sent in one triangle array
## before each piece of text and at the end, instead of one draw call per polygon, line, circle and rect (~1,200 a frame in the final
## boss's last phase). The drawing order is kept.
var _tris := PackedVector2Array()
var _cols := PackedColorArray()
static var _order_cache := PackedInt32Array()

func _flush() -> void:
	if _tris.is_empty(): return
	if _order_cache.size() < _tris.size():
		var start := _order_cache.size()
		_order_cache.resize(_tris.size() + 1024)
		for i in range(start, _order_cache.size()): _order_cache[i] = i
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _order_cache.slice(0, _tris.size()), _tris, _cols)
	_tris = PackedVector2Array()
	_cols = PackedColorArray()

func _tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	_tris.append(a); _tris.append(b); _tris.append(c)
	_cols.append(ca); _cols.append(cb); _cols.append(cc)

func _b_polygon_colours(points: PackedVector2Array, colours: PackedColorArray) -> void:
	var idx := Geometry2D.triangulate_polygon(points)
	for i in range(0, idx.size(), 3):
		_tri(points[idx[i]], points[idx[i + 1]], points[idx[i + 2]], colours[idx[i]] if idx[i] < colours.size() else colours[0], colours[idx[i + 1]] if idx[i + 1] < colours.size() else colours[0], colours[idx[i + 2]] if idx[i + 2] < colours.size() else colours[0])

func _b_polygon(points: PackedVector2Array, colour: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(points)
	for i in range(0, idx.size(), 3): _tri(points[idx[i]], points[idx[i + 1]], points[idx[i + 2]], colour, colour, colour)

func _b_line(a: Vector2, b: Vector2, colour: Color, width: float = -1.0, _aa: bool = false) -> void:
	var w := maxf(1.0, width) * 0.5
	if a.distance_squared_to(b) < 0.0001: return
	var side := (b - a).normalized().orthogonal() * w
	_tri(a + side, b + side, b - side, colour, colour, colour)
	_tri(a + side, b - side, a - side, colour, colour, colour)

func _b_polyline(points: PackedVector2Array, colour: Color, width: float = -1.0, _aa: bool = false) -> void:
	for i in points.size() - 1: _b_line(points[i], points[i + 1], colour, width)

func _b_circle(centre: Vector2, radius: float, colour: Color, filled: bool = true, width: float = -1.0, _aa: bool = false) -> void:
	if not filled:
		_b_arc(centre, radius, 0.0, TAU, 32, colour, width)
		return
	var n := TriBatch.segments(radius, TAU) # cut by size (2026-10-30 perf)
	var prev := centre + Vector2(radius, 0)
	for k in range(1, n + 1):
		var next := centre + Vector2.from_angle(float(k) * TAU / float(n)) * radius
		_tri(centre, prev, next, colour, colour, colour)
		prev = next

func _b_arc(centre: Vector2, radius: float, start: float, end: float, points: int, colour: Color, width: float = -1.0, _aa: bool = false) -> void:
	var w := maxf(1.0, width) * 0.5
	var prev_in := centre + Vector2.from_angle(start) * (radius - w)
	var prev_out := centre + Vector2.from_angle(start) * (radius + w)
	points = mini(points, TriBatch.segments(radius, absf(end - start)))
	for k in range(1, points + 1):
		var a := lerpf(start, end, float(k) / float(points))
		var cur_in := centre + Vector2.from_angle(a) * (radius - w)
		var cur_out := centre + Vector2.from_angle(a) * (radius + w)
		_tri(prev_in, prev_out, cur_out, colour, colour, colour)
		_tri(prev_in, cur_out, cur_in, colour, colour, colour)
		prev_in = cur_in; prev_out = cur_out

func _b_rect(rect: Rect2, colour: Color, filled: bool = true, width: float = -1.0, _aa: bool = false) -> void:
	if filled:
		_tri(rect.position, Vector2(rect.end.x, rect.position.y), rect.end, colour, colour, colour)
		_tri(rect.position, rect.end, Vector2(rect.position.x, rect.end.y), colour, colour, colour)
		return
	var c := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position]
	for i in 4: _b_line(c[i], c[i + 1], colour, width)
