extends RefCounted
## Neon looks for nine more special meteors (user sample sheet 2026-10-14, "다음 운석 9종"):
## 방패 = 궤도 (23), 지뢰 = 공허 지뢰 (16), 산탄 = 산탄 (8), 광선 = 레이저 (9), 소환 = 중력 렌즈
## (15), 파동 = 충격파 (25), 증폭 = 증폭 (10), 프리즘 = 프리즘 (17), 부화 = 부화 (21).
## Each is a tumbling neon crystal (NeonGem) in its own colour with the parts that say what it
## does. Only drawing changes; hitboxes, satellites and timings come from the rules as before.

const NeonGem = preload("res://scripts/ui/neon_gem.gd")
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

## Draws one of KINDS. `body` is the drawn radius (hitbox radius times the draw scale), `aim`
## where it looks (the player, or its target), `enemy` the rules' record for state.
static func draw(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, aim: Vector2, hit: float) -> void:
	var kind := int(enemy.kind)
	var seed_value := int(enemy.id)
	var colour := colour_of(kind)
	var bright := colour.lerp(Color.WHITE, 0.6 * hit)
	match kind:
		23: _shield(canvas, glow, enemy, center, body, turn, elapsed, bright, seed_value, hit)
		16: _mine(canvas, glow, enemy, center, body, turn, elapsed, bright, seed_value, hit)
		8: _shotgun(canvas, glow, enemy, center, body, turn, elapsed, aim, bright, seed_value, hit)
		9: _beam(canvas, glow, enemy, center, body, turn, elapsed, aim, bright, seed_value, hit)
		15: _summoner(canvas, glow, center, body, turn, elapsed, bright, seed_value, hit)
		25: _wave(canvas, glow, center, body, turn, elapsed, bright, seed_value, hit)
		10: _amplifier(canvas, glow, center, body, turn, elapsed, bright, seed_value, hit)
		17: _prism(canvas, glow, enemy, center, body, elapsed, bright, seed_value, hit)
		21: _hatcher(canvas, glow, enemy, center, body, turn, elapsed, bright, seed_value, hit)

static func _crystal(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, turn: float, colour: Color, seed_value: int, hit: float) -> void:
	NeonGem.draw(canvas, glow, center, radius, turn, "large", seed_value, hit, colour)

## A closed neon line: crisp line with a hot core, and its glow.
static func _neon_loop(canvas: CanvasItem, glow: Dictionary, loop: PackedVector2Array, colour: Color, width: float, glow_scale: float) -> void:
	canvas.draw_polyline(loop, colour.lerp(Color.WHITE, 0.2), width, true)
	canvas.draw_polyline(loop, colour.lerp(Color.WHITE, 0.75), maxf(0.6, width * 0.4), true)
	(glow.loops as Array).append([loop, colour, glow_scale])

static func _circle(center: Vector2, radius: float, points: int = 40, from: float = 0.0, to: float = TAU) -> PackedVector2Array:
	var circle := PackedVector2Array()
	for i in points + 1: circle.append(center + Vector2.from_angle(lerpf(from, to, float(i) / float(points))) * radius)
	return circle

## A filled, lit plate: `outline` filled with a gradient from `inner` corners to the rest, then
## a neon rim.
static func _plate(canvas: CanvasItem, glow: Dictionary, outline: PackedVector2Array, colour: Color, alpha: float, width: float) -> void:
	canvas.draw_colored_polygon(outline, Color(colour.darkened(0.35), alpha))
	var loop := PackedVector2Array(outline)
	loop.append(outline[0])
	_neon_loop(canvas, glow, loop, colour, width, 0.6)

