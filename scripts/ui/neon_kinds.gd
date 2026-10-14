extends RefCounted
## Neon looks for nine special meteors (user sample sheet 2026-10-14, "다음 운석 9종"):
## 방패 = 궤도 (23), 지뢰 = 공허 지뢰 (16), 산탄 = 산탄 (8), 광선 = 레이저 (9), 소환 = 중력 렌즈
## (15), 파동 = 충격파 (25), 증폭 = 증폭 (10), 프리즘 = 프리즘 (17), 부화 = 부화 (21).
## Each has its own cut-gem body (NeonCut), not the ordinary crystal (user direction
## 2026-10-14), with details and effects that say what it does. Only drawing changes;
## hitboxes, satellites and timings come from the rules.

const NeonCut = preload("res://scripts/ui/neon_cut.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")

const KINDS := [8, 9, 10, 15, 16, 17, 21, 23, 25]
const COLOUR := {
	23: Color(0.30, 0.86, 1.0),   # 방패: cyan
	16: Color(1.0, 0.26, 0.30),   # 지뢰: red (user direction)
	8: Color(1.0, 0.36, 0.46),    # 산탄: red-pink
	9: Color(0.56, 0.48, 1.0),    # 광선: blue-violet
	15: Color(0.32, 1.0, 0.56),   # 소환: green
	25: Color(1.0, 0.36, 0.86),   # 파동: magenta
	10: Color(0.72, 0.42, 1.0),   # 증폭: violet
	17: Color(0.42, 0.62, 1.0),   # 프리즘: blue
	21: Color(0.52, 0.96, 0.40),  # 부화: green
}
## How much of the circle each of the three shield plates covers (user direction 2026-10-14).
const SHIELD_ARC := deg_to_rad(110.0)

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

