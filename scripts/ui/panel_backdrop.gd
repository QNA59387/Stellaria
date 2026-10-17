extends Control
## The backdrop of the ESC panel (user request 2026-10-18): over the dark page a faint hexagon lattice, a slow light sweep, a glow behind the
## title, a vignette and corner brackets, so the panel reads as a console and not as a plain screen. Pure drawing; it never takes the mouse.

const ACCENT := Color(0.28, 0.85, 1.0)
const HEX := 46.0

func _init() -> void:
	name = "PanelBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_dt: float) -> void:
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var time := Time.get_ticks_msec() * 0.001
	# Deep blue gradient, lighter toward the middle.
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, 0), rect.end, Vector2(0, rect.end.y)]), PackedColorArray([Color(0.02, 0.05, 0.10, 0.0), Color(0.02, 0.05, 0.10, 0.0), Color(0.03, 0.09, 0.17, 0.55), Color(0.03, 0.09, 0.17, 0.55)]))
	# The lattice: flat-topped hexagons, edges only, brightest near the middle and breathing slowly.
	var step := Vector2(HEX * 1.5, HEX * 0.8660254 * 2.0)
	var centre := size * 0.5
	var cols := int(size.x / step.x) + 2
	var rows := int(size.y / step.y) + 2
	for column in cols:
		for row in rows:
			var origin := Vector2(float(column) * step.x, float(row) * step.y + (step.y * 0.5 if column % 2 == 1 else 0.0))
			var near := clampf(1.0 - origin.distance_to(centre) / (size.x * 0.62), 0.0, 1.0)
			var wave := 0.5 + 0.5 * sin(time * 0.7 - origin.x * 0.006 + origin.y * 0.004)
			var alpha := 0.025 + 0.055 * near * (0.6 + 0.4 * wave)
			var corners := PackedVector2Array()
			for k in 7: corners.append(origin + Vector2.from_angle(float(k) * TAU / 6.0) * HEX * 0.96)
			draw_polyline(corners, Color(ACCENT, alpha), 1.0, true)
	# A band of light crossing slowly.
	var sweep := fposmod(time * 90.0, size.x + 400.0) - 200.0
	draw_polygon(PackedVector2Array([Vector2(sweep - 120.0, 0), Vector2(sweep + 40.0, 0), Vector2(sweep - 40.0, size.y), Vector2(sweep - 200.0, size.y)]), PackedColorArray([Color(ACCENT, 0.0), Color(ACCENT, 0.05), Color(ACCENT, 0.05), Color(ACCENT, 0.0)]))
	# Glow behind the title and a vignette pressing in from the edges.
	for k in 6: draw_circle(Vector2(size.x * 0.5, 120.0), 260.0 - float(k) * 38.0, Color(ACCENT, 0.012))
	var clear := Color(0, 0, 0, 0)
	var dark := Color(0.0, 0.01, 0.03, 0.55)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, 150), Vector2(0, 150)]), PackedColorArray([dark, dark, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, size.y), Vector2(size.x, size.y), Vector2(size.x, size.y - 150.0), Vector2(0, size.y - 150.0)]), PackedColorArray([dark, dark, clear, clear]))
	# Corner brackets.
	var margin := 22.0
	var arm := 54.0
	for corner: Array in [[Vector2(margin, margin), 1.0, 1.0], [Vector2(size.x - margin, margin), -1.0, 1.0], [Vector2(margin, size.y - margin), 1.0, -1.0], [Vector2(size.x - margin, size.y - margin), -1.0, -1.0]]:
		var at: Vector2 = corner[0]
		var sx: float = corner[1]
		var sy: float = corner[2]
		draw_line(at, at + Vector2(arm * sx, 0), Color(ACCENT, 0.8), 2.5, true)
		draw_line(at, at + Vector2(0, arm * sy), Color(ACCENT, 0.8), 2.5, true)
		draw_line(at + Vector2(8 * sx, 8 * sy), at + Vector2((arm - 22.0) * sx, 8 * sy), Color(ACCENT, 0.35), 1.2, true)
		draw_circle(at, 3.5, Color(1, 1, 1, 0.9))
