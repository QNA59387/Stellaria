extends RefCounted
## Neon looks for nine special meteors (user sample sheet 2026-10-14, "다음 운석 9종"):
## 방패 = 궤도 (23), 지뢰 = 공허 지뢰 (16), 산탄 = 산탄 (8), 광선 = 레이저 (9), 소환 = 중력 렌즈
## (15), 파동 = 충격파 (25), 증폭 = 증폭 (10), 프리즘 = 프리즘 (17), 부화 = 부화 (21).
## Each has its own cut-gem body (NeonCut), not the ordinary crystal (user direction
## 2026-10-14), with details and effects that say what it does. Only drawing changes;
## hitboxes, satellites and timings come from the rules.

const NeonCut = preload("res://scripts/ui/neon_cut.gd")
const NeonGem = preload("res://scripts/ui/neon_gem.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")

const KINDS := [8, 9, 10, 15, 16, 17, 21, 23, 25]
const COLOUR := {
	23: Color(0.30, 0.86, 1.0),   # 방패: cyan
	16: Color(1.0, 0.72, 0.26),   # 지뢰: gold spikes on a violet ball (user sample)
	8: Color(1.0, 0.36, 0.46),    # 산탄: red-pink
	9: Color(0.56, 0.48, 1.0),    # 광선: blue-violet
	15: Color(0.32, 1.0, 0.56),   # 소환: green
	25: Color(1.0, 0.36, 0.86),   # 파동: magenta
	10: Color(0.72, 0.42, 1.0),   # 증폭: violet
	17: Color(0.42, 0.62, 1.0),   # 프리즘: blue
	21: Color(0.52, 0.96, 0.40),  # 부화: green
}

static func colour_of(kind: int) -> Color:
	return COLOUR.get(kind, Color.WHITE)