## 방패 (궤도): the crystal guarded by three curved shield plates, one at each satellite (the
## sample's six segments joined in pairs), and the shield range as a dotted neon ring.
static func _shield(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, seed_value: int, hit: float) -> void:
	var range_ring := _circle(center, Special.SHIELD_RADIUS, 72)
	_dotted(canvas, range_ring, Color(colour, 0.35), 2.0)
	_crystal(canvas, glow, center, body * 0.70, turn, colour, seed_value, hit)
	var satellites: Array = enemy.get("satellites", [])
	for index in satellites.size():
		if float(satellites[index]) <= 0.0: continue
		var sat := Special.satellite_position(enemy, index)
		var at := Vector2(sat.x, sat.y)
		var angle := (at - center).angle()
		var distance := center.distance_to(at)
		var thick := maxf(9.0, sat.z * 2.0)
		var span := 0.95
		var plate := PackedVector2Array()
		for i in 9: plate.append(center + Vector2.from_angle(angle - span * 0.5 + span * float(i) / 8.0) * (distance + thick * 0.5))
		for i in 9: plate.append(center + Vector2.from_angle(angle + span * 0.5 - span * float(i) / 8.0) * (distance - thick * 0.5))
		_plate(canvas, glow, plate, colour, 0.75, 1.6)
		# The seam where the two segments were joined.
		canvas.draw_line(center + Vector2.from_angle(angle) * (distance - thick * 0.5), center + Vector2.from_angle(angle) * (distance + thick * 0.5), colour.lerp(Color.WHITE, 0.6), 1.2, true)
	var charge: float = clampf(1.0 - float(enemy.get("support_timer", Special.SHIELD_PERIOD)) / Special.SHIELD_PERIOD, 0.0, 1.0)
	canvas.draw_arc(center, maxf(body + 22.0, Special.SHIELD_RADIUS * charge), 0.0, TAU, 56, Color(colour, 0.55), 2.0, true)

static func _dotted(canvas: CanvasItem, ring: PackedVector2Array, colour: Color, width: float) -> void:
	var dashes := PackedVector2Array()
	for i in range(0, ring.size() - 1, 2):
		dashes.append(ring[i]); dashes.append(ring[i + 1])
	canvas.draw_multiline(dashes, colour, width, true)

## 지뢰 (공허 지뢰): a red crystal bristling with spikes around a hot pulsing core, with the
## blast radius shown as it arms.
static func _mine(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, seed_value: int, hit: float) -> void:
	var warning := float(enemy.get("warning", 0.0))
	if warning > 0.0:
		var arming := clampf(1.0 - warning / 0.35, 0.0, 1.0)
		canvas.draw_circle(center, Special.MINE_RADIUS, Color(colour, 0.05 + 0.06 * arming))
		_neon_loop(canvas, glow, _circle(center, Special.MINE_RADIUS, 64), colour, 2.0, 0.6)
		canvas.draw_arc(center, body + (Special.MINE_RADIUS - body) * arming, 0.0, TAU, 48, colour.lerp(Color.WHITE, 0.5), 3.0, true)
	var spin := turn * 0.6
	for i in 8:
		var angle := spin + float(i) * TAU / 8.0
		var out := Vector2.from_angle(angle)
		var length := body * (1.45 if i % 2 == 0 else 1.22)
		var spike := PackedVector2Array([center + out * length, center + out.rotated(0.30) * body * 0.72, center + out.rotated(-0.30) * body * 0.72])
		var lit := clampf(0.5 + 0.5 * out.dot(Vector2(0.7071, -0.7071)), 0.0, 1.0)
		canvas.draw_colored_polygon(spike, colour.darkened(0.5).lerp(colour.lerp(Color.WHITE, 0.4), lit))
		var spike_loop := PackedVector2Array(spike)
		spike_loop.append(spike[0])
		canvas.draw_polyline(spike_loop, colour.lerp(Color.WHITE, 0.35), 1.2, true)
		(glow.spots as Array).append([center + out * length, body * 0.35, Color(colour, 0.35)])
	_crystal(canvas, glow, center, body * 0.82, turn, colour, seed_value, hit)
	var pulse := 0.5 + 0.5 * sin(elapsed * 6.0 + float(seed_value))
	canvas.draw_circle(center, body * (0.20 + 0.06 * pulse), colour.lerp(Color.WHITE, 0.8))
	(glow.spots as Array).append([center, body * (1.1 + 0.4 * pulse), Color(colour, 0.5)])

