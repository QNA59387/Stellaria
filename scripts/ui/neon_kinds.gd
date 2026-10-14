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

## 지뢰 (공허 지뢰): a naval sea mine (user direction 2026-10-14) — a round red shell with a
## seam band and rivets, contact horns all round (stalks with glowing tips), turning slowly,
## and a warning light on top that blinks faster while it arms; the blast range fills in red.
static func _mine(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var warning := float(enemy.get("warning", 0.0))
	var arming := clampf(1.0 - warning / 0.35, 0.0, 1.0) if warning > 0.0 else 0.0
	if warning > 0.0:
		canvas.draw_circle(center, Special.MINE_RADIUS, Color(colour, 0.05 + 0.08 * arming))
		NeonCut.neon_loop(canvas, glow, NeonCut.circle(center, Special.MINE_RADIUS, 64), colour, 2.0)
		canvas.draw_arc(center, body + (Special.MINE_RADIUS - body) * arming, 0.0, TAU, 48, colour.lerp(Color.WHITE, 0.5), 3.0, true)
	var angle := turn * 0.35
	var blink := 1.0 if fposmod(elapsed * (6.0 if warning > 0.0 else 1.2), 1.0) < 0.45 else 0.2
	# Horns: drawn first, so the shell covers their roots.
	for i in 8:
		var out := Vector2.from_angle(angle + float(i) * TAU / 8.0)
		var root := center + out * body * 0.70
		var tip := center + out * body * 1.18
		var side := out.orthogonal() * body * 0.07
		var stalk := PackedVector2Array([root + side, tip + side * 0.8, tip - side * 0.8, root - side])
		var lit := clampf(0.5 + 0.5 * out.dot(NeonCut.LIGHT_2D), 0.0, 1.0)
		canvas.draw_colored_polygon(stalk, colour.darkened(0.6).lerp(colour.darkened(0.15), lit))
		canvas.draw_circle(tip, body * 0.11, colour.darkened(0.3).lerp(colour.lerp(Color.WHITE, 0.3), lit))
		canvas.draw_arc(tip, body * 0.11, 0.0, TAU, 12, colour.lerp(Color.WHITE, 0.45), 1.0, true)
		NeonCut.mote(canvas, glow, tip, maxf(0.8, body * 0.04), colour, 0.5 + 0.5 * blink * float(i % 2))
	NeonCut.gem(canvas, glow, center, body * 0.82, NeonCut.polygon(14), angle, colour, _with(options, {"table": 0.60}))
	# Seam band across the shell with rivets.
	var across := Vector2.from_angle(angle + PI * 0.5)
	var along := Vector2.from_angle(angle)
	canvas.draw_line(center - across * body * 0.78, center + across * body * 0.78, colour.darkened(0.55), maxf(1.5, body * 0.10), true)
	canvas.draw_line(center - across * body * 0.78, center + across * body * 0.78, colour.lerp(Color.WHITE, 0.35), 1.0, true)
	for k in 5:
		canvas.draw_circle(center + across * body * (float(k) - 2.0) * 0.30 + along * body * 0.09, maxf(0.8, body * 0.035), colour.lerp(Color.WHITE, 0.5))
	# Warning light on top.
	var lamp := center + Vector2(0, -body * 0.32)
	canvas.draw_circle(lamp, body * 0.13, Color(1.0, 0.85, 0.8).lerp(colour, 1.0 - blink))
	(glow.spots as Array).append([lamp, body * (0.5 + 0.9 * blink), Color(colour, 0.35 + 0.45 * blink)])

## 산탄: a squat hexagonal turret gem that turns to the player with three plain barrels; the
## muzzles glow hotter before a shot, then flash, kick back and throw pellets.
static func _shotgun(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var across := facing.orthogonal()
	var attack := float(enemy.get("attack", 1.0))
	var ready := clampf(1.0 - attack / 1.6, 0.0, 1.0)
	var fired := clampf((attack - 1.35) / 0.25, 0.0, 1.0)
	var kick := 0.15 * fired
	for k in 3:
		var direction := facing.rotated((float(k) - 1.0) * 0.10)
		var side := direction.orthogonal() * body * 0.11
		var base := center + facing * body * 0.45 + across * (float(k) - 1.0) * body * 0.34
		var tip := base + direction * body * ((1.0 if k == 1 else 0.85) - kick)
		var barrel := PackedVector2Array([base + side, tip + side, tip - side, base - side])
		canvas.draw_colored_polygon(barrel, colour.darkened(0.62))
		var loop := PackedVector2Array(barrel)
		loop.append(barrel[0])
		canvas.draw_polyline(loop, colour.lerp(Color.WHITE, 0.30), 1.2, true)
		var heat := colour.lerp(Color(1.0, 0.85, 0.5), ready)
		canvas.draw_circle(tip, body * 0.08, heat.lerp(Color.WHITE, 0.5 * ready))
		(glow.spots as Array).append([tip, body * (0.22 + 0.4 * ready), Color(heat, 0.25 + 0.45 * ready)])
		if fired > 0.0:
			(glow.spots as Array).append([tip + direction * body * 0.3, body * 0.9 * fired, Color(1.0, 0.85, 0.6, 0.7 * fired)])
			for p in 3:
				var pellet := tip + direction.rotated((float(p) - 1.0) * 0.16) * body * (0.4 + 1.6 * (1.0 - fired))
				NeonCut.mote(canvas, glow, pellet, maxf(1.2, body * 0.06), colour, fired)
	NeonCut.gem(canvas, glow, center, body * 0.92, NeonCut.polygon(6, 1.0, Vector2(0.92, 1.08), PI / 6.0), facing.angle(), colour, _with(options, {"table": 0.52, "core": 0.14, "pulse": ready}))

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
