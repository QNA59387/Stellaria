extends RefCounted
## Experience crystals (user request 2026-10-24: richer, drawn in the game and baked to images, no generated art). `draw` paints one
## grade into a 128 px square; tools/bake_xp.gd saves the five grades as assets/xp/xp_<grade>.png and the field draws those images.
## Grades by units (one ordinary meteor's drop = 1 unit): 일반 1-5, 희귀 6-15, 레어 16-40, 에픽 41-100, 전설 101+.

const SIZE := 128.0
const GRADES := 5
const UNIT_CUTS := [0.0, 6.0, 16.0, 41.0, 101.0]
const COLOURS := [Color8(185, 205, 225), Color8(90, 229, 151), Color8(71, 159, 255), Color8(179, 115, 255), Color8(255, 189, 71)]

static func grade_of(units: float) -> int:
	var grade := 0
	for i in UNIT_CUTS.size():
		if units >= float(UNIT_CUTS[i]): grade = i
	return grade

## One crystal: a soft halo, a cut gem with a lit crown and a shaded pavilion, a bright table facet and edge lines; higher grades add
## an outer frame, side shards and a star glint.
static func draw(canvas: CanvasItem, grade: int) -> void:
	var c := Vector2(SIZE, SIZE) * 0.5
	var colour: Color = COLOURS[clampi(grade, 0, GRADES - 1)]
	var s := 0.62 + 0.09 * float(grade) # the gem grows with its grade
	for i in 6:
		canvas.draw_circle(c, SIZE * 0.5 * (1.0 - float(i) * 0.12) * s, Color(colour, 0.05 + 0.02 * float(i)))
	var top := c + Vector2(0, -44) * s
	var bottom := c + Vector2(0, 48) * s
	var left := c + Vector2(-30, -6) * s
	var right := c + Vector2(30, -6) * s
	var crown_l := c + Vector2(-16, -22) * s
	var crown_r := c + Vector2(16, -22) * s
	var lit := colour.lerp(Color.WHITE, 0.55)
	var mid := colour
	var dark := colour.darkened(0.45)
	# Crown: three lit facets.
	canvas.draw_colored_polygon(PackedVector2Array([top, crown_r, c + Vector2(0, -6) * s, crown_l]), lit)
	canvas.draw_colored_polygon(PackedVector2Array([crown_l, c + Vector2(0, -6) * s, left]), mid.lerp(Color.WHITE, 0.25))
	canvas.draw_colored_polygon(PackedVector2Array([crown_r, right, c + Vector2(0, -6) * s]), mid)
	canvas.draw_colored_polygon(PackedVector2Array([top, crown_l, left]), colour.lerp(Color.WHITE, 0.35))
	canvas.draw_colored_polygon(PackedVector2Array([top, right, crown_r]), mid.darkened(0.15))
	# Pavilion: a light and a dark half.
	canvas.draw_colored_polygon(PackedVector2Array([left, c + Vector2(0, -6) * s, bottom]), mid.darkened(0.1))
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6) * s, right, bottom]), dark)
	# Edges.
	var edge := Color(1, 1, 1, 0.75)
	canvas.draw_polyline(PackedVector2Array([top, right, bottom, left, top]), edge, 2.0, true)
	canvas.draw_polyline(PackedVector2Array([left, crown_l, crown_r, right]), Color(1, 1, 1, 0.5), 1.4, true)
	canvas.draw_line(c + Vector2(0, -6) * s, bottom, Color(1, 1, 1, 0.35), 1.2, true)
	# The table glint.
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(0, 6) * s, crown_r + Vector2(-6, 2) * s, c + Vector2(0, -12) * s, crown_l + Vector2(6, 2) * s]), Color(1, 1, 1, 0.55))
	if grade >= 2:
		# An outer frame of four short strokes.
		for k in 4:
			var a := Vector2.from_angle(PI * 0.25 + float(k) * PI * 0.5) * 54.0 * s
			canvas.draw_line(c + a * 0.82, c + a, Color(colour.lerp(Color.WHITE, 0.4), 0.9), 3.0, true)
	if grade >= 3:
		# Two side shards.
		for side in [-1.0, 1.0]:
			var at := c + Vector2(44.0 * side, 10.0) * s
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -12) * s, at + Vector2(6 * side, 0) * s, at + Vector2(0, 12) * s, at + Vector2(-4 * side, 0) * s]), colour.lerp(Color.WHITE, 0.3))
	if grade >= 4:
		# A star glint on the crown.
		var star := top + Vector2(10, 12) * s
		canvas.draw_line(star + Vector2(-14, 0) * s, star + Vector2(14, 0) * s, Color(1, 1, 1, 0.95), 2.0, true)
		canvas.draw_line(star + Vector2(0, -14) * s, star + Vector2(0, 14) * s, Color(1, 1, 1, 0.95), 2.0, true)
		canvas.draw_circle(star, 3.0 * s, Color(1, 1, 1))
