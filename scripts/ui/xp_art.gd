extends RefCounted
## Experience crystals (user requests 2026-10-24: richer, drawn in the game and baked to images, no generated art; then "bigger, as in
## the original, with more detail"). `draw` paints one grade into a 128 px square; tools/bake_xp.gd saves the five grades as
## assets/xp/xp_<grade>.png and the field draws those images (world.gd sizes them by grade).
## Grades by units (an ordinary meteor's drop = 1 unit at the start, ×1.5 every 5 minutes since P5-04): 일반 1-5, 희귀 6-15,
## 레어 16-40, 에픽 41-100, 전설 101-250, 신화 251-600, 신성 601+ (P5-04 [XP-TIER-LADDER, XP-TIER-LOOK], MASTER_PLAN_V2 표; the
## colours follow the card rarities). 신화 adds a crown of rays, 신성 a ring of orbiting sparks.

const SIZE := 128.0
const GRADES := 7
const UNIT_CUTS := [0.0, 6.0, 16.0, 41.0, 101.0, 251.0, 601.0]
const COLOURS := [Color8(185, 205, 225), Color8(90, 229, 151), Color8(71, 159, 255), Color8(179, 115, 255), Color8(255, 189, 71), Color8(255, 64, 112), Color8(64, 255, 236)]
const NAMES := ["일반", "희귀", "레어", "에픽", "전설", "신화", "신성"]

static func grade_of(units: float) -> int:
	var grade := 0
	for i in UNIT_CUTS.size():
		if units >= float(UNIT_CUTS[i]): grade = i
	return grade

## One crystal (2026-10-24, the user's sketch): an angular gem -- a top and a bottom point, a left and a right corner, and a front
## vertex a little below and right of the middle -- four flat facets lit from the upper left, sharp white edges, a soft halo;
## higher grades add strokes round it, side shards, a ring and a star glint.
static func draw(canvas: CanvasItem, grade: int) -> void:
	var c := Vector2(SIZE, SIZE) * 0.5
	var colour: Color = COLOURS[clampi(grade, 0, GRADES - 1)]
	var s := 0.70 + 0.075 * float(mini(grade, 4)) + 0.02 * float(maxi(0, grade - 4)) # 신화 / 신성 grow by detail, not size (128 px)
	for i in 8:
		canvas.draw_circle(c, SIZE * 0.5 * (1.0 - float(i) * 0.1) * s, Color(colour, 0.035 + 0.018 * float(i)))
	if grade >= 2:
		canvas.draw_arc(c, 56.0 * s, 0.0, TAU, 64, Color(colour.lerp(Color.WHITE, 0.3), 0.55), 2.0, true)
	var top := c + Vector2(4, -50) * s
	var left := c + Vector2(-38, -6) * s
	var right := c + Vector2(38, 0) * s
	var bottom := c + Vector2(6, 52) * s
	var front := c + Vector2(0, 8) * s
	# Four facets: upper left brightest, lower right darkest.
	canvas.draw_colored_polygon(PackedVector2Array([top, left, front]), colour.lerp(Color.WHITE, 0.55))
	canvas.draw_colored_polygon(PackedVector2Array([top, front, right]), colour.lerp(Color.WHITE, 0.15))
	canvas.draw_colored_polygon(PackedVector2Array([left, bottom, front]), colour.darkened(0.12))
	canvas.draw_colored_polygon(PackedVector2Array([front, bottom, right]), colour.darkened(0.45))
	# A glint on the bright facet.
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-3, 10) * s, left + Vector2(12, -2) * s, c + Vector2(-8, -8) * s]), Color(1, 1, 1, 0.35))
	# Sharp edges: the outline and the four ridges to the front vertex.
	canvas.draw_polyline(PackedVector2Array([top, right, bottom, left, top]), Color(1, 1, 1, 0.9), 2.6, true)
	for corner: Vector2 in [top, left, right, bottom]:
		canvas.draw_line(corner, front, Color(1, 1, 1, 0.75), 2.0, true)
	canvas.draw_circle(front, 2.2 * s, Color(1, 1, 1, 0.9))
	if grade >= 1:
		# Four short strokes round it.
		for k in 4:
			var a := Vector2.from_angle(PI * 0.25 + float(k) * PI * 0.5) * 58.0 * s
			canvas.draw_line(c + a * 0.84, c + a, Color(colour.lerp(Color.WHITE, 0.4), 0.9), 3.0, true)
	if grade >= 3:
		# Two side shards.
		for side in [-1.0, 1.0]:
			var at := c + Vector2(48.0 * side, 8.0) * s
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -14) * s, at + Vector2(7 * side, 0) * s, at + Vector2(0, 14) * s, at + Vector2(-4 * side, 0) * s]), colour.lerp(Color.WHITE, 0.3))
			canvas.draw_polyline(PackedVector2Array([at + Vector2(0, -14) * s, at + Vector2(7 * side, 0) * s, at + Vector2(0, 14) * s]), Color(1, 1, 1, 0.6), 1.0, true)
	if grade >= 4:
		# A star glint on the crown.
		var star := top + Vector2(12, 14) * s
		canvas.draw_line(star + Vector2(-16, 0) * s, star + Vector2(16, 0) * s, Color(1, 1, 1, 0.95), 2.0, true)
		canvas.draw_line(star + Vector2(0, -16) * s, star + Vector2(0, 16) * s, Color(1, 1, 1, 0.95), 2.0, true)
		canvas.draw_circle(star, 3.2 * s, Color(1, 1, 1))
	if grade >= 5:
		# 신화: a crown of eight rays between the strokes, and a second, thin ring.
		canvas.draw_arc(c, 61.0 * s, 0.0, TAU, 72, Color(colour.lerp(Color.WHITE, 0.5), 0.45), 1.5, true)
		for k in 8:
			var dir := Vector2.from_angle(float(k) * PI * 0.25)
			var side := dir.orthogonal() * 3.2 * s
			var root_at := c + dir * 44.0 * s
			var tip := c + dir * 61.0 * s
			canvas.draw_colored_polygon(PackedVector2Array([root_at + side, tip, root_at - side]), Color(colour.lerp(Color.WHITE, 0.45), 0.85))
	if grade >= 6:
		# 신성: six small four-point sparks circling it, and a second glint low on the right.
		for k in 6:
			var at := c + Vector2.from_angle(float(k) * TAU / 6.0 + 0.3) * 52.0 * s
			var arm := 6.0 * s
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -arm), at + Vector2(arm * 0.35, 0), at + Vector2(0, arm), at + Vector2(-arm * 0.35, 0)]), Color(1, 1, 1, 0.95))
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-arm, 0), at + Vector2(0, arm * 0.35), at + Vector2(arm, 0), at + Vector2(0, -arm * 0.35)]), Color(colour.lerp(Color.WHITE, 0.6), 0.95))
		var low := bottom + Vector2(-14, -18) * s
		canvas.draw_line(low + Vector2(-10, 0) * s, low + Vector2(10, 0) * s, Color(1, 1, 1, 0.9), 1.6, true)
		canvas.draw_line(low + Vector2(0, -10) * s, low + Vector2(0, 10) * s, Color(1, 1, 1, 0.9), 1.6, true)