## 산탄: a crystal carrying a three-barrel gun aimed at the player, muzzles glowing hotter as
## it gets ready to fire, with a muzzle flash and pellets just after a shot.
static func _shotgun(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, aim: Vector2, colour: Color, seed_value: int, hit: float) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var across := facing.orthogonal()
	var attack := float(enemy.get("attack", 1.0))
	var ready := clampf(1.0 - attack / 1.6, 0.0, 1.0)
	_crystal(canvas, glow, center, body * 0.86, turn, colour, seed_value, hit)
	# The gun mount: a dark collar on the front of the crystal.
	var mount := PackedVector2Array([center + facing * body * 0.30 + across * body * 0.72, center + facing * body * 0.78 + across * body * 0.62, center + facing * body * 0.78 - across * body * 0.62, center + facing * body * 0.30 - across * body * 0.72])
	_plate(canvas, glow, mount, colour.darkened(0.2), 0.95, 1.4)
	for k in 3:
		var spread := (float(k) - 1.0) * 0.12
		var barrel_dir := facing.rotated(spread)
		var side := barrel_dir.orthogonal()
		var base := center + facing * body * 0.65 + across * (float(k) - 1.0) * body * 0.36
		var tip := base + barrel_dir * body * (1.05 if k == 1 else 0.90)
		var w := body * 0.15
		var barrel := PackedVector2Array([base + side * w, tip + side * w, tip - side * w, base - side * w])
		canvas.draw_colored_polygon(barrel, colour.darkened(0.70))
		canvas.draw_line(base + side * w * 0.4, tip + side * w * 0.4, colour.lerp(Color.WHITE, 0.5), maxf(1.0, w * 0.25), true)
		var barrel_loop := PackedVector2Array(barrel)
		barrel_loop.append(barrel[0])
		canvas.draw_polyline(barrel_loop, colour.lerp(Color.WHITE, 0.3), 1.3, true)
		# Muzzle: a bright ring that heats up as the shot nears.
		var muzzle := PackedVector2Array([tip + side * w * 1.45, tip + side * w * 1.45 + barrel_dir * w * 0.9, tip - side * w * 1.45 + barrel_dir * w * 0.9, tip - side * w * 1.45])
		_plate(canvas, glow, muzzle, colour, 1.0, 1.4)
		canvas.draw_circle(tip + barrel_dir * w * 0.95, w * 0.55, colour.lerp(Color.WHITE, 0.3 + 0.7 * ready))
		(glow.spots as Array).append([tip, body * (0.30 + 0.45 * ready), Color(colour, 0.35 + 0.45 * ready)])
		if attack > 1.35:
			# Just fired: flash and pellets leaving the muzzle.
			var after := clampf((attack - 1.35) / 0.25, 0.0, 1.0)
			(glow.spots as Array).append([tip + barrel_dir * body * 0.25, body * 0.9 * after, Color(colour.lerp(Color.WHITE, 0.5), 0.7 * after)])
			for p in 3:
				var pellet := tip + barrel_dir.rotated((float(p) - 1.0) * 0.18) * body * (0.4 + 1.2 * (1.0 - after))
				canvas.draw_circle(pellet, maxf(1.2, body * 0.06), Color(colour.lerp(Color.WHITE, 0.6), after))

