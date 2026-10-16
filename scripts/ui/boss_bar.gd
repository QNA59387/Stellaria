extends ProgressBar
## The boss's health bar (user request 2026-10-16): not a plain bar but a framed plate in the manner of the big Souls-like fights.
##  - a chamfered dark plate with glowing end ornaments, the boss name and an epithet over it, the phase beside it;
##  - the health runs inside a groove with a bright upper edge and a slow shimmer; the part just lost stays WHITE (`ghost_value`) and
##    collapses when the hits stop; a hit also flashes the end of the fill;
##  - a diamond and a tick at every phase threshold (lit once passed);
##  - when the bar appears it opens from the middle.
## It stays a ProgressBar (value / max_value) so the rest of the HUD code keeps working; only the drawing is its own.

var boss_name := ""
var epithet := ""
var phase := 1
var phases := 1
var accent := Color("ff8f5f")
var ghost_value := 0.0
var marks: Array = [] # health fractions of the phase thresholds (descending)
var _last_value := -1.0
var _flash := 0.0
var _intro := 0.0
var _font: Font

func _init() -> void:
	show_percentage = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style_name: String in ["background", "fill"]:
		add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	visibility_changed.connect(func() -> void:
		if visible: _intro = 0.0
		_last_value = -1.0)

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_intro = minf(1.4, _intro + dt)
	if _last_value >= 0.0 and value < _last_value - 0.01: _flash = 1.0
	_last_value = value
	_flash = maxf(0.0, _flash - dt * 3.2)
	if ghost_value < value: ghost_value = value
	queue_redraw()

func _plate(rect: Rect2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(rect.position.x + cut, rect.position.y), Vector2(rect.end.x - cut, rect.position.y), Vector2(rect.end.x, rect.position.y + cut), Vector2(rect.end.x, rect.end.y - cut), Vector2(rect.end.x - cut, rect.end.y), Vector2(rect.position.x + cut, rect.end.y), Vector2(rect.position.x, rect.end.y - cut), Vector2(rect.position.x, rect.position.y + cut)])

func _draw() -> void:
	if _font == null: _font = get_theme_default_font()
	var open := 1.0 - pow(1.0 - clampf(_intro / 0.9, 0.0, 1.0), 3.0)
	var w := size.x * open
	var x0 := (size.x - w) * 0.5
	var h := size.y
	var time := Time.get_ticks_msec() * 0.001
	var frame := Rect2(x0, 22.0, w, h - 22.0)
	if w < 24.0: return
	var back := _plate(frame, minf(9.0, w * 0.3))
	draw_colored_polygon(back, Color(0.02, 0.02, 0.05, 0.86))
	var line := PackedVector2Array(back)
	line.append(back[0])
	draw_polyline(line, Color(accent, 0.95), 2.2, true)
	draw_polyline(line, Color(accent.lightened(0.5), 0.35), 5.0, true)
	if open < 0.98: return
	# The groove and the health.
	var groove := Rect2(frame.position.x + 14.0, frame.position.y + 9.0, frame.size.x - 28.0, frame.size.y - 18.0)
	draw_rect(groove, Color(0.05, 0.0, 0.03, 0.95))
	var fraction := clampf(value / maxf(1.0, max_value), 0.0, 1.0)
	var ghost := clampf(ghost_value / maxf(1.0, max_value), 0.0, 1.0)
	if ghost > fraction:
		draw_rect(Rect2(groove.position.x + groove.size.x * fraction, groove.position.y, groove.size.x * (ghost - fraction), groove.size.y), Color(1, 1, 1, 0.92))
	var fill := Rect2(groove.position, Vector2(groove.size.x * fraction, groove.size.y))
	if fill.size.x > 0.5:
		var hot := accent.lerp(Color(1.0, 0.15, 0.15), clampf((0.35 - fraction) / 0.35, 0.0, 1.0))
		draw_rect(fill, hot.darkened(0.30))
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.5)), hot)
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2.0)), Color(1, 1, 1, 0.55))
		var shimmer := fposmod(time * 0.35, 1.4) - 0.2
		var shine_x := fill.position.x + fill.size.x * shimmer
		if shine_x > fill.position.x and shine_x < fill.end.x:
			draw_rect(Rect2(shine_x - 14.0, fill.position.y, 28.0, fill.size.y), Color(1, 1, 1, 0.16))
		if _flash > 0.0:
			draw_rect(Rect2(fill.end.x - 6.0 - 26.0 * _flash, fill.position.y - 1.0, 6.0 + 26.0 * _flash, fill.size.y + 2.0), Color(1, 1, 1, 0.75 * _flash))
	# Phase marks.
	for i in marks.size():
		var mark_x := groove.position.x + groove.size.x * float(marks[i])
		var passed := fraction <= float(marks[i]) + 0.0001
		var col := Color(1, 1, 1, 0.95) if not passed else Color(accent.lightened(0.4), 0.9)
		draw_line(Vector2(mark_x, groove.position.y - 3.0), Vector2(mark_x, groove.end.y + 3.0), col, 2.0)
		var diamond := PackedVector2Array([Vector2(mark_x, groove.position.y - 9.0), Vector2(mark_x + 5.0, groove.position.y - 4.0), Vector2(mark_x, groove.position.y + 1.0), Vector2(mark_x - 5.0, groove.position.y - 4.0)])
		draw_colored_polygon(diamond, col)
	draw_rect(groove, Color(accent, 0.55), false, 1.5)
	# End ornaments: a glowing diamond on each side and a thin rule running outward.
	for side in [-1.0, 1.0]:
		var edge_x: float = frame.position.x if side < 0 else frame.end.x
		var tip := Vector2(edge_x + side * 10.0, frame.position.y + frame.size.y * 0.5)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -9), tip + Vector2(side * 9.0, 0), tip + Vector2(0, 9), tip + Vector2(-side * 5.0, 0)]), Color(accent.lightened(0.3), 0.95))
		draw_line(tip + Vector2(side * 12.0, 0), tip + Vector2(side * 70.0, 0), Color(accent, 0.55), 2.0)
		draw_line(tip + Vector2(side * 12.0, 5), tip + Vector2(side * 44.0, 5), Color(accent, 0.30), 1.0)
	# Name, epithet, phase and numbers.
	if boss_name != "":
		draw_string_outline(_font, Vector2(frame.position.x + 6.0, 17.0), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0, 0, 0, 0.9))
		draw_string(_font, Vector2(frame.position.x + 6.0, 17.0), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 0.96, 0.9))
		var name_width := _font.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		if epithet != "":
			draw_string(_font, Vector2(frame.position.x + 16.0 + name_width, 16.0), epithet, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(accent.lightened(0.35), 0.85))
	if phases > 1:
		var phase_text := "PHASE %s" % ["I", "II", "III", "IV"][clampi(phase - 1, 0, 3)]
		draw_string(_font, Vector2(frame.end.x - 6.0 - 130.0, 17.0), phase_text, HORIZONTAL_ALIGNMENT_RIGHT, 130, 14, Color(accent.lightened(0.5), 0.95))
	draw_string(_font, Vector2(groove.end.x - 150.0, groove.end.y - 3.0), "%d / %d" % [ceili(value), int(max_value)], HORIZONTAL_ALIGNMENT_RIGHT, 144, 11, Color(1, 1, 1, 0.75))