## Draws one of KINDS. `body` is the drawn radius, `aim` where it looks, `enemy` the rules'
## record for state.
static func draw(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, aim: Vector2, hit: float) -> void:
	var kind := int(enemy.kind)
	var options := {"elapsed": elapsed, "seed": int(enemy.id), "hit": hit}
	var colour := colour_of(kind)
	match kind:
		23: _shield(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		16: _mine(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		8: _shotgun(canvas, glow, enemy, center, body, elapsed, aim, colour, options)
		9: _beam(canvas, glow, enemy, center, body, elapsed, aim, colour, options)
		15: _summoner(canvas, glow, center, body, turn, elapsed, colour, options)
		25: _wave(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		10: _amplifier(canvas, glow, center, body, elapsed, colour, options)
		17: _prism(canvas, glow, enemy, center, body, elapsed, colour, options)
		21: _hatcher(canvas, glow, enemy, center, body, turn, elapsed, colour, options)

static func _with(options: Dictionary, extra: Dictionary) -> Dictionary:
	var merged := options.duplicate()
	merged.merge(extra, true)
	return merged

## 방패 (궤도): an octagonal core gem with a beating heart, guarded by three shield plates — one
## per satellite, each covering 110 degrees as in the rules — kept plain: a lit two-tone plate,
## a neon rim and one seam where the sample's two segments were joined.
static func _shield(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	NeonCut.dotted(canvas, NeonCut.circle(center, Special.SHIELD_RADIUS, 72), Color(colour, 0.30), 2.0)
	var pulse := 0.5 + 0.5 * sin(elapsed * 4.0)
	NeonCut.gem(canvas, glow, center, body * 0.66, NeonCut.polygon(8), turn * 0.4, colour, _with(options, {"table": 0.55, "core": 0.22, "pulse": pulse}))
	var satellites: Array = enemy.get("satellites", [])
	var thick := Special.plate_half_width(enemy) * 2.0
	for index in satellites.size():
		if float(satellites[index]) <= 0.0: continue
		var sat := Special.satellite_position(enemy, index)
		var mid_angle := (Vector2(sat.x, sat.y) - center).angle()
		var distance := center.distance_to(Vector2(sat.x, sat.y))
		var steps := 14
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in steps + 1:
			var a := mid_angle - Special.SHIELD_ARC * 0.5 + Special.SHIELD_ARC * float(i) / float(steps)
			outer.append(center + Vector2.from_angle(a) * (distance + thick * 0.5))
			inner.append(center + Vector2.from_angle(a) * (distance - thick * 0.5))
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		for i in steps:
			var out := Vector2.from_angle(mid_angle - Special.SHIELD_ARC * 0.5 + Special.SHIELD_ARC * (float(i) + 0.5) / float(steps))
			var lit := clampf(0.5 + 0.5 * out.dot(NeonCut.LIGHT_2D), 0.0, 1.0)
			var top := colour.darkened(0.45).lerp(colour.lerp(Color.WHITE, 0.35), lit)
			var low := top.darkened(0.30)
			for corner: Vector2 in [outer[i], outer[i + 1], inner[i + 1], outer[i], inner[i + 1], inner[i]]:
				points.append(corner); colours.append(top if corner == outer[i] or corner == outer[i + 1] else low)
		NeonCut.triangles(canvas, points, colours)
		canvas.draw_line(inner[steps / 2], outer[steps / 2], colour.lerp(Color.WHITE, 0.5), 1.2, true)
		var plate := PackedVector2Array(outer)
		for i in range(steps, -1, -1): plate.append(inner[i])
		plate.append(outer[0])
		NeonCut.neon_loop(canvas, glow, plate, colour, 1.6, 0.6)
	var charge: float = clampf(1.0 - float(enemy.get("support_timer", Special.SHIELD_PERIOD)) / Special.SHIELD_PERIOD, 0.0, 1.0)
	canvas.draw_arc(center, maxf(body + 22.0, Special.SHIELD_RADIUS * charge), 0.0, TAU, 56, Color(colour, 0.40), 1.5, true)

## 소환 (중력 렌즈): a rounded ten-sided gem with a swirling portal at its centre; motes spiral
## into it from its pull range, shown as a faint dotted ring.
static func _summoner(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	NeonCut.dotted(canvas, NeonCut.circle(center, Special.LENS_RADIUS, 96), Color(colour, 0.20), 1.5)
	for i in 10:
		var phase := fposmod(elapsed * 0.35 + float(i) / 10.0, 1.0)
		var reach := lerpf(Special.LENS_RADIUS * 0.85, body * 0.6, phase)
		var angle := float(i) * TAU / 10.0 + phase * 3.0
		NeonCut.mote(canvas, glow, center + Vector2.from_angle(angle) * reach, maxf(1.0, body * 0.05), colour, sin(phase * PI))
	NeonCut.gem(canvas, glow, center, body * 0.85, NeonCut.polygon(10), turn * 0.3, colour, _with(options, {"table": 0.62}))
	for k in 3:
		var r := body * (0.42 - 0.11 * float(k))
		var start := elapsed * (2.0 + float(k)) * (1.0 if k % 2 == 0 else -1.0)
		canvas.draw_arc(center, r, start, start + TAU * 0.7, 20, colour.lerp(Color.WHITE, 0.3 + 0.2 * float(k)), 1.6, true)
	(glow.spots as Array).append([center, body * 0.9, Color(colour, 0.55)])

## 파동 (충격파): a twelve-sided disc gem with engraved rings that throb, sending out ripples —
## rings that leave it continuously, broken into arcs that turn as they spread and fade.
static func _wave(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var rate := 1.6 if float(enemy.get("warning", 0.0)) > 0.0 else 0.7
	for k in 3:
		var phase := fposmod(elapsed * rate + float(k) / 3.0, 1.0)
		var ring_radius := body * (1.0 + 1.4 * phase)
		var fade := (1.0 - phase) * (1.0 - phase)
		for arc in 3:
			var start := float(arc) * TAU / 3.0 + phase * 1.4 + float(k)
			var segment := NeonCut.circle(center, ring_radius, 12, start, start + TAU / 3.0 * 0.72)
			canvas.draw_polyline(segment, Color(colour.lerp(Color.WHITE, 0.35), 0.95 * fade), 1.5 + 2.5 * (1.0 - phase), true)
			(glow.loops as Array).append([segment, Color(colour * fade, 1.0), 0.6])
	NeonCut.gem(canvas, glow, center, body * 0.92, NeonCut.polygon(12), turn * 0.3, colour, _with(options, {"table": 0.64}))
	var throb := 0.5 + 0.5 * sin(elapsed * rate * TAU)
	for k in 2:
		canvas.draw_arc(center, body * (0.22 + 0.16 * float(k)) * (0.92 + 0.08 * throb), 0.0, TAU, 24, Color(colour.lerp(Color.WHITE, 0.55), 0.6 + 0.4 * throb), 1.4, true)
	(glow.spots as Array).append([center, body * (0.6 + 0.3 * throb), Color(colour, 0.5)])

## 증폭: a tall rhombus crystal standing in a glowing aura, sparks circling it and motes rising
## through the aura.
static func _amplifier(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var aura := body * 1.55
	canvas.draw_circle(center, aura, Color(colour, 0.10))
	NeonCut.neon_loop(canvas, glow, NeonCut.circle(center, aura, 48), colour, 1.6)
	(glow.spots as Array).append([center, aura * 1.4, Color(colour, 0.25)])
	for i in 5:
		var phase := fposmod(elapsed * 0.6 + float(i) / 5.0, 1.0)
		var at := center + Vector2((float(i) - 2.0) * aura * 0.32, aura * (0.8 - 1.6 * phase))
		NeonCut.mote(canvas, glow, at, maxf(1.0, body * 0.05), colour, sin(phase * PI))
	var sway := sin(elapsed * 1.3) * 0.12
	NeonCut.gem(canvas, glow, center, body * 1.05, [Vector2(0.0, -1.0), Vector2(0.48, -0.15), Vector2(0.30, 0.55), Vector2(0.0, 0.85), Vector2(-0.30, 0.55), Vector2(-0.48, -0.15)], sway, colour, _with(options, {"table": 0.45, "hub": Vector2(0.06, -0.20), "core": 0.12, "pulse": 0.5 + 0.5 * sin(elapsed * 3.0)}))
	for i in 6:
		var angle := elapsed * (1.6 + 0.1 * float(i)) + float(i) * TAU / 6.0
		var at := center + Vector2.from_angle(angle) * aura * (0.92 + 0.08 * sin(elapsed * 3.0 + float(i)))
		NeonCut.mote(canvas, glow, at, maxf(1.2, body * 0.07), colour, 1.0)

## 부화: an egg-shaped gem with the small meteors it carries circling it on a dotted orbit (the
## rules drop one every two seconds where it is); the next one to drop flickers and glows as
## its moment nears, and a neon arc counts down to it.
static func _hatcher(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var hatched := int(enemy.get("hatch_count", 0))
	var shift: Vector2 = center - Vector2(enemy.get("pos", center))
	var orbit := float(enemy.get("radius", body)) * 2.0
	if hatched < Special.HATCH_TOTAL:
		NeonCut.dotted(canvas, NeonCut.circle(center, orbit, 48), Color(colour, 0.40), 1.5)
	var tilt := sin(elapsed * 1.2 + float(options.seed)) * 0.15
	var egg := []
	for i in 12:
		var a := float(i) * TAU / 12.0
		egg.append(Vector2(cos(a) * 0.80, sin(a) * (1.0 if sin(a) < 0.0 else 0.88)))
	NeonCut.gem(canvas, glow, center, body * 0.95, egg, tilt - PI * 0.5, colour.darkened(0.1), _with(options, {"table": 0.58, "core": 0.14, "pulse": 0.5 + 0.5 * sin(elapsed * 3.0)}))
	var due := clampf(1.0 - float(enemy.get("attack", Special.HATCH_INTERVAL)) / Special.HATCH_INTERVAL, 0.0, 1.0)
	for index in range(hatched, Special.HATCH_TOTAL):
		var at: Vector2 = Special.hatch_orbit_position(enemy, index) + shift
		var next := index == hatched
		var flicker := (0.5 + 0.5 * sin(elapsed * 30.0)) * due if next else 0.0
		var direction := (at - center).angle()
		NeonCut.gem(canvas, glow, at, body * 0.30, NeonCut.polygon(6, 1.0, Vector2(1.1, 0.9)), direction + elapsed * 1.5, colour.lerp(Color.WHITE, 0.35 * flicker), _with(options, {"table": 0.45, "line": 0.8, "part": true, "seed": int(options.seed) + index}))
		if next and due > 0.5:
			(glow.spots as Array).append([at, body * (0.5 + 0.6 * due), Color(colour, 0.5 * due)])
	if hatched < Special.HATCH_TOTAL:
		canvas.draw_arc(center, body + 9.0, -PI * 0.5, -PI * 0.5 + TAU * due, 40, colour, 2.5, true)

## A lit cylinder seen from the side, lying along `direction` from `base`: shaded across its
## width (bright on the star side), ring grooves, and a round face at the far end with a
## glowing bore. Returns the centre of the far face.
static func _cylinder(canvas: CanvasItem, glow: Dictionary, base: Vector2, direction: Vector2, length: float, half: float, colour: Color, rings: int, bore: float) -> Vector2:
	var side := direction.orthogonal()
	var lit_side := 1.0 if side.dot(NeonCut.LIGHT_2D) > 0.0 else -1.0
	var tip := base + direction * length
	var bands := 6
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	for b in bands:
		var u0 := -1.0 + 2.0 * float(b) / float(bands)
		var u1 := -1.0 + 2.0 * float(b + 1) / float(bands)
		var shade := clampf(0.5 + 0.5 * ((u0 + u1) * 0.5) * lit_side, 0.0, 1.0)
		var tone := colour.darkened(0.70).lerp(colour.lerp(Color.WHITE, 0.30), pow(shade, 1.3))
		var a0 := base + side * half * u0
		var a1 := base + side * half * u1
		var c0 := tip + side * half * u0
		var c1 := tip + side * half * u1
		for corner: Vector2 in [a0, c0, c1, a0, c1, a1]:
			points.append(corner); colours.append(tone)
	NeonCut.triangles(canvas, points, colours)
	var grooves := PackedVector2Array()
	for r in rings:
		var at := base + direction * length * (float(r) + 1.0) / float(rings + 1)
		grooves.append(at + side * half); grooves.append(at - side * half)
	if not grooves.is_empty():
		canvas.draw_multiline(grooves, colour.darkened(0.55), maxf(1.2, half * 0.16), true)
		canvas.draw_multiline(grooves, Color(colour.lerp(Color.WHITE, 0.4), 0.55), 0.8, true)
	var outline := PackedVector2Array([base + side * half, tip + side * half, tip - side * half, base - side * half, base + side * half])
	NeonCut.neon_loop(canvas, glow, outline, colour, 1.4, 0.45)
	# The far face: an upright ellipse (seen almost edge-on) with the bore.
	var face := PackedVector2Array()
	for i in 17:
		var a := float(i) * TAU / 16.0
		face.append(tip + direction * cos(a) * half * 0.28 + side * sin(a) * half)
	canvas.draw_colored_polygon(face, colour.darkened(0.35))
	canvas.draw_polyline(face, colour.lerp(Color.WHITE, 0.55), 1.4, true)
	var hole := PackedVector2Array()
	for i in 17:
		var a := float(i) * TAU / 16.0
		hole.append(tip + direction * cos(a) * half * 0.16 + side * sin(a) * half * 0.55)
	canvas.draw_colored_polygon(hole, Color(1, 1, 1).lerp(colour, 1.0 - bore))
	(glow.spots as Array).append([tip, half * (1.2 + 2.0 * bore), Color(colour.lerp(Color.WHITE, 0.4), 0.3 + 0.6 * bore)])
	return tip

## Small faceted shards floating around a body, bobbing and turning.
static func _floaters(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, count: int, reach: float, seed_value: int) -> void:
	for i in count:
		var angle := float(i) * TAU / float(count) + float(seed_value % 7) * 0.4 + elapsed * 0.25
		var bob := sin(elapsed * 1.7 + float(i) * 2.1) * body * 0.08
		var at := center + Vector2.from_angle(angle) * body * reach * (0.9 + 0.2 * float(i % 3) / 2.0) + Vector2(0, bob)
		NeonCut.gem(canvas, glow, at, body * (0.10 + 0.04 * float(i % 3)), NeonCut.polygon(4, 1.0, Vector2(1.3, 0.85)), elapsed * 0.8 + float(i), colour, {"table": 0.4, "line": 0.7, "part": true})

## 지뢰 (공허 지뢰), from the user's sample: a dark violet faceted ball turning in 3D, golden cone
## spikes all round, golden shards drifting about it; the blast range shows in gold as it arms.
static func _mine(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var gold := Color(1.0, 0.72, 0.26)
	var warning := float(enemy.get("warning", 0.0))
	if warning > 0.0:
		var arming := clampf(1.0 - warning / 0.35, 0.0, 1.0)
		canvas.draw_circle(center, Special.MINE_RADIUS, Color(gold, 0.05 + 0.08 * arming))
		NeonCut.neon_loop(canvas, glow, NeonCut.circle(center, Special.MINE_RADIUS, 64), gold, 2.0)
		canvas.draw_arc(center, body + (Special.MINE_RADIUS - body) * arming, 0.0, TAU, 48, gold.lerp(Color.WHITE, 0.5), 3.0, true)
	_floaters(canvas, glow, center, body, elapsed, gold, 7, 1.75, int(options.seed))
	var angle := turn * 0.35
	for i in 8:
		var out := Vector2.from_angle(angle + float(i) * TAU / 8.0)
		var across := out.orthogonal()
		var root := center + out * body * 0.62
		var tip := center + out * body * (1.40 if i % 2 == 0 else 1.22)
		var half := body * 0.22
		var lit_side := 1.0 if across.dot(NeonCut.LIGHT_2D) > 0.0 else -1.0
		var bright_half := PackedVector2Array([tip, root + across * half * lit_side, root])
		var dark_half := PackedVector2Array([tip, root, root - across * half * lit_side])
		canvas.draw_colored_polygon(bright_half, gold.lerp(Color.WHITE, 0.35))
		canvas.draw_colored_polygon(dark_half, gold.darkened(0.45))
		var cone := PackedVector2Array([tip, root + across * half, root - across * half, tip])
		canvas.draw_polyline(cone, gold.lerp(Color.WHITE, 0.5), 1.2, true)
		(glow.loops as Array).append([cone, gold, 0.4])
		(glow.spots as Array).append([tip, body * 0.25, Color(gold, 0.45)])
	NeonGem.draw(canvas, glow, center, body * 0.82, turn, "large", int(options.seed), float(options.hit), Color(0.46, 0.30, 0.78))

## 광선 (레이저), from the user's sample: a big faceted violet crystal turning in 3D with a short
## ringed emitter barrel on its front facing the target; the bore glows while it aims and the
## beam is a bright column with a white core and specks of light along it.
static func _beam(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var warning := float(enemy.get("warning", 0.0))
	var firing := float(enemy.get("laser", 0.0))
	_floaters(canvas, glow, center, body, elapsed, colour, 5, 1.6, int(options.seed))
	NeonGem.draw(canvas, glow, center - facing * body * 0.12, body * 0.95, elapsed * 0.45, "large", int(options.seed), float(options.hit), colour)
	var charge := 1.0 if firing > 0.0 else (0.55 + 0.45 * sin(elapsed * 14.0) if warning > 0.0 else 0.25)
	var muzzle := _cylinder(canvas, glow, center + facing * body * 0.62, facing, body * 0.50, body * 0.36, colour, 2, charge)
	var far := muzzle + facing * 1600.0
	if warning > 0.0:
		var pulse := 0.5 + 0.5 * sin(elapsed * 14.0)
		canvas.draw_line(muzzle, far, Color(colour, 0.18 + 0.15 * pulse), 9.0, true)
		canvas.draw_line(muzzle, far, Color(colour.lerp(Color.WHITE, 0.5), 0.8), 1.5, true)
		for i in 6:
			var phase := fposmod(elapsed * 2.5 + float(i) / 6.0, 1.0)
			var at := muzzle + Vector2.from_angle(facing.angle() + (float(i) - 2.5) * 0.5) * body * (1.4 - 1.3 * phase)
			NeonCut.mote(canvas, glow, at, maxf(1.0, body * 0.05), colour, phase)
	if firing > 0.0:
		var fade := clampf(firing / Special.LASER_DURATION, 0.0, 1.0)
		var width := 16.0 * (0.25 + 0.75 * fade)
		canvas.draw_line(muzzle, far, Color(colour, 0.25 * fade), width * 3.2, true)
		canvas.draw_line(muzzle, far, Color(colour, 0.9 * fade), width, true)
		canvas.draw_line(muzzle, far, Color(1, 1, 1, 0.96 * fade), maxf(1.0, width * 0.35), true)
		(glow.spots as Array).append([muzzle, body * 1.5 * fade, Color(colour.lerp(Color.WHITE, 0.5), 0.85 * fade)])
		# Specks of light streaming along the beam.
		var side := facing.orthogonal()
		for i in 10:
			var phase := fposmod(elapsed * 1.8 + float(i) * 0.1, 1.0)
			var at := muzzle + facing * (40.0 + phase * 520.0) + side * width * (1.2 + 0.8 * sin(float(i) * 2.7)) * (1.0 if i % 2 == 0 else -1.0)
			canvas.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(colour.lerp(Color.WHITE, 0.6), fade * (1.0 - phase)))

## 산탄, from the user's sample: an irregular pink crystal turning in 3D with one heavy cannon on
## its front aimed at the player — ringed barrel with vent slots and a bright bore; when it fires
## the muzzle bursts into rays and crystal pellets fly out with trails.
static func _shotgun(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var attack := float(enemy.get("attack", 1.0))
	var ready := clampf(1.0 - attack / 1.6, 0.0, 1.0)
	var fired := clampf((attack - 1.35) / 0.25, 0.0, 1.0)
	_floaters(canvas, glow, center, body, elapsed, colour, 5, 1.55, int(options.seed))
	NeonGem.draw(canvas, glow, center - facing * body * 0.18, body * 0.95, elapsed * 0.4, "large", int(options.seed), float(options.hit), colour)
	var kick := body * 0.12 * fired
	var base := center + facing * (body * 0.45 - kick)
	var half := body * 0.50
	var muzzle := _cylinder(canvas, glow, base, facing, body * 0.80, half, colour, 2, maxf(ready, fired))
	# Vent slots on the side of the barrel.
	var side := facing.orthogonal()
	var vents := PackedVector2Array()
	for k in 3:
		var y := (float(k) - 1.0) * half * 0.42
		vents.append(base + facing * body * 0.20 + side * y); vents.append(base + facing * body * 0.52 + side * y)
	canvas.draw_multiline(vents, colour.lerp(Color.WHITE, 0.55 + 0.4 * ready), maxf(1.2, half * 0.16), true)
	if fired > 0.0:
		# Muzzle burst: rays and crystal pellets with trails.
		for r in 9:
			var ray := facing.rotated((float(r) - 4.0) * 0.16)
			var length := body * (0.6 + 0.5 * float(r % 3) / 2.0) * fired
			canvas.draw_line(muzzle, muzzle + ray * length, Color(colour.lerp(Color.WHITE, 0.6), 0.8 * fired), 2.0, true)
		(glow.spots as Array).append([muzzle, body * 1.3 * fired, Color(colour.lerp(Color.WHITE, 0.5), 0.9 * fired)])
		for p in 5:
			var direction := facing.rotated((float(p) - 2.0) * 0.20)
			var at := muzzle + direction * body * (0.5 + 2.2 * (1.0 - fired))
			canvas.draw_line(at - direction * body * 0.7, at, Color(colour, 0.45 * fired), maxf(1.5, body * 0.10), true)
			NeonCut.gem(canvas, glow, at, body * 0.20, NeonCut.polygon(4, 1.0, Vector2(1.5, 0.8)), direction.angle(), colour, {"table": 0.4, "line": 0.7, "part": true})

## 프리즘, from the user's sample: a thick bevelled hexagon frame around a thinner inner one,
## turning with the prism angle, a violet crystal turning in 3D at the centre, and diamond
## crystals floating around.
static func _prism(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var angle := -Special.prism_angle(float(enemy.get("prism_age", enemy.get("age", 0.0))))
	for i in 6:
		var a := float(i) * TAU / 6.0 + elapsed * 0.3
		var bob := sin(elapsed * 1.5 + float(i) * 1.7) * body * 0.10
		var at := center + Vector2.from_angle(a) * body * 1.75 + Vector2(0, bob)
		NeonCut.gem(canvas, glow, at, body * (0.13 + 0.05 * float(i % 2)), NeonCut.polygon(4, 1.0, Vector2(0.7, 1.3)), 0.0, colour.lerp(Color.WHITE, 0.2), {"table": 0.35, "line": 0.7, "part": true})
	_hex_frame(canvas, glow, center, body * 1.32, body * 1.05, angle, colour)
	_hex_frame(canvas, glow, center, body * 0.86, body * 0.74, angle, colour.lerp(Color.WHITE, 0.15))
	NeonGem.draw(canvas, glow, center, body * 0.55, elapsed * 0.6, "large", int(options.seed), float(options.hit), Color(0.62, 0.40, 1.0))
	(glow.spots as Array).append([center, body * 1.1, Color(Color(0.62, 0.40, 1.0), 0.35)])

## A bevelled hexagonal frame between `outer` and `inner` radii: each side a trapezoid lit by how
## its outward face meets the star, inner and outer edges in neon.
static func _hex_frame(canvas: CanvasItem, glow: Dictionary, center: Vector2, outer: float, inner: float, angle: float, colour: Color) -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var outer_loop := PackedVector2Array()
	var inner_loop := PackedVector2Array()
	var middle := (outer + inner) * 0.5
	for i in 6:
		var a0 := angle + float(i) * TAU / 6.0
		var a1 := angle + float(i + 1) * TAU / 6.0
		var o0 := center + Vector2.from_angle(a0) * outer
		var o1 := center + Vector2.from_angle(a1) * outer
		var i0 := center + Vector2.from_angle(a0) * inner
		var i1 := center + Vector2.from_angle(a1) * inner
		var m0 := center + Vector2.from_angle(a0) * middle
		var m1 := center + Vector2.from_angle(a1) * middle
		var out := Vector2.from_angle((a0 + a1) * 0.5)
		var lit := clampf(0.5 + 0.5 * out.dot(NeonCut.LIGHT_2D), 0.0, 1.0)
		var top := colour.darkened(0.5).lerp(colour.lerp(Color.WHITE, 0.55), lit)
		var low := colour.darkened(0.65).lerp(colour.lerp(Color.WHITE, 0.15), 1.0 - lit)
		for corner: Vector2 in [o0, o1, m1, o0, m1, m0]:
			points.append(corner); colours.append(top)
		for corner: Vector2 in [m0, m1, i1, m0, i1, i0]:
			points.append(corner); colours.append(low)
		outer_loop.append(o0); inner_loop.append(i0)
	outer_loop.append(outer_loop[0]); inner_loop.append(inner_loop[0])
	NeonCut.triangles(canvas, points, colours)
	NeonCut.neon_loop(canvas, glow, outer_loop, colour, 1.8, 0.7)
	NeonCut.neon_loop(canvas, glow, inner_loop, colour, 1.2, 0.4)