## 광선 (레이저): a crystal with a lens emitter on its front, glowing brighter while it aims;
## the warning and the beam are neon.
static func _beam(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, aim: Vector2, colour: Color, seed_value: int, hit: float) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var warning := float(enemy.get("warning", 0.0))
	var firing := float(enemy.get("laser", 0.0))
	var far := center + facing * 1600.0
	if warning > 0.0:
		var pulse := 0.5 + 0.5 * sin(elapsed * 14.0)
		canvas.draw_line(center, far, Color(colour, 0.20 + 0.15 * pulse), 9.0, true)
		canvas.draw_line(center, far, Color(colour.lerp(Color.WHITE, 0.5), 0.75), 1.5, true)
	if firing > 0.0:
		var fade := clampf(firing / Special.LASER_DURATION, 0.0, 1.0)
		var width := 14.0 * (0.25 + 0.75 * fade)
		canvas.draw_line(center, far, Color(colour, 0.25 * fade), width * 3.0, true)
		canvas.draw_line(center, far, Color(colour, 0.9 * fade), width, true)
		canvas.draw_line(center, far, Color(1, 1, 1, 0.96 * fade), maxf(1.0, width * 0.3), true)
	_crystal(canvas, glow, center, body * 0.88, turn, colour, seed_value, hit)
	# Emitter: prongs either side of a glowing lens on the front.
	var across := facing.orthogonal()
	var lens := center + facing * body * 0.95
	for side in [-1.0, 1.0]:
		var prong := PackedVector2Array([lens - facing * body * 0.45 + across * side * body * 0.32, lens + facing * body * 0.50 + across * side * body * 0.46, lens + facing * body * 0.50 + across * side * body * 0.30, lens + facing * body * 0.05 + across * side * body * 0.20])
		_plate(canvas, glow, prong, colour, 0.9, 1.2)
	var charge := 1.0 if firing > 0.0 else (0.6 + 0.4 * sin(elapsed * 14.0) if warning > 0.0 else 0.3)
	canvas.draw_circle(lens, body * 0.28, colour.lerp(Color.WHITE, 0.5 + 0.5 * charge))
	canvas.draw_arc(lens, body * 0.38, 0.0, TAU, 18, colour.lerp(Color.WHITE, 0.4), 1.5, true)
	(glow.spots as Array).append([lens, body * (0.6 + 0.9 * charge), Color(colour, 0.4 + 0.4 * charge)])

## 소환 (중력 렌즈): a crystal circled by five small crystals on a dotted orbit, with its pull
## range as a faint dotted ring.
static func _summoner(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, seed_value: int, hit: float) -> void:
	_dotted(canvas, _circle(center, Special.LENS_RADIUS, 96), Color(colour, 0.22), 1.5)
	var orbit := body * 1.75
	_dotted(canvas, _circle(center, orbit, 48), Color(colour, 0.55), 1.5)
	_crystal(canvas, glow, center, body * 0.82, turn, colour, seed_value, hit)
	for i in 5:
		var angle := elapsed * 0.9 + float(i) * TAU / 5.0
		NeonGem.draw(canvas, glow, center + Vector2.from_angle(angle) * orbit, body * 0.28, turn * 1.6 + float(i), "small", seed_value + i, hit, colour)

## 파동 (충격파): a crystal sending out ripples — rings that leave it continuously, grow and fade,
## each broken into arcs that turn as they spread — with the shock range shown while charging.
static func _wave(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, seed_value: int, hit: float) -> void:
	for k in 3:
		var phase := fposmod(elapsed * 0.7 + float(k) / 3.0, 1.0)
		var ring_radius := body * (1.0 + 1.3 * phase)
		var fade := (1.0 - phase) * (1.0 - phase)
		for arc in 4:
			var start := float(arc) * TAU / 4.0 + phase * 1.2 + float(k)
			var segment := _circle(center, ring_radius, 10, start, start + TAU / 4.0 * 0.62)
			canvas.draw_polyline(segment, Color(colour.lerp(Color.WHITE, 0.3), 0.9 * fade), 2.0 + 2.0 * (1.0 - phase), true)
			(glow.loops as Array).append([segment, Color(colour * fade, 1.0), 0.5])
	_crystal(canvas, glow, center, body * 0.86, turn, colour, seed_value, hit)