## 방패 (궤도): an octagonal core gem with a beating heart, guarded by three armoured shield
## plates, each covering 110 degrees and centred on one of the rules' satellites; energy runs
## along the plates and the shield range is a dotted ring.
static func _shield(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	NeonCut.dotted(canvas, NeonCut.circle(center, Special.SHIELD_RADIUS, 72), Color(colour, 0.30), 2.0)
	var pulse := 0.5 + 0.5 * sin(elapsed * 4.0)
	NeonCut.gem(canvas, glow, center, body * 0.66, NeonCut.polygon(8), turn * 0.4, colour, _with(options, {"table": 0.55, "core": 0.22, "pulse": pulse}))
	var satellites: Array = enemy.get("satellites", [])
	var light := NeonCut.LIGHT_2D
	for index in satellites.size():
		if float(satellites[index]) <= 0.0: continue
		var sat := Special.satellite_position(enemy, index)
		var at := Vector2(sat.x, sat.y)
		var mid_angle := (at - center).angle()
		var distance := center.distance_to(at)
		var thick := maxf(8.0, body * 0.30)
		var steps := 14
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in steps + 1:
			var a := mid_angle - SHIELD_ARC * 0.5 + SHIELD_ARC * float(i) / float(steps)
			outer.append(center + Vector2.from_angle(a) * (distance + thick * 0.5))
			inner.append(center + Vector2.from_angle(a) * (distance - thick * 0.5))
		# Two-tone plate: the outer half lit where it faces the star, the inner half darker.
		var spine := PackedVector2Array()
		for i in steps + 1: spine.append((outer[i] + inner[i]) * 0.5)
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		for i in steps:
			var out := Vector2.from_angle(mid_angle - SHIELD_ARC * 0.5 + SHIELD_ARC * (float(i) + 0.5) / float(steps))
			var lit := clampf(0.5 + 0.5 * out.dot(light), 0.0, 1.0)
			var top := colour.darkened(0.45).lerp(colour.lerp(Color.WHITE, 0.45), lit)
			var low := colour.darkened(0.70).lerp(colour.darkened(0.2), lit)
			for corner: Vector2 in [outer[i], outer[i + 1], spine[i + 1], outer[i], spine[i + 1], spine[i]]:
				points.append(corner); colours.append(top)
			for corner: Vector2 in [spine[i], spine[i + 1], inner[i + 1], spine[i], inner[i + 1], inner[i]]:
				points.append(corner); colours.append(low)
		NeonCut.triangles(canvas, points, colours)
		# Armour ribs, and energy running along the plate.
		var ribs := PackedVector2Array()
		for i in range(2, steps - 1, 3):
			ribs.append(inner[i]); ribs.append(outer[i])
		canvas.draw_multiline(ribs, colour.lerp(Color.WHITE, 0.35), 1.2, true)
		canvas.draw_polyline(spine, Color(colour.lerp(Color.WHITE, 0.3), 0.6), 1.0, true)
		var run := fposmod(elapsed * 0.8 + float(index) / 3.0, 1.0)
		var spark_at := spine[int(run * float(steps))]
		NeonCut.mote(canvas, glow, spark_at, maxf(1.5, thick * 0.18), colour, 1.0)
		var plate := PackedVector2Array(outer)
		for i in range(steps, -1, -1): plate.append(inner[i])
		plate.append(outer[0])
		NeonCut.neon_loop(canvas, glow, plate, colour, 1.8, 0.7)
		# Emitter node at the plate's centre (the satellite).
		NeonCut.gem(canvas, glow, at, maxf(4.0, sat.z * 0.75), NeonCut.polygon(4), mid_angle, colour.lerp(Color.WHITE, 0.2), _with(options, {"table": 0.4, "line": 0.8, "part": true}))
	var charge: float = clampf(1.0 - float(enemy.get("support_timer", Special.SHIELD_PERIOD)) / Special.SHIELD_PERIOD, 0.0, 1.0)
	canvas.draw_arc(center, maxf(body + 22.0, Special.SHIELD_RADIUS * charge), 0.0, TAU, 56, Color(colour, 0.45), 2.0, true)

## 지뢰 (공허 지뢰): an eight-point star gem turning slowly, a blinking hot core and warning
## lights on its tips; when it arms, the blast range fills in red.
static func _mine(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var warning := float(enemy.get("warning", 0.0))
	var arming := clampf(1.0 - warning / 0.35, 0.0, 1.0) if warning > 0.0 else 0.0
	if warning > 0.0:
		canvas.draw_circle(center, Special.MINE_RADIUS, Color(colour, 0.05 + 0.08 * arming))
		NeonCut.neon_loop(canvas, glow, NeonCut.circle(center, Special.MINE_RADIUS, 64), colour, 2.0)
		canvas.draw_arc(center, body + (Special.MINE_RADIUS - body) * arming, 0.0, TAU, 48, colour.lerp(Color.WHITE, 0.5), 3.0, true)
	var blink := 1.0 if fposmod(elapsed * (6.0 if warning > 0.0 else 1.5), 1.0) < 0.5 else 0.25
	var angle := turn * 0.5
	var rim := NeonCut.gem(canvas, glow, center, body * 1.15, NeonCut.polygon(16, 0.55), angle, colour, _with(options, {"table": 0.42, "core": 0.16, "pulse": blink}))
	for i in range(0, rim.size(), 2):
		NeonCut.mote(canvas, glow, rim[i], maxf(1.2, body * 0.06), colour, blink)

## 산탄: a squat hexagonal turret gem that turns to the player, with three cut barrels and
## heavy muzzles; the muzzles heat before a shot, then flash, kick back and throw pellets.
static func _shotgun(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var angle := facing.angle()
	var attack := float(enemy.get("attack", 1.0))
	var ready := clampf(1.0 - attack / 1.6, 0.0, 1.0)
	var fired := clampf((attack - 1.35) / 0.25, 0.0, 1.0)
	var kick := 0.15 * fired
	for k in 3:
		var lateral := (float(k) - 1.0) * 0.40
		var length := (1.05 if k == 1 else 0.88) - kick
		var spread := (float(k) - 1.0) * 0.10
		var base := center + Vector2(0.45, lateral).rotated(angle) * body
		var direction := facing.rotated(spread)
		var tip := base + direction * body * length
		var barrel := [Vector2(0.0, -0.16), Vector2(length, -0.13), Vector2(length, 0.13), Vector2(0.0, 0.16)]
		NeonCut.gem(canvas, glow, base, body, barrel, angle + spread, colour.darkened(0.15), _with(options, {"table": 0.30, "hub": Vector2(length * 0.5, 0.0), "line": 0.7, "part": true}))
		var muzzle := [Vector2(-0.10, -0.24), Vector2(0.10, -0.20), Vector2(0.10, 0.20), Vector2(-0.10, 0.24)]
		NeonCut.gem(canvas, glow, tip, body, muzzle, angle + spread, colour, _with(options, {"table": 0.3, "hub": Vector2.ZERO, "line": 0.8, "part": true}))
		var heat := colour.lerp(Color(1.0, 0.85, 0.5), ready)
		canvas.draw_circle(tip + direction * body * 0.10, body * 0.09, heat.lerp(Color.WHITE, 0.4 * ready))
		(glow.spots as Array).append([tip + direction * body * 0.1, body * (0.25 + 0.5 * ready), Color(heat, 0.3 + 0.5 * ready)])
		if fired > 0.0:
			(glow.spots as Array).append([tip + direction * body * 0.35, body * 1.0 * fired, Color(Color(1.0, 0.85, 0.6), 0.75 * fired)])
			for p in 4:
				var pellet := tip + direction.rotated((float(p) - 1.5) * 0.16) * body * (0.4 + 1.6 * (1.0 - fired))
				NeonCut.mote(canvas, glow, pellet, maxf(1.2, body * 0.06), colour, fired)
	NeonCut.gem(canvas, glow, center, body * 0.92, NeonCut.polygon(6, 1.0, Vector2(0.92, 1.08), PI / 6.0), angle, colour, _with(options, {"table": 0.52, "core": 0.14, "pulse": ready}))

## 광선 (레이저): a long lens-shaped gem that points at its target with a glowing crystal lens at
## the nose; while it aims, energy streams into the lens; the beam is a neon column.
static func _beam(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var warning := float(enemy.get("warning", 0.0))
	var firing := float(enemy.get("laser", 0.0))
	var far := center + facing * 1600.0
	var nose := center + facing * body * 1.05
	if warning > 0.0:
		var pulse := 0.5 + 0.5 * sin(elapsed * 14.0)
		canvas.draw_line(nose, far, Color(colour, 0.18 + 0.15 * pulse), 10.0, true)
		canvas.draw_line(nose, far, Color(colour.lerp(Color.WHITE, 0.5), 0.8), 1.5, true)
	if firing > 0.0:
		var fade := clampf(firing / Special.LASER_DURATION, 0.0, 1.0)
		var width := 14.0 * (0.25 + 0.75 * fade)
		canvas.draw_line(nose, far, Color(colour, 0.25 * fade), width * 3.2, true)
		canvas.draw_line(nose, far, Color(colour, 0.9 * fade), width, true)
		canvas.draw_line(nose, far, Color(1, 1, 1, 0.96 * fade), maxf(1.0, width * 0.32), true)
		(glow.spots as Array).append([nose, body * 1.6 * fade, Color(colour.lerp(Color.WHITE, 0.4), 0.8 * fade)])
	var lens_shape := [Vector2(1.10, 0.0), Vector2(0.45, 0.50), Vector2(-0.55, 0.42), Vector2(-0.85, 0.0), Vector2(-0.55, -0.42), Vector2(0.45, -0.50)]
	NeonCut.gem(canvas, glow, center, body, lens_shape, facing.angle(), colour, _with(options, {"table": 0.55}))
	# Side fins.
	for side in [-1.0, 1.0]:
		var fin := [Vector2(0.15, 0.45 * side), Vector2(-0.35, 0.80 * side), Vector2(-0.55, 0.42 * side)]
		NeonCut.gem(canvas, glow, center, body, fin, facing.angle(), colour.darkened(0.1), _with(options, {"table": 0.3, "hub": Vector2(-0.25, 0.55 * side), "line": 0.7, "part": true}))
	var charge := 1.0 if firing > 0.0 else (0.55 + 0.45 * sin(elapsed * 14.0) if warning > 0.0 else 0.25)
	NeonCut.gem(canvas, glow, nose - facing * body * 0.12, body * 0.26, NeonCut.polygon(6), facing.angle(), colour.lerp(Color.WHITE, 0.3 * charge), _with(options, {"table": 0.45, "core": 0.45, "pulse": charge, "line": 0.8}))
	if warning > 0.0:
		for i in 6:
			var phase := fposmod(elapsed * 2.5 + float(i) / 6.0, 1.0)
			var from_angle := facing.angle() + PI + (float(i) - 2.5) * 0.45
			var at := nose + Vector2.from_angle(from_angle) * body * (1.6 - 1.5 * phase)
			NeonCut.mote(canvas, glow, at, maxf(1.0, body * 0.05), colour, phase)

## 소환 (중력 렌즈): a rounded ten-sided gem with a swirling portal at its centre, five small cut
## gems circling it on a dotted orbit with faint trails, and the pull range as a dotted ring.
static func _summoner(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	NeonCut.dotted(canvas, NeonCut.circle(center, Special.LENS_RADIUS, 96), Color(colour, 0.20), 1.5)
	var orbit := body * 1.75
	NeonCut.dotted(canvas, NeonCut.circle(center, orbit, 48), Color(colour, 0.45), 1.5)
	NeonCut.gem(canvas, glow, center, body * 0.85, NeonCut.polygon(10), turn * 0.3, colour, _with(options, {"table": 0.62}))
	# Portal: rings turning inward.
	for k in 3:
		var r := body * (0.42 - 0.11 * float(k))
		var start := elapsed * (2.0 + float(k)) * (1.0 if k % 2 == 0 else -1.0)
		canvas.draw_arc(center, r, start, start + TAU * 0.7, 20, colour.lerp(Color.WHITE, 0.3 + 0.2 * float(k)), 1.6, true)
	(glow.spots as Array).append([center, body * 0.9, Color(colour, 0.55)])
	for i in 5:
		var angle := elapsed * 0.9 + float(i) * TAU / 5.0
		var at := center + Vector2.from_angle(angle) * orbit
		var trail := NeonCut.circle(center, orbit, 8, angle - 0.55, angle)
		canvas.draw_polyline(trail, Color(colour, 0.45), 2.0, true)
		NeonCut.gem(canvas, glow, at, body * 0.26, NeonCut.polygon(4, 1.0, Vector2(1.3, 0.85)), angle + PI * 0.5, colour, _with(options, {"table": 0.4, "line": 0.7, "seed": int(options.seed) + i}))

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

## 프리즘: a hexagonal gem turning with the prism angle inside nested neon hexagons, with
## diamonds at the outer corners and a faint split of colours along its rim.
static func _prism(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var angle := -Special.prism_angle(float(enemy.get("prism_age", enemy.get("age", 0.0))))
	for level in 2:
		var size := body * (1.30 - 0.18 * float(level))
		var spin := angle * (1.0 if level == 0 else -0.6)
		var hexagon := PackedVector2Array()
		for i in 7: hexagon.append(center + Vector2.from_angle(spin + float(i) * TAU / 6.0) * size)
		NeonCut.neon_loop(canvas, glow, hexagon, colour.lerp(Color.WHITE, 0.15 * float(level)), 2.0 - 0.6 * float(level), 0.7)
	# Colour split: red and cyan copies of the outer hexagon, slightly offset.
	for split: Array in [[Color(1.0, 0.3, 0.5), Vector2(1.5, 0)], [Color(0.3, 0.9, 1.0), Vector2(-1.5, 0)]]:
		var copy := PackedVector2Array()
		for i in 7: copy.append(center + split[1] + Vector2.from_angle(angle + float(i) * TAU / 6.0) * body * 1.30)
		canvas.draw_polyline(copy, Color(split[0], 0.35), 1.0, true)
	NeonCut.gem(canvas, glow, center, body * 0.95, NeonCut.polygon(6), angle, colour, _with(options, {"table": 0.55, "core": 0.18, "pulse": 0.5 + 0.5 * sin(elapsed * 2.4)}))
	for i in 6:
		var out := Vector2.from_angle(angle + float(i) * TAU / 6.0)
		NeonCut.gem(canvas, glow, center + out * body * 1.6, body * 0.14, NeonCut.polygon(4, 1.0, Vector2(1.6, 1.0)), out.angle(), colour.lerp(Color.WHITE, 0.3), _with(options, {"table": 0.4, "line": 0.7}))

## 부화: an egg-shaped gem with glowing pods on its shell (one fewer per hatch), cracks that
## spread as hatching nears, and the hatch timer as a neon arc.
static func _hatcher(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var tilt := sin(elapsed * 1.2 + float(options.seed)) * 0.15
	var egg := []
	for i in 12:
		var a := float(i) * TAU / 12.0
		egg.append(Vector2(cos(a) * 0.80, sin(a) * (1.0 if sin(a) < 0.0 else 0.88)))
	NeonCut.gem(canvas, glow, center, body * 1.02, egg, tilt - PI * 0.5, colour.darkened(0.1), _with(options, {"table": 0.58}))
	var hatched := int(enemy.get("hatch_count", 0))
	var progress := clampf(1.0 - float(enemy.get("attack", 5.625)) / 5.625, 0.0, 1.0) if hatched < 3 else 0.0
	# Cracks grow with the hatch timer.
	var cracks := PackedVector2Array()
	for c in 3:
		var a := float(c) * TAU / 3.0 + 0.5
		var point := center
		for step in 3:
			var next := point + Vector2.from_angle(a + 0.6 * sin(float(step) * 2.0 + float(c))) * body * 0.28 * progress
			cracks.append(point); cracks.append(next)
			point = next
	if progress > 0.05: canvas.draw_multiline(cracks, colour.lerp(Color.WHITE, 0.7), 1.3, true)
	var pulse := 0.5 + 0.5 * sin(elapsed * (4.0 + 6.0 * progress) + float(options.seed))
	for marker in range(maxi(0, 3 - hatched)):
		var at := center + Vector2.from_angle(tilt + float(marker) * TAU / 3.0 - PI * 0.5) * body * 0.50
		canvas.draw_circle(at, body * 0.21, Color(0.08, 0.18, 0.07))
		canvas.draw_arc(at, body * 0.21, 0.0, TAU, 20, colour.lerp(Color.WHITE, 0.35), 1.8, true)
		canvas.draw_circle(at, body * (0.09 + 0.04 * pulse), colour.lerp(Color.WHITE, 0.65))
		(glow.spots as Array).append([at, body * 0.7, Color(colour, 0.35 + 0.3 * pulse)])
	if hatched < 3:
		canvas.draw_arc(center, body + 12.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 40, colour, 3.0, true)
		(glow.loops as Array).append([NeonCut.circle(center, body + 12.0, 40, -PI * 0.5, -PI * 0.5 + TAU * maxf(progress, 0.01)), colour, 0.5])
