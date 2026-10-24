extends RefCounted
## Experience crystals (user requests 2026-10-24: richer, drawn in the game and baked to images, no generated art; then "bigger, as in
## the original, with more detail"). `draw` paints one grade into a 128 px square; tools/bake_xp.gd saves the five grades as
## assets/xp/xp_<grade>.png and the field draws those images (world.gd sizes them by grade).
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

## One crystal: a soft halo, a brilliant-cut gem (a crown of five facets over a pavilion of four, each shaded by where the light
## comes from, upper left), an inner glow, a bright table and sparkle points, a coloured rim; higher grades add an outer frame,
## side shards, a ring and a star glint.
static func draw(canvas: CanvasItem, grade: int) -> void:
	var c := Vector2(SIZE, SIZE) * 0.5
	var colour: Color = COLOURS[clampi(grade, 0, GRADES - 1)]
	var s := 0.70 + 0.075 * float(grade)
	# Halo.
	for i in 8:
		canvas.draw_circle(c, SIZE * 0.5 * (1.0 - float(i) * 0.1) * s, Color(colour, 0.035 + 0.018 * float(i)))
	if grade >= 2:
		canvas.draw_arc(c, 56.0 * s, 0.0, TAU, 64, Color(colour.lerp(Color.WHITE, 0.3), 0.55), 2.0, true)
	# The outline points.
	var top := c + Vector2(0, -46) * s
	var bottom := c + Vector2(0, 50) * s
	var girdle: Array[Vector2] = [c + Vector2(-34, -8) * s, c + Vector2(-18, -14) * s, c + Vector2(0, -16) * s, c + Vector2(18, -14) * s, c + Vector2(34, -8) * s]
	var table: Array[Vector2] = [c + Vector2(-14, -30) * s, c + Vector2(0, -36) * s, c + Vector2(14, -30) * s]
	var light := Vector2(-0.6, -0.8)
	# Crown: five facets from the girdle up to the table and the top.
	var crown: Array = [
		[top, table[0], girdle[0]], [table[0], girdle[1], girdle[0]], [table[0], table[1], girdle[2], girdle[1]],
		[table[1], table[2], girdle[3], girdle[2]], [table[2], girdle[4], girdle[3]], [top, girdle[4], table[2]], [top, table[2], table[1], table[0]]]
	for facet: Array in crown:
		var points := PackedVector2Array(facet)
		var centre := Vector2.ZERO
		for p in points: centre += p
		centre /= float(points.size())
		var facing: float = (centre - c).normalized().dot(light)
		canvas.draw_colored_polygon(points, colour.lerp(Color.WHITE, 0.25 + 0.35 * maxf(0.0, facing)).darkened(0.25 * maxf(0.0, -facing)))
	# Pavilion: four facets down to the culet, darker toward the lower right.
	var pavilion: Array = [[girdle[0], girdle[1], bottom], [girdle[1], girdle[2], bottom], [girdle[2], girdle[3], bottom], [girdle[3], girdle[4], bottom]]
	for k in pavilion.size():
		var shade: float = float(k) / float(pavilion.size() - 1)
		canvas.draw_colored_polygon(PackedVector2Array(pavilion[k]), colour.lerp(Color.WHITE, 0.12 * (1.0 - shade)).darkened(0.15 + 0.4 * shade))
	# An inner glow through the middle.
	canvas.draw_circle(c + Vector2(-4, 4) * s, 13.0 * s, Color(1, 1, 1, 0.18))
	canvas.draw_circle(c + Vector2(-4, 4) * s, 7.0 * s, Color(1, 1, 1, 0.22))
	# Edges: the rim in a light tint of the colour, the facet lines thin and white.
	var rim := PackedVector2Array([top, girdle[4], bottom, girdle[0], top])
	canvas.draw_polyline(rim, colour.lerp(Color.WHITE, 0.7), 2.4, true)
	for k in 5: canvas.draw_line(girdle[k], bottom, Color(1, 1, 1, 0.22), 1.0, true)
	canvas.draw_polyline(PackedVector2Array(girdle), Color(1, 1, 1, 0.55), 1.4, true)
	canvas.draw_polyline(PackedVector2Array([table[0], table[1], table[2]]), Color(1, 1, 1, 0.6), 1.2, true)
	# The table glint and sparkle points.
	canvas.draw_colored_polygon(PackedVector2Array([table[0] + Vector2(2, 2) * s, table[1] + Vector2(0, 3) * s, c + Vector2(-2, -20) * s]), Color(1, 1, 1, 0.75))
	for spark: Vector2 in [Vector2(-20, -20), Vector2(10, 12), Vector2(-8, 26)]:
		canvas.draw_circle(c + spark * s, 1.8 * s, Color(1, 1, 1, 0.8))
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