## 증폭: a crystal inside a glowing aura with sparks circling it.
static func _amplifier(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, seed_value: int, hit: float) -> void:
	var aura := body * 1.55
	canvas.draw_circle(center, aura, Color(colour, 0.10))
	_neon_loop(canvas, glow, _circle(center, aura, 48), colour, 1.6, 0.6)
	(glow.spots as Array).append([center, aura * 1.4, Color(colour, 0.25)])
	_crystal(canvas, glow, center, body * 0.86, turn, colour, seed_value, hit)
	for i in 6:
		var angle := elapsed * (1.6 + 0.1 * float(i)) + float(i) * TAU / 6.0
		var at := center + Vector2.from_angle(angle) * aura * (0.92 + 0.08 * sin(elapsed * 3.0 + float(i)))
		canvas.draw_circle(at, maxf(1.2, body * 0.07), colour.lerp(Color.WHITE, 0.8))
		(glow.spots as Array).append([at, body * 0.35, Color(colour, 0.5)])

## 프리즘: nested neon hexagons turning with the prism angle, a crystal at the centre and
## diamonds at the outer corners.
static func _prism(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, seed_value: int, hit: float) -> void:
	var angle := -Special.prism_angle(float(enemy.get("prism_age", enemy.get("age", 0.0))))
	for level in 3:
		var size := body * (1.25 - 0.28 * float(level))
		var turn := angle * (1.0 if level % 2 == 0 else -0.6)
		var hexagon := PackedVector2Array()
		for i in 7: hexagon.append(center + Vector2.from_angle(turn + float(i) * TAU / 6.0) * size)
		if level == 0:
			var fill := PackedVector2Array(hexagon)
			fill.remove_at(6)
			canvas.draw_colored_polygon(fill, Color(colour.darkened(0.5), 0.55))
		_neon_loop(canvas, glow, hexagon, colour.lerp(Color.WHITE, 0.15 * float(level)), 2.2 - 0.5 * float(level), 0.7)
	for i in 6:
		var at := center + Vector2.from_angle(angle + float(i) * TAU / 6.0) * body * 1.55
		var d := body * 0.12
		var out := Vector2.from_angle(angle + float(i) * TAU / 6.0)
		canvas.draw_colored_polygon(PackedVector2Array([at + out * d * 1.6, at + out.orthogonal() * d, at - out * d * 1.6, at - out.orthogonal() * d]), colour.lerp(Color.WHITE, 0.5))
	_crystal(canvas, glow, center, body * 0.48, elapsed * 0.6, colour, seed_value, hit)

## 부화: a crystal with glowing egg pods on its surface (one fewer per hatch), cracks between
## them, and the hatch timer as a neon arc.
static func _hatcher(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, seed_value: int, hit: float) -> void:
	_crystal(canvas, glow, center, body * 0.92, turn, colour.darkened(0.15), seed_value, hit)
	var hatched := int(enemy.get("hatch_count", 0))
	var pulse := 0.5 + 0.5 * sin(elapsed * 4.0 + float(seed_value))
	for marker in range(maxi(0, 3 - hatched)):
		var at := center + Vector2.from_angle(turn * 0.5 + float(marker) * TAU / 3.0) * body * 0.48
		canvas.draw_circle(at, body * 0.22, Color(0.10, 0.20, 0.08))
		canvas.draw_arc(at, body * 0.22, 0.0, TAU, 20, colour.lerp(Color.WHITE, 0.3), 1.8, true)
		canvas.draw_circle(at, body * (0.09 + 0.03 * pulse), colour.lerp(Color.WHITE, 0.6))
		(glow.spots as Array).append([at, body * 0.6, Color(colour, 0.35 + 0.25 * pulse)])
	if hatched < 3:
		var progress := clampf(1.0 - float(enemy.get("attack", 5.625)) / 5.625, 0.0, 1.0)
		canvas.draw_arc(center, body + 12.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 40, colour, 3.0, true)
