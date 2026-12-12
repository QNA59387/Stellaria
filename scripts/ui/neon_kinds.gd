extends RefCounted
const TriBatch = preload("res://scripts/ui/tri_batch.gd")
const RadialGradient = preload("res://scripts/ui/radial_gradient.gd")
## Neon looks for nine special meteors (user sample sheet 2026-10-14, "다음 운석 9종"):
## 방패 = 궤도 (23), 지뢰 = 공허 지뢰 (16), 산탄 = 산탄 (8), 광선 = 레이저 (9), 소환 = 중력 렌즈
## (15), 파동 = 충격파 (25), 증폭 = 증폭 (10), 프리즘 = 프리즘 (17), 부화 = 부화 (21).
## Each has its own cut-gem body (NeonCut), not the ordinary crystal (user direction
## 2026-10-14), with details and effects that say what it does. Only drawing changes;
## hitboxes, satellites and timings come from the rules.

const NeonCut = preload("res://scripts/ui/neon_cut.gd")
const NeonGem = preload("res://scripts/ui/neon_gem.gd")
const NeonSpecials = preload("res://scripts/ui/neon_specials.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const OBSERVER_P3_CORE: Texture2D = preload("res://assets/boss/observer_p3_core.svg")
const OBSERVER_P3_AURA: Texture2D = preload("res://assets/boss/observer_p3_aura.svg")
const OBSERVER_P3_WINGS: Texture2D = preload("res://assets/boss/observer_p3_wings.svg")
const OBSERVER_P3_PLATE: Texture2D = preload("res://assets/boss/observer_p3_plate.svg")

const INFECTED_COLOUR := Color("430769")
const INFECTED_DARK := Color("020107")
const INFECTED_MID := Color("190329")
const INFECTED_LIGHT := Color("7920ad")

const KINDS := [6, 7, 8, 9, 10, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26]
const COLOUR := {
	23: Color(0.30, 0.86, 1.0),   # 방패: cyan
	6: Color(0.78, 0.58, 1.0),    # 단발: lilac crystal, pink bolt
	7: Color(1.0, 0.45, 0.85),    # 연사: sharp pink crystal, spinning cannon
	12: Color(1.0, 0.50, 0.22),   # 폭발: cracked rock, molten seams
	13: Color(1.0, 0.40, 0.80),   # 성간 파쇄자: boss, ball of rock cells round a star
	14: Color(1.0, 0.35, 0.62),   # 종말의 관측자: boss, eye in rings
	18: Color(1.0, 0.40, 0.72),   # 맥동 성핵: spiked ball with a pulsing core
	19: Color(0.55, 0.68, 1.0),   # 시공 도약: ringed sphere
	26: Color(1.0, 0.30, 0.78),   # 절단자: giant cracked arrowhead
	15: Color(1.0, 0.74, 0.42),   # 중력 렌즈: black hole, warm glowing disc
	20: Color(0.62, 0.52, 1.0),   # 혜성: violet crystal, blue-white tail
	22: Color(1.0, 0.42, 0.74),   # 저격: pink
	24: Color(1.0, 0.82, 0.28),   # 보물: gold
	16: Color(1.0, 0.48, 0.48),   # 지뢰: red spikes on a violet ball
	8: Color(1.0, 0.36, 0.46),    # 산탄: red-pink
	9: Color(0.56, 0.48, 1.0),    # 광선: blue-violet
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
	TriBatch.begin(canvas)
	_draw_kind(canvas, glow, enemy, center, body, turn, elapsed, aim, hit)
	TriBatch.send(canvas) # all its shapes in one draw call (2026-10-29)

static func _draw_kind(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, aim: Vector2, hit: float) -> void:
	var kind := int(enemy.kind)
	# Boss visuals and their orbit collision share the same pausable clock.
	if kind in [13, 14]: elapsed = float(enemy.get("age", 0.0))
	var options := {"elapsed": elapsed, "seed": int(enemy.id), "hit": hit, "turn_hint": turn}
	var colour := colour_of(kind)
	if int(enemy.get("buff_stacks", 0)) > 0 and kind != 10: colour = Color("a855f7") # amplified: violet (world.gd BUFFED)
	if bool(enemy.get("infected",false)): colour = INFECTED_COLOUR
	match kind:
		23: _shield(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		15: _lens(canvas, glow, enemy, center, body, elapsed, colour, options)
		6: _single(canvas, glow, enemy, center, body, elapsed, aim, colour, options)
		7: _rapid(canvas, glow, enemy, center, body, elapsed, aim, colour, options)
		12: _blast(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		13: _crusher(canvas, glow, enemy, center, body, elapsed, colour, options)
		14: _observer(canvas, glow, enemy, center, body, elapsed, aim, colour, options)
		18: _pulse_core(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		19: _warp(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		26: _rush(canvas, glow, enemy, center, body, elapsed, aim, colour, options)
		20: _comet(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		22: _sniper(canvas, glow, enemy, center, body, turn, elapsed, aim, colour, options)
		24: _treasure(canvas, glow, center, body, turn, elapsed, colour, options)
		16: _mine(canvas, glow, enemy, center, body, turn, elapsed, colour, options)
		8: _shotgun(canvas, glow, enemy, center, body, elapsed, aim, colour, options)
		9: _beam(canvas, glow, enemy, center, body, elapsed, aim, colour, options)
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
	var pulse := 0.5 + 0.5 * sin(elapsed * 4.0)
	NeonGem.draw(canvas, glow, center, body * 0.60, turn, "small", int(options.seed), float(options.hit), colour)
	var satellites: Array = enemy.get("satellites", [])
	var thick := Special.plate_half_width(enemy) * 2.0
	var arc := Special.shield_arc(enemy)
	for index in satellites.size():
		if float(satellites[index]) <= 0.0: continue
		var sat := Special.satellite_position(enemy, index)
		var mid_angle := (Vector2(sat.x, sat.y) - center).angle()
		var distance := center.distance_to(Vector2(sat.x, sat.y))
		var steps := 10 # 16 until 2026-10-30 (perf): the plates are short arcs
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		# The ends are cut at a slant (the outer edge is longer than the inner one), like an armour plate.
		for i in steps + 1:
			var f := float(i) / float(steps)
			var a_out := mid_angle - arc * 0.5 + arc * f
			var a_in := mid_angle - arc * 0.43 + arc * 0.86 * f
			outer.append(center + Vector2.from_angle(a_out) * (distance + thick * 0.5))
			inner.append(center + Vector2.from_angle(a_in) * (distance - thick * 0.5))
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		for i in steps:
			var out := Vector2.from_angle(mid_angle - arc * 0.5 + arc * (float(i) + 0.5) / float(steps))
			var lit := clampf(0.5 + 0.5 * out.dot(NeonCut.LIGHT_2D), 0.0, 1.0)
			var top := colour.darkened(0.55).lerp(colour.lerp(Color.WHITE, 0.30), lit)
			var low := top.darkened(0.35)
			for corner: Vector2 in [outer[i], outer[i + 1], inner[i + 1], outer[i], inner[i + 1], inner[i]]:
				points.append(corner); colours.append(top if corner == outer[i] or corner == outer[i + 1] else low)
		NeonCut.triangles(canvas, points, colours)
		var plate := PackedVector2Array(outer)
		for i in range(steps, -1, -1): plate.append(inner[i])
		if NeonCut.capturing: NeonCut.captured.append(plate.duplicate()) # the plates belong to the aimed body (2026-10-21)
		plate.append(outer[0])
		NeonCut.neon_loop(canvas, glow, plate, colour, 1.6, 0.6)
		# The energy channel along the plate: a dark groove with a bright core, and data pulses running along it.
		var strip := PackedVector2Array()
		for i in steps + 1: strip.append(outer[i].lerp(inner[i], 0.5))
		var channel := strip.slice(1, steps)
		TriBatch.on(canvas).polyline(channel, Color(0.01, 0.03, 0.09, 0.9), maxf(2.4, thick * 0.30), false)
		TriBatch.on(canvas).polyline(channel, Color(colour.lerp(Color.WHITE, 0.35), 0.85), maxf(1.0, thick * 0.09), false)
		var head := 1 + int(fposmod(elapsed * 0.9 + float(index) * 0.37, 1.0) * float(steps - 2))
		for k in 4:
			var at_index := clampi(head - k, 1, steps - 1)
			TriBatch.on(canvas).circle(strip[at_index], maxf(1.0, thick * (0.15 - 0.03 * float(k))), Color(1.0, 1.0, 1.0, 0.95 - 0.22 * float(k)))
		(glow.spots as Array).append([strip[head], thick * 0.95, Color(colour, 0.38)])
		# Notches cut into the inner edge and a lamp at each slanted end.
		for i in range(2, steps - 1, 2):
			TriBatch.on(canvas).line(inner[i], inner[i].lerp(outer[i], 0.26), Color(colour.lerp(Color.WHITE, 0.55), 0.9), 1.3, false)
		for end_index in [0, steps]:
			var lamp: Vector2 = outer[end_index].lerp(inner[end_index], 0.45)
			TriBatch.on(canvas).circle(lamp, maxf(1.2, thick * 0.12), Color(1.0, 1.0, 1.0, 0.9))
			(glow.spots as Array).append([lamp, thick * 0.6, Color(colour, 0.35)])
		# Infected plates visibly crack after the first and second blocked shots.
		if bool(enemy.get("infected", false)):
			var cracks := 3 - int(satellites[index])
			for crack in cracks:
				var pivot := strip[clampi(5 + crack * 5, 1, strip.size() - 2)]
				var tangent := (strip[clampi(6 + crack * 5, 1, strip.size() - 1)] - strip[clampi(4 + crack * 5, 0, strip.size() - 2)]).normalized()
				var normal := tangent.orthogonal()
				TriBatch.on(canvas).polyline(PackedVector2Array([pivot - normal * thick * 0.38, pivot + tangent * thick * 0.12, pivot + normal * thick * 0.42]), Color(1.0, 0.78, 1.0, 0.95), 1.4, false)
	var charge: float = clampf(1.0 - float(enemy.get("support_timer", Special.SHIELD_PERIOD)) / Special.SHIELD_PERIOD, 0.0, 1.0)
	TriBatch.on(canvas).arc(center, maxf(body + 22.0, Special.SHIELD_RADIUS * charge), 0.0, TAU, 56, Color(colour, 0.40), 1.5, false)

## 파동 (충격파): a twelve-sided disc gem with engraved rings that throb, sending out ripples —
## rings that leave it continuously, broken into arcs that turn as they spread and fade.
static func _wave(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	# One ripple is released every second and lives 1.4 s (so each overlaps the next for 0.4 s); it
	# spreads from the body out to 1.55 body radii (smaller since 2026-10-20: it is only the idle sign of
	# the kind; the damaging wave is the world's own ring at its true radius).
	var rate := 1.0
	for k in 2:
		var age := fposmod(elapsed, 1.0) + float(k)
		if age >= 1.4: continue
		var phase := age / 1.4
		var ring_radius := body * (0.95 + 0.60 * (1.0 - pow(1.0 - phase, 2.0)))
		var fade := clampf((1.0 - phase) * 1.7, 0.0, 1.0)
		for arc in 3:
			var start := float(arc) * TAU / 3.0 + phase * 1.4 + float(k)
			var segment := NeonCut.circle(center, ring_radius, 12, start, start + TAU / 3.0 * 0.72)
			TriBatch.on(canvas).polyline(segment, Color(colour.lerp(Color.WHITE, 0.35), 0.95 * fade), 1.6 + 2.0 * (1.0 - phase), false)
			(glow.loops as Array).append([segment, Color(colour * fade, 1.0), 0.6])
	NeonGem.draw(canvas, glow, center, body * 0.80, turn, "medium", int(options.seed), float(options.hit), colour)
	var throb := 0.5 + 0.5 * sin(elapsed * rate * TAU)
	for k in 2:
		TriBatch.on(canvas).arc(center, body * (0.22 + 0.16 * float(k)) * (0.92 + 0.08 * throb), 0.0, TAU, 24, Color(colour.lerp(Color.WHITE, 0.55), 0.6 + 0.4 * throb), 1.4, false)
	(glow.spots as Array).append([center, body * (0.6 + 0.3 * throb), Color(colour, 0.5)])

## 증폭: a tall rhombus crystal standing in a glowing aura, sparks circling it and motes rising
## through the aura.
static func _amplifier(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var aura := body * 1.55
	TriBatch.on(canvas).circle(center, aura, Color(colour, 0.10))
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
	var infected := bool(enemy.get("infected", false))
	var total := Special.INFECTED_HATCH_TOTAL if infected else Special.hatch_total(enemy)
	var interval := Special.INFECTED_HATCH_INTERVAL if infected else Special.HATCH_INTERVAL
	# The infected hatcher reloads ten charges instead of permanently incrementing hatch_count.
	# Draw those ten live charges so the picture always agrees with what it can still summon.
	var hatched := maxi(0, total - int(enemy.get("infected_hatch_charges", total))) if infected else int(enemy.get("hatch_count", 0))
	var shift: Vector2 = center - Vector2(enemy.get("pos", center))
	var orbit := float(enemy.get("radius", body)) * 2.0
	if hatched < total:
		NeonCut.dotted(canvas, NeonCut.circle(center, orbit, 48), Color(colour, 0.40), 1.5)
	var tilt := sin(elapsed * 1.2 + float(options.seed)) * 0.15
	var due := clampf(1.0 - float(enemy.get("attack", interval)) / interval, 0.0, 1.0)
	# 집중 (2026-10-29): out of satellites it stands still and draws them back -- a loud picture so the player knows to strike now:
	# rings closing in, light streaming into the body, a hot core, and a flash as each satellite returns.
	if bool(enemy.get("focusing", false)):
		var flash := float(enemy.get("focus_flash", 0.0))
		var hot := colour.lerp(Color.WHITE, 0.55)
		for k in 3:
			var u := fposmod(elapsed * 1.6 + float(k) / 3.0, 1.0)
			var r := orbit * (2.6 - 2.0 * u)
			TriBatch.on(canvas).arc(center, r, 0.0, TAU, 64, Color(hot, 0.85 * (1.0 - u)), 3.0 + 3.0 * u, true)
		for k in 12:
			var a := float(k) * TAU / 12.0 + elapsed * 2.4
			var u := fposmod(elapsed * 2.2 + float(k) * 0.37, 1.0)
			var from := center + Vector2.from_angle(a) * orbit * (2.4 - 1.6 * u)
			var to := center + Vector2.from_angle(a) * orbit * (2.4 - 1.6 * u - 0.35)
			TriBatch.on(canvas).line(from, to, Color(hot, 0.9 * sin(u * PI)), 2.5, true)
		(glow.spots as Array).append([center, body * (3.2 + 0.6 * sin(elapsed * 14.0)), Color(colour, 0.65)])
		(glow.spots as Array).append([center, body * (1.6 + 1.6 * flash), Color(Color.WHITE, 0.35 + 0.5 * flash)])
		TriBatch.on(canvas).circle(center, body * (1.25 + 0.15 * sin(elapsed * 18.0)), Color(colour, 0.22 + 0.25 * flash))
		TriBatch.on(canvas).arc(center, body * 1.5, 0.0, TAU, 48, Color(Color.WHITE, 0.4 + 0.5 * flash), 2.0 + 4.0 * flash, true)
	# The body is a tall pointed crystal standing on its tip, ringed by a glowing aura; the next
	# shard to drop makes it pulse.
	TriBatch.on(canvas).circle(center, body * (1.15 + 0.08 * due), Color(colour, 0.07 + 0.08 * due))
	NeonGem.draw(canvas, glow, center, body * 0.95, elapsed * 0.5, "large", int(options.seed), float(options.hit), colour, [colour.darkened(0.62), colour.lerp(Color.WHITE, 0.7)], {"angle": tilt - PI * 0.5, "point": true, "stretch": Vector3(1.7, 0.85, 0.85), "taper": 0.55, "roll": 0.4})
	# The carried shards: pointed crystals turned outward on a dotted orbit. The next one to drop
	# charges (grows, brightens, throws sparks) and a beam links it to the body just before it falls.
	for index in range(hatched, total):
		var at: Vector2 = Vector2(enemy.get("pos", center)) + Vector2.from_angle(float(enemy.get("age", elapsed)) * 0.9 + float(index) * TAU / float(total)) * orbit + shift
		var next := index == hatched
		var charge := due if next else 0.0
		var flicker := (0.5 + 0.5 * sin(elapsed * 30.0)) * charge
		var direction := (at - center).angle()
		var size := body * (0.30 + 0.12 * charge * charge)
		NeonGem.draw(canvas, glow, at, size, direction + elapsed * 1.5, "small", int(options.seed) + index, 0.0, colour.lerp(Color.WHITE, 0.45 * flicker), [colour.darkened(0.62), colour.lerp(Color.WHITE, 0.75)], {"angle": direction, "point": true, "stretch": Vector3(1.9, 0.7, 0.7), "taper": 0.5, "roll": 0.5})
		if next and charge > 0.55:
			var strength := (charge - 0.55) / 0.45
			TriBatch.on(canvas).line(center, at, Color(colour.lerp(Color.WHITE, 0.5), 0.45 * strength), 1.5 + 2.0 * strength, false)
			(glow.spots as Array).append([at, body * (0.6 + 0.8 * strength), Color(colour, 0.55 * strength)])
			for k in 3:
				var spark := at + Vector2.from_angle(elapsed * 9.0 + float(k) * TAU / 3.0) * body * (0.32 + 0.1 * strength)
				NeonCut.mote(canvas, glow, spark, maxf(1.2, body * 0.05), colour, strength)
	# Just after one dropped (the timer has only just been reset): a ring and rays burst where it
	# was released, so each summon reads clearly.
	var burst := clampf((float(enemy.get("attack", 0.0)) - (interval - 0.45)) / 0.45, 0.0, 1.0)
	if hatched > 0 and burst > 0.0:
		var released_index := hatched - 1
		var from_at: Vector2 = Vector2(enemy.get("pos", center)) + Vector2.from_angle(float(enemy.get("age", elapsed)) * 0.9 + float(released_index) * TAU / float(total)) * orbit + shift
		var spread := 1.0 - burst
		TriBatch.on(canvas).arc(from_at, body * (0.3 + 1.1 * spread), 0.0, TAU, 32, Color(colour.lerp(Color.WHITE, 0.5), 0.9 * burst), 2.5, false)
		for k in 8:
			var ray := Vector2.from_angle(float(k) * TAU / 8.0 + 0.3)
			TriBatch.on(canvas).line(from_at + ray * body * 0.25, from_at + ray * body * (0.45 + 0.9 * spread), Color(colour.lerp(Color.WHITE, 0.6), 0.85 * burst), 2.0, false)
		(glow.spots as Array).append([from_at, body * (0.8 + spread), Color(colour, 0.6 * burst)])
	if hatched < total:
		TriBatch.on(canvas).arc(center, body + 9.0, -PI * 0.5, -PI * 0.5 + TAU * due, 40, colour, 2.5, false)


## Flat-shaded face colour: `normal` is 3D (z toward the viewer), lit by the star like the gems.
## A plain lit face: from a deep shade of `colour` to `colour` itself, never past it toward white.
static func _matte(colour: Color, normal: Vector3) -> Color:
	var lit := clampf(normal.normalized().dot(NeonCut.LIGHT.normalized()), 0.0, 1.0)
	return colour.darkened(0.6).lerp(colour, pow(lit, 0.9))

static func _face(colour: Color, normal: Vector3) -> Color:
	var dark := colour.darkened(0.55).lerp(Color(0.18, 0.05, 0.30), 0.30)
	var bright := colour.lerp(Color.WHITE, 0.28)
	return NeonCut._tone(dark, bright, normal.normalized().dot(NeonCut.LIGHT.normalized()))

## The cannon: cut like the crystals (see NeonGem.draw_barrel). `base` is where it leaves the body.
static func _cylinder(canvas: CanvasItem, glow: Dictionary, base: Vector3, axis: Vector3, length: float, half: float, colour: Color, palette: Array, bore: float, holes: int = 1, roll: float = 0.0) -> Vector2:
	return NeonGem.draw_barrel(canvas, glow, base, axis, length, half, colour, bore, palette, holes, roll)

## A real 3D spike: a cone whose axis points `dir` (z toward the viewer) from the surface of a
## ball of radius `ball` around `center`. Its round base shows as an ellipse, its sides are
## smooth-lit by their own normals and only the side facing the viewer is drawn.
## `matte`: plain lit faces in the spike's own colour (no white highlight, no rim light) -- the void mine's
## solid spikes (user request 2026-10-21: not see-through, no shine).
static func _spike(canvas: CanvasItem, glow: Dictionary, center: Vector2, ball: float, dir: Vector3, length: float, half: float, colour: Color, glowing: bool = true, opaque: bool = false, matte: bool = false) -> void:
	var axis := dir.normalized()
	var u := axis.cross(Vector3(0, 0, 1))
	if u.length() < 0.2: u = axis.cross(Vector3(1, 0, 0))
	u = u.normalized()
	var v := axis.cross(u).normalized()
	var root := axis * ball
	var tip3 := root + axis * length
	var hyp := sqrt(length * length + half * half)
	var segs := 14
	var ring: Array = []
	var norms: Array = []
	for k in segs + 1:
		var th := TAU * float(k) / float(segs)
		var radial := u * cos(th) + v * sin(th)
		ring.append(root + radial * half)
		norms.append(radial * (length / hyp) + axis * (half / hyp))
	var tip := center + Vector2(tip3.x, tip3.y)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var hull_points := PackedVector2Array([tip])
	for k in segs:
		hull_points.append(center + Vector2(ring[k].x, ring[k].y))
		var mid: Vector3 = (norms[k] + norms[k + 1]) * 0.5
		if mid.z < -0.1: continue
		points.append(tip); colours.append(_matte(colour, mid) if matte else _face(colour, mid).lightened(0.12))
		points.append(center + Vector2(ring[k].x, ring[k].y)); colours.append(_matte(colour, norms[k]) if matte else _face(colour, norms[k]))
		points.append(center + Vector2(ring[k + 1].x, ring[k + 1].y)); colours.append(_matte(colour, norms[k + 1]) if matte else _face(colour, norms[k + 1]))
	var hull := Geometry2D.convex_hull(hull_points)
	if NeonCut.capturing and hull.size() > 3:
		# A spike is solid body: the aimed enemy's contour includes it (user request 2026-10-20).
		var solid_part := PackedVector2Array(hull)
		solid_part.remove_at(solid_part.size() - 1)
		NeonCut.captured.append(solid_part)
	if opaque and hull.size() > 2 and not Geometry2D.triangulate_polygon(hull).is_empty():
		# Nothing may show through it: the whole silhouette in the shade first, the lit faces over it.
		TriBatch.on(canvas).polygon(hull, colour.darkened(0.55) if matte else _face(colour, Vector3(0.0, 0.25, 0.35)).darkened(0.12))
	NeonCut.triangles(canvas, points, colours)
	if hull.size() > 2:
		if glowing: NeonCut.neon_loop(canvas, glow, hull, colour, 1.4, 0.45)
		elif matte: TriBatch.on(canvas).polyline(hull, colour.darkened(0.35), 1.2, false)
		else: TriBatch.on(canvas).polyline(hull, colour.lerp(Color.WHITE, 0.25), 1.4, false)
	if glowing: (glow.spots as Array).append([tip, half * 1.1, Color(colour, 0.32)])

## A three-sided pyramid spike for the void mine: from a triangle base on the ball of radius `ball` to a point along `dir`. Each face is
## flat-lit in a pale red (2026-10-23), the three ridges glow and the tip has no cap. `twist` turns the base triangle about the axis.
static func _pyramid(canvas: CanvasItem, glow: Dictionary, center: Vector2, ball: float, dir: Vector3, length: float, half: float, twist: float, spike_colour: Color = Color(0.86, 0.08, 0.12)) -> void:
	var axis := dir.normalized()
	var u := axis.cross(Vector3(0, 0, 1))
	if u.length() < 0.2: u = axis.cross(Vector3(1, 0, 0))
	u = u.normalized()
	var v := axis.cross(u).normalized()
	var root := axis * ball
	var tip3 := root + axis * length
	var tip := center + Vector2(tip3.x, tip3.y)
	var base: Array[Vector3] = []
	for k in 3:
		var th := twist + TAU * float(k) / 3.0
		base.append(root + (u * cos(th) + v * sin(th)) * half)
	var hull_points := PackedVector2Array([tip])
	for b: Vector3 in base: hull_points.append(center + Vector2(b.x, b.y))
	var hull := Geometry2D.convex_hull(hull_points)
	if NeonCut.capturing and hull.size() > 3:
		var solid_part := PackedVector2Array(hull)
		solid_part.remove_at(solid_part.size() - 1)
		NeonCut.captured.append(solid_part)
	if hull.size() > 2 and not Geometry2D.triangulate_polygon(hull).is_empty(): TriBatch.on(canvas).polygon(hull, spike_colour.darkened(0.62))
	var faces: Array = []
	for k in 3:
		var a: Vector3 = base[k]
		var b: Vector3 = base[(k + 1) % 3]
		var normal := (a - tip3).cross(b - tip3).normalized()
		if normal.dot(axis) < 0.0: normal = -normal
		faces.append([a, b, normal, (a + b + tip3).z])
	faces.sort_custom(func(x: Array, y: Array) -> bool: return float(x[3]) < float(y[3]))
	for face: Array in faces:
		var normal: Vector3 = face[2]
		if normal.z < -0.15: continue
		var lit := clampf(normal.dot(NeonCut.LIGHT.normalized()), 0.0, 1.0)
		var shade := spike_colour.darkened(0.50).lerp(spike_colour.lerp(Color.WHITE, 0.28), pow(lit, 1.2))
		var a: Vector3 = face[0]
		var b: Vector3 = face[1]
		TriBatch.on(canvas).polygon(PackedVector2Array([tip, center + Vector2(a.x, a.y), center + Vector2(b.x, b.y)]), shade)
	for b3: Vector3 in base:
		var p := center + Vector2(b3.x, b3.y)
		TriBatch.on(canvas).line(p, tip, Color(spike_colour.lerp(Color.WHITE, 0.28), 0.85), 1.3, false)
	# No round cap on the tip (user request 2026-10-23); a soft glow remains.
	(glow.spots as Array).append([tip, half * 1.2, Color(spike_colour, 0.30)])

## Small faceted shards floating around a body, bobbing and turning.
static func _floaters(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, count: int, reach: float, seed_value: int) -> void:
	for i in count:
		var angle := float(i) * TAU / float(count) + float(seed_value % 7) * 0.4 + elapsed * 0.25
		var bob := sin(elapsed * 1.7 + float(i) * 2.1) * body * 0.08
		var at := center + Vector2.from_angle(angle) * body * reach * (0.9 + 0.2 * float(i % 3) / 2.0) + Vector2(0, bob)
		NeonGem.draw(canvas, glow, at, body * (0.10 + 0.04 * float(i % 3)), elapsed * 0.8 + float(i), "small", seed_value + i, 0.0, colour)

## Mini meteors kept close to a cannon-bearer: spread over the half of an ellipse behind and beside
## the body (the front is left clear for the barrel), bobbing a little, so a crowd of enemies
## stays readable. `rx` along the aim and `ry` across it are in body radii.
static func _orbiters(canvas: CanvasItem, glow: Dictionary, center: Vector2, facing: Vector2, body: float, elapsed: float, colour: Color, count: int, rx: float, ry: float, seed_value: int) -> void:
	var span := TAU * 0.62
	for i in count:
		var t := (float(i) + 0.5) / float(count) - 0.5
		var theta := PI + t * span + sin(elapsed * 0.8 + float(i) * 1.7) * 0.10
		var bob := 1.0 + 0.04 * sin(elapsed * 1.7 + float(i) * 2.1)
		var local := Vector2(cos(theta) * rx, sin(theta) * ry) * body * bob
		NeonGem.draw(canvas, glow, center + local.rotated(facing.angle()), body * (0.10 + 0.03 * float(i % 3)), elapsed * 0.8 + float(i), "small", seed_value + i, 0.0, colour)

## 공허 지뢰: a black crystal with a 3D spike standing on each of its faces (2026-10-22: the spikes are three-sided pyramids, black
## faces with glowing red ridges and red tips; the sea-mine redesign was rejected). The spikes are
## fixed to the crystal and turn with it, so spikes swing from the back to the front as it tumbles;
## the blast range shows in red as it arms.
static func _mine(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var mini := bool(enemy.get("infected_spawned_mine", false)) # a mini mine: the plain mine's look with violet spikes (2026-10-30 user)
	var infected := bool(enemy.get("infected", false))
	var red := INFECTED_LIGHT if infected else Color(1.0, 0.48, 0.48)
	var warning := float(enemy.get("warning", 0.0))
	var arming := 0.0
	if warning > 0.0:
		arming = clampf(1.0 - warning, 0.0, 1.0)
		var blast_radius := Special.mine_blast_radius(enemy)
		TriBatch.on(canvas).circle(center, blast_radius, Color(red, 0.05 + 0.08 * arming))
		NeonCut.neon_loop(canvas, glow, NeonCut.circle(center, blast_radius, 64), red, 2.0)
		TriBatch.on(canvas).arc(center, body + (blast_radius - body) * arming, 0.0, TAU, 48, red.lerp(Color.WHITE, 0.4), 3.0, false)
	var ball := body * 0.90
	var spin := NeonGem.spin_basis(int(options.seed), turn)
	var back: Array = []
	var front: Array = []
	for i in NeonGem.face_count():
		var data := NeonGem.face_data(i)
		var direction: Vector3 = spin * (data[0] as Vector3)
		(back if direction.z < 0.0 else front).append([direction, float(data[1]), float(i) * 0.7 + turn * 0.0])
	# Solid spikes (user request 2026-10-20: "0% transparency"): a deep saturated red whose lit faces stay
	# red instead of washing toward white, over an opaque silhouette; only the glow may be soft.
	var spike_red := Color("510b78") if infected else (Color("a64dff") if mini else Color(0.86, 0.08, 0.12))
	for item: Array in back:
		_pyramid(canvas, glow, center, ball * float(item[1]), item[0], body * 0.66, body * 0.22, float(item[2]), spike_red)
	# No glow for the body: the glow layer lies over the world, so its rim light and halo showed through
	# the spikes and made them look see-through (user report 2026-10-21).
	var shell := (INFECTED_COLOUR if infected else Color(0.62, 0.62, 0.78)).lerp(Color.WHITE, arming * 0.55)
	var mine_palette := [INFECTED_DARK.lerp(INFECTED_LIGHT, arming * 0.45), INFECTED_MID.lerp(INFECTED_LIGHT, arming * 0.55)] if infected else [Color(0.03, 0.03, 0.06).lerp(Color(0.88, 0.90, 1.0), arming), Color(0.46, 0.46, 0.56).lerp(Color.WHITE, arming)]
	NeonGem.draw(canvas, glow, center, ball, turn, "large", int(options.seed), float(options.hit), shell, mine_palette, {"halo": false})
	for item: Array in front:
		_pyramid(canvas, glow, center, ball * float(item[1]), item[0], body * 0.66, body * 0.22, float(item[2]), spike_red)
## 광선 (레이저): a round faceted violet body with a cannon mounted on the side that faces the
## target; the bore glows while it aims and the beam is a thin bright column with a white core.
static func _beam(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var warning := float(enemy.get("warning", 0.0))
	var firing := float(enemy.get("laser", 0.0))
	var infected := bool(enemy.get("infected", false))
	var beam_width: float = (body * 0.50 if infected else 11.0) * float(enemy.get("laser_width_mult", 1.0)) # wider on 어려움 / 불가능 (P4-01)
	var charge := 1.0 if firing > 0.0 else (0.55 + 0.45 * sin(elapsed * 14.0) if warning > 0.0 else 0.35)
	var radius := body * 0.88
	var violet: Color = INFECTED_LIGHT if infected else NeonGem.COLOUR["large"]
	var palette := [INFECTED_DARK, INFECTED_MID] if infected else [Color(0.34, 0.22, 0.64), NeonGem.FACE_LIT]
	# A face of the crystal looks along the aim and the cannon sits flat on it.
	var aim3 := Vector3(facing.x, facing.y, 0.30).normalized()
	NeonGem.draw(canvas, glow, center, radius, float(options.turn_hint), "large", int(options.seed), float(options.hit), Color(0, 0, 0, 0), palette, {"axis": aim3, "align": true, "halo": false})
	var face := Vector3(center.x, center.y, 0.0) + aim3 * (radius * NeonGem.face_reach() - radius * 0.05)
	var muzzle := _cylinder(canvas, glow, face, aim3, body * 0.55, body * 0.50, violet, [violet.darkened(0.62), violet.lerp(Color.WHITE, 0.45)], charge, 1, float(options.turn_hint) * 0.8)
	var far := muzzle + facing * 1600.0
	if warning > 0.0:
		var pulse := 0.5 + 0.5 * sin(elapsed * 14.0)
		TriBatch.on(canvas).line(muzzle, far, Color(colour, 0.18 + 0.15 * pulse), beam_width, false)
		TriBatch.on(canvas).line(muzzle, far, Color(colour.lerp(Color.WHITE, 0.5), 0.8), 1.5, false)
		for i in 6:
			var phase := fposmod(elapsed * 2.5 + float(i) / 6.0, 1.0)
			var at := muzzle + Vector2.from_angle(facing.angle() + (float(i) - 2.5) * 0.5) * body * (1.4 - 1.3 * phase)
			NeonCut.mote(canvas, glow, at, maxf(1.0, body * 0.05), colour, phase)
	if firing > 0.0:
		var fade := clampf(firing / float(enemy.get("laser_full", 0.08 if infected else Special.LASER_DURATION)), 0.0, 1.0)
		var width := beam_width * (0.25 + 0.75 * fade)
		TriBatch.on(canvas).line(muzzle, far, Color(colour, 0.25 * fade), width * 3.2, false)
		TriBatch.on(canvas).line(muzzle, far, Color(colour, 0.9 * fade), width, false)
		TriBatch.on(canvas).line(muzzle, far, Color(1, 1, 1, 0.96 * fade), maxf(1.0, width * 0.35), false)
		(glow.spots as Array).append([muzzle, body * 1.0 * fade, Color(colour, 0.5 * fade)])
		var side := facing.orthogonal()
		for i in 10:
			var phase := fposmod(elapsed * 1.8 + float(i) * 0.1, 1.0)
			var at := muzzle + facing * (40.0 + phase * 520.0) + side * width * (1.2 + 0.8 * sin(float(i) * 2.7)) * (1.0 if i % 2 == 0 else -1.0)
			TriBatch.on(canvas).rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(colour.lerp(Color.WHITE, 0.6), fade * (1.0 - phase)))

## 산탄, from the user's sample: an irregular pink cut gem facing the player with one heavy cannon on
## its front aimed at the player — ringed barrel with vent slots and a bright bore; when it fires
## the muzzle bursts into rays and crystal pellets fly out with trails.
static func _shotgun(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var infected := bool(enemy.get("infected", false))
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var attack := float(enemy.get("attack", 1.0))
	var ready := clampf(1.0 - attack / 1.6, 0.0, 1.0)
	var fired := clampf((attack - 1.35) / 0.25, 0.0, 1.0)
	# (The satellites that circled the shotgun were removed at the user's request, 2026-10-16.)
	# One medium crystal with the cannon on its front.
	var kick := body * 0.10 * fired
	var medium: Color = INFECTED_LIGHT if infected else NeonGem.COLOUR["medium"]
	var palette := [INFECTED_DARK, INFECTED_MID] if infected else [Color(0.42, 0.20, 0.40), Color(1.0, 0.82, 0.90)]
	# One medium crystal stretched along the aim with a single hexagonal barrel flat on its front
	# face; the muzzle has five small round holes. Pellets leave the holes in a 3D cone.
	var aim3 := Vector3(facing.x, facing.y, 0.75).normalized()
	var radius := body * 0.95
	var stretch := 1.5
	NeonGem.draw(canvas, glow, center, radius, float(options.turn_hint), "medium", int(options.seed), float(options.hit), Color(0, 0, 0, 0), palette, {"axis": aim3, "align": true, "stretch": Vector3(stretch, 0.95, 0.95), "halo": false})
	var face := Vector3(center.x, center.y, 0.0) + aim3 * (radius * stretch * NeonGem.face_reach() - radius * 0.05 - kick)
	var muzzle := _cylinder(canvas, glow, face, aim3, body * 0.50, body * 0.50, medium, [medium.darkened(0.62), medium.lerp(Color.WHITE, 0.45)], maxf(0.3, maxf(ready, fired)), 5, float(options.turn_hint) * 0.8)
	var perp := aim3.cross(Vector3(0, 0, 1)).normalized()
	var perp2 := aim3.cross(perp).normalized()
	var shots: Array = []
	for k in 5:
		var dir3 := aim3
		if k > 0:
			var ring := (perp * cos(float(k) * PI * 0.5 + 0.4) + perp2 * sin(float(k) * PI * 0.5 + 0.4)).normalized()
			dir3 = (aim3 * cos(0.45) + ring * sin(0.45)).normalized()
		var flat := Vector2(dir3.x, dir3.y)
		shots.append([muzzle, flat.normalized() if flat.length() > 0.2 else facing])
	if fired > 0.0:
		# Muzzle burst: rays and crystal pellets with trails.
		for r in 9:
			var ray := facing.rotated((float(r) - 4.0) * 0.16)
			var length := body * (0.6 + 0.5 * float(r % 3) / 2.0) * fired
			TriBatch.on(canvas).line(muzzle, muzzle + ray * length, Color(colour.lerp(Color.WHITE, 0.25), 0.7 * fired), 2.0, false)
		(glow.spots as Array).append([muzzle, body * 1.0 * fired, Color(colour, 0.5 * fired)])
		# The pellets are real hostile shots leaving the muzzle; nothing is drawn for them here.

static func _prism(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var angle := -Special.prism_angle(float(enemy.get("prism_age", enemy.get("age", 0.0))))
	for i in 5:
		var a := float(i) * TAU / 5.0 + elapsed * 0.3
		var bob := sin(elapsed * 1.5 + float(i) * 1.7) * body * 0.10
		var at := center + Vector2.from_angle(a) * body * 1.95 + Vector2(0, bob)
		NeonGem.draw(canvas, glow, at, body * (0.14 + 0.04 * float(i % 2)), elapsed * 0.9 + float(i), "small", i, 0.0, colour.lerp(Color.WHITE, 0.3), [], {"angle": PI * 0.5, "stretch": Vector3(1.6, 0.7, 0.7)})
	# Hexagonal ripples spread from the frame one after another (a new one every 1.2 s, each
	# living 1.6 s), turning a little as they go and fading, like the shockwave's rings.
	for k in 2:
		var age := fposmod(elapsed, 1.2) + float(k) * 1.2
		if age >= 1.6: continue
		var phase := age / 1.6
		var ring := PackedVector2Array()
		for corner in 7:
			ring.append(center + Vector2.from_angle(angle + 0.5 * phase + float(corner) * TAU / 6.0) * body * (1.55 + 0.75 * phase))
		var fade := (1.0 - phase) * (1.0 - phase)
		TriBatch.on(canvas).polyline(ring, Color(colour.lerp(Color.WHITE, 0.4), 0.85 * fade), 1.5 + 2.5 * (1.0 - phase), false)
		(glow.loops as Array).append([ring, Color(colour * fade, 1.0), 0.6])
	_hex_frame(canvas, glow, center, body * 1.50, body * 1.14, angle, colour)
	_hex_frame(canvas, glow, center, body * 0.96, body * 0.82, angle + 0.18 * sin(elapsed * 0.9), colour.lerp(Color.WHITE, 0.25))
	NeonGem.draw(canvas, glow, center, body * 0.58, elapsed * 0.9, "small", int(options.seed), float(options.hit), colour)
	(glow.spots as Array).append([center, body * 1.1, Color(colour, 0.30)])

## The prism's wave (user request 2026-10-15): the wave stays a hexagon, but seen in 3D it is a
## hexagonal band of SIX separate faces, one per side, like the side of a hexagonal block. Each side
## is a flat trapezoid face whose ends are mitred on the diagonals to the inner hexagon, so
## neighbours meet on a shared seam instead of overlapping. Each face is lit by how it faces the
## star (six different planes), has a depth wall, a bright lip, a glossy reflection sweeping along
## it (staggered per side) and a sky-blue glow. `edge` is one side (`a`..`b`, `tier` 0..2), `center`
## the prism. Call it for every edge with `layer` 0 first (all depth walls) and then with `layer` 1
## (all faces), so no wall is ever drawn over a neighbouring face. Fades out in the last second.
static func prism_edge(canvas: CanvasItem, glow: Dictionary, edge: Dictionary, center: Vector2, elapsed: float, layer: int = 1) -> void:
	TriBatch.begin(canvas)
	_prism_edge_shapes(canvas, glow, edge, center, elapsed, layer)
	TriBatch.send(canvas) # all its shapes in one draw call (2026-10-29)

static func _prism_edge_shapes(canvas: CanvasItem, glow: Dictionary, edge: Dictionary, center: Vector2, elapsed: float, layer: int = 1) -> void:
	var a: Vector2 = edge.a
	var b: Vector2 = edge.b
	var length := a.distance_to(b)
	var reach := a.distance_to(center)
	if length < 4.0 or reach < 6.0: return
	var tier := float(edge.tier)
	var width := minf(7.0 + 2.5 * tier, reach * 0.30)
	# The inner hexagon is the outer one pulled toward the centre by `width` (apothem), which puts
	# the inner corners on the same spokes as the outer ones.
	var shrink := maxf(0.2, (reach - width / 0.8660254) / reach)
	var a_in := center + (a - center) * shrink
	var b_in := center + (b - center) * shrink
	var depth := Vector2(-2.2, 4.2) * (1.0 + 0.25 * tier)
	var fade := clampf((Special.PRISM_LIFETIME - float(edge.age)) / 1.0, 0.0, 1.0)
	var sky := Color(0.45, 0.80, 1.0)
	var deep := Color(0.04, 0.16, 0.42)
	var ice := Color(0.86, 0.96, 1.0)
	if bool(edge.get("ally", false)): # a hacked 프리즘's ring (P1-10) in the hack violet
		sky = Color(0.74, 0.46, 1.0); deep = Color(0.20, 0.05, 0.40); ice = Color(0.95, 0.86, 1.0)
	# The face's outward normal decides its tone: six sides, six different planes.
	var outward := ((a + b) * 0.5 - center).normalized()
	var lit := clampf(0.5 + 0.5 * outward.dot(NeonCut.LIGHT_2D), 0.0, 1.0)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	if layer == 0:
		var wall_tone := deep.lerp(sky, 0.10 + 0.25 * lit)
		wall_tone.a = 0.95 * fade
		var corners := [a, b, b_in, a_in]
		# The bottom copy of the face, then the four walls joining it to the top.
		for corner: Vector2 in [a + depth, b + depth, b_in + depth, a + depth, b_in + depth, a_in + depth]:
			points.append(corner); colours.append(wall_tone.darkened(0.2))
		for i in 4:
			var p: Vector2 = corners[i]
			var q: Vector2 = corners[(i + 1) % 4]
			var tone := wall_tone.darkened(0.12 * float(i % 2))
			for corner: Vector2 in [p, q, q + depth, p, q + depth, p + depth]:
				points.append(corner); colours.append(tone)
		NeonCut.triangles(canvas, points, colours)
		return
	var face_tone := deep.lerp(sky, 0.30 + 0.70 * lit).lerp(ice, lit * lit * 0.55)
	# The face, a little brighter toward its outer edge (the lip catches the light).
	var lip := face_tone.lerp(Color.WHITE, 0.30)
	lip.a = 0.96 * fade
	var body := face_tone
	body.a = 0.94 * fade
	var inner_tone := body.darkened(0.12)
	var mid_a := a + (a_in - a) * 0.5
	var mid_b := b + (b_in - b) * 0.5
	for entry: Array in [[a, lip], [b, lip], [mid_b, body], [a, lip], [mid_b, body], [mid_a, body], [mid_a, body], [mid_b, body], [b_in, inner_tone], [mid_a, body], [b_in, inner_tone], [a_in, inner_tone]]:
		points.append(entry[0]); colours.append(entry[1])
	NeonCut.triangles(canvas, points, colours)
	# Glossy reflection: a slanted band sweeping along the face, staggered per side and tier.
	var along := (b - a) / length
	var sweep := fposmod(elapsed * 0.55 + float(int(edge.side)) * 0.16 + tier * 0.23, 1.0)
	if sweep < 0.45:
		var spot := sweep / 0.45
		var from_c := clampf(spot - 0.10, 0.0, 1.0)
		var to_c := clampf(spot + 0.06, 0.0, 1.0)
		var s0 := a.lerp(b, from_c)
		var s1 := a.lerp(b, to_c)
		var s0_in := a_in.lerp(b_in, from_c)
		var s1_in := a_in.lerp(b_in, to_c)
		var shine := PackedVector2Array([s0.lerp(s0_in, 0.15), s1.lerp(s1_in, 0.15), s1.lerp(s1_in, 0.95), s0.lerp(s0_in, 0.95)])
		# A sliver too thin to triangulate printed an error every frame in a crowd (CPU pass 2026-10-23).
		if to_c - from_c > 0.01 and Geometry2D.triangulate_polygon(shine).size() >= 3: TriBatch.on(canvas).polygon(shine, Color(1, 1, 1, 0.65 * sin(spot * PI) * fade))
	# Rim light: bright top edge, thinner lines on the inner edge and the wall's lower edge.
	TriBatch.on(canvas).line(a, b, Color(Color.WHITE, 0.95 * fade), 1.8, false)
	TriBatch.on(canvas).line(a_in, b_in, Color(ice, 0.55 * fade), 1.0, false)
	TriBatch.on(canvas).line(a + depth, b + depth, Color(sky, 0.7 * fade), 1.2, false)
	# The bloom is a straight line along the lip only: a closed outline with sharp turns made the wide
	# additive passes flare into spikes that stuck out of every corner of the wave.
	(glow.loops as Array).append([PackedVector2Array([a.lerp(b, 0.04), a.lerp(b, 0.96)]), Color(sky, fade), 0.45])
	(glow.spots as Array).append([(a + b) * 0.5 + (center - (a + b) * 0.5).normalized() * width * 0.5, maxf(width * 3.0, length * 0.35), Color(sky, 0.18 * fade)])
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
	if NeonCut.capturing: NeonCut.captured.append(outer_loop.duplicate())
	outer_loop.append(outer_loop[0]); inner_loop.append(inner_loop[0])
	NeonCut.triangles(canvas, points, colours)
	NeonCut.neon_loop(canvas, glow, outer_loop, colour.lerp(Color.WHITE, 0.3), 2.4, 0.8)
	NeonCut.neon_loop(canvas, glow, inner_loop, colour.lerp(Color.WHITE, 0.3), 1.8, 0.6)


## 보물: a big gold crystal with coloured gems circling it and sparkles twinkling round it.
static func _treasure(canvas: CanvasItem, glow: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var palette := [colour.darkened(0.72), colour.lerp(Color.WHITE, 0.62)]
	var gems := [Color(0.30, 0.90, 1.0), Color(1.0, 0.35, 0.75), Color(0.45, 1.0, 0.55), Color(0.72, 0.50, 1.0), Color(1.0, 0.60, 0.30)]
	for i in 5:
		var angle := float(i) * TAU / 5.0 + elapsed * 0.35
		var at := center + Vector2.from_angle(angle) * body * (1.45 + 0.08 * sin(elapsed * 2.0 + float(i)))
		NeonGem.draw(canvas, glow, at, body * 0.23, elapsed * 1.2 + float(i), "small", int(options.seed) + i, 0.0, gems[i])
	NeonGem.draw(canvas, glow, center, body * 0.98, turn, "large", int(options.seed), float(options.hit), colour, palette, {"twinkle": elapsed, "rainbow": elapsed})
	for i in 4:
		var twinkle := 0.5 + 0.5 * sin(elapsed * 3.0 + float(i) * 1.9)
		NeonCut.sparkle(canvas, glow, center + Vector2.from_angle(float(i) * 1.7 + 0.5) * body * 1.75, body * 0.22 * twinkle, colour)

## 혜성: a pointed, icy violet crystal with a hot blue-white heart and ice spikes swept back from
## it, flying head first. Its own streak is short and no wider than the body; the long trail is
## the damaging zone it leaves on the ground (drawn in world.gd, same width as the zone).
static func _comet(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var velocity := Vector2(enemy.get("velocity", Vector2.ZERO))
	var moving := velocity.length() > 40.0
	var heading := velocity.angle() if moving else 0.0
	var back := -Vector2.from_angle(heading)
	var side := back.orthogonal()
	# The head is a little wider than the trail it leaves (user request 2026-10-15: smaller comet).
	var r := body * 1.2
	var infected := bool(enemy.get("infected", false))
	var ice := Color("7924e8") if infected else Color(0.55, 0.82, 1.0)
	if moving:
		var streaks: Array = [[0.55, 2.8, Color(0.01, 0.02, 0.09, 0.58)], [0.36, 2.3, Color(0.14, 0.04, 0.38, 0.78)], [0.16, 1.7, Color(0.48, 0.08, 0.92, 0.96)]] if infected else [[0.55, 2.8, Color(0.30, 0.50, 1.0, 0.30)], [0.36, 2.3, Color(0.55, 0.78, 1.0, 0.50)], [0.16, 1.7, Color(0.95, 0.98, 1.0, 0.90)]]
		for layer: Array in streaks:
			TriBatch.on(canvas).polygon(PackedVector2Array([center + side * r * float(layer[0]), center - side * r * float(layer[0]), center + back * r * float(layer[1])]), layer[2])
	# Ice spikes streaming back behind the head (drawn first so the head covers their roots). They
	# flutter: each sways side to side and grows and shrinks out of step with the others.
	for k in 6:
		var spread := (float(k) - 2.5) * 0.30 + 0.12 * sin(elapsed * 5.0 + float(k) * 1.7)
		var dir := back.rotated(spread)
		var length := r * (1.15 + 0.38 * sin(elapsed * 7.0 + float(k) * 2.1))
		var lift := 0.45 * sin(elapsed * 4.0 + float(k) * 1.3)
		_spike(canvas, glow, center, r * 0.50, Vector3(dir.x, dir.y, lift), length, r * (0.12 + 0.03 * sin(elapsed * 6.0 + float(k))), ice, false)
	var palette := [Color("050713"), Color("35106f")] if infected else [Color(0.12, 0.08, 0.36), Color(0.86, 0.93, 1.0)]
	NeonGem.draw(canvas, glow, center, r, 0.0, "large", int(options.seed), float(options.hit), colour, palette, {"angle": heading, "point": true, "stretch": Vector3(1.55, 0.97, 0.97), "taper": 0.65, "roll": float(int(options.seed) % 6) + turn * 0.4, "halo": false})
	(glow.spots as Array).append([center, r * 1.5, Color(0.64, 0.18, 1.0, 0.36) if infected else Color(0.4, 0.62, 1.0, 0.30)])
## 저격: a sharp pink crystal with a long thin rifle barrel pointing at the target. While it
## aims the bore charges and a dashed sight line runs from the muzzle to the target with a shard
## riding at the end; a crosshair rings the body.
static func _sniper(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var warning := float(enemy.get("warning", 0.0))
	var pulse := 0.5 + 0.5 * sin(elapsed * 9.0)
	var aim3 := Vector3(facing.x, facing.y, 0.25).normalized()
	# (The three floating satellites were removed on 2026-10-21, user request.)
	var radius := body * 0.78
	var stretch := 1.6
	NeonGem.draw(canvas, glow, center, radius, 0.0, "large", int(options.seed), float(options.hit), colour, [colour.darkened(0.62), colour.lerp(Color.WHITE, 0.6)], {"axis": aim3, "point": true, "stretch": Vector3(stretch, 0.8, 0.8), "roll": 0.7, "halo": false})
	var nose := Vector3(center.x, center.y, 0.0) + aim3 * (radius * stretch * 0.95)
	var charge := (0.6 + 0.4 * pulse) if warning > 0.0 else 0.25
	var muzzle := NeonGem.draw_barrel(canvas, glow, nose - aim3 * radius * 0.25, aim3, body * 1.9, body * 0.11, colour, charge, [colour.darkened(0.62), colour.lerp(Color.WHITE, 0.5)], 1, 0.7)
	var strength := (0.75 + 0.25 * pulse) if warning > 0.0 else 0.35
	var reticle := Color(colour.lerp(Color.WHITE, 0.4), strength)
	TriBatch.on(canvas).arc(center, body * 1.30, 0.0, TAU, 48, reticle, 1.4, false)
	var ticks := PackedVector2Array()
	for k in 4:
		var d := Vector2.from_angle(float(k) * PI * 0.5 + PI * 0.25)
		ticks.append(center + d * body * 1.12); ticks.append(center + d * body * 1.50)
	TriBatch.on(canvas).multiline(ticks, reticle, 1.4, false)
	# (The dotted line in front of the muzzle was removed at the user's request, 2026-10-16.)
## 중력 렌즈: a black hole in the manner of a film still: a pitch-black shadow, a thin photon ring,
## a slanted accretion disc made of hundreds of fine glowing streaks (white-hot inside, orange, then
## dim brown outside; brighter on the side swinging toward us, with slow swirls), and the far side
## of the disc bent over and under the shadow as bright arcs. The pull is light: faint arms, beads
## and contracting rings. A dotted ring marks the pull range.
static func _lens(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var infected := bool(enemy.get("infected", false))
	NeonCut.dotted(canvas, NeonCut.circle(center, Special.LENS_RADIUS, 96), Color(colour, 0.16), 1.5)
	var hole := body * 0.74
	var feeding := float(enemy.get("feeding", 0.0))
	var spin := float(enemy.get("spin", elapsed * 1.6))
	if feeding > 0.01:
		# Feeding on shots: a few faint threads of the disc's own light drifting slowly inward and a soft
		# warm bloom round the shadow (user request 2026-10-22: calm, not fast flashy streaks).
		for k in 7:
			var cycle := fposmod(elapsed * 0.22 + float(k) / 7.0, 1.0)
			var a := float(k) * TAU / 7.0 + (1.0 - cycle) * 1.6 + spin * 0.1
			var r_now := lerpf(Special.LENS_RADIUS * 0.8, hole * 1.15, cycle)
			var r_prev := lerpf(Special.LENS_RADIUS * 0.8, hole * 1.15, maxf(0.0, cycle - 0.12))
			var fade := sin(cycle * PI)
			var feed_light := INFECTED_LIGHT if infected else Color(1.0, 0.85, 0.6)
			TriBatch.on(canvas).line(center + Vector2.from_angle(a + 0.3) * r_prev, center + Vector2.from_angle(a) * r_now, Color(colour.lerp(feed_light, 0.5), 0.28 * feeding * fade), 1.4, false)
		var feed_glow := INFECTED_COLOUR if infected else Color(1.0, 0.70, 0.40)
		_back_glow(glow, center, body * (2.4 + 0.4 * feeding), Color(feed_glow, 0.18 * feeding))
		(glow.spots as Array).append([center, body * (1.5 + 0.3 * feeding), Color(feed_glow.lerp(INFECTED_LIGHT if infected else Color.WHITE, 0.35), 0.14 * feeding)])
	# User request 2026-10-15: the lens was too flashy. Kept: the pull range, one contracting ring and
	# the black hole with its disc; removed: the three spiral arms with their beads, the side glows,
	# and most of the bent-light arcs and disc streaks.
	var phase := fposmod(elapsed * 0.45, 1.0)
	TriBatch.on(canvas).arc(center, lerpf(Special.LENS_RADIUS * 0.90, hole * 1.5, phase), 0.0, TAU, 72, Color(colour.lerp(Color.WHITE, 0.3), 0.22 * phase), 1.3, false)
	# It is a solid in space (user request 2026-10-18): the disc banks into its flight, opens and closes as it precesses, and its near half is drawn
	# bigger than its far half.
	var velocity := Vector2(enemy.get("velocity", Vector2.ZERO))
	var moving := clampf(velocity.length() / 70.0, 0.0, 1.0)
	var tilt := lerp_angle(-0.30, velocity.angle() * 0.55 - 0.30 * 0.45, moving * 0.8) + 0.10 * sin(elapsed * 0.5)
	var flatten := 0.26 + 0.12 * sin(elapsed * 0.65) + 0.10 * moving
	var hot := Color("8a31b3") if infected else Color(1.0, 0.96, 0.86)
	var amber := INFECTED_COLOUR if infected else Color(1.0, 0.62, 0.26)
	var ember := INFECTED_DARK if infected else Color(0.55, 0.20, 0.10)
	var streaks := 6 # 9 x 40 until 2026-10-30: 720 triangles a black hole, the heaviest meteor on the target CPU
	var segments := 28
	for half in 2:
		if half == 1:
			TriBatch.on(canvas).circle(center, hole, Color(0.0, 0.0, 0.01))
			# Bent light: the far side of the disc seen above and below the shadow.
			for k in 3:
				var f := float(k) / 2.0
				TriBatch.on(canvas).arc(center, hole * (1.05 + 0.16 * float(k)), PI * 1.02, PI * 1.98, 32, Color(hot.lerp(amber, f), (0.70 - 0.15 * float(k)) * (1.0 - 0.3 * f)), 2.0 - 0.3 * float(k), false)
			for k in 2:
				var f := float(k)
				TriBatch.on(canvas).arc(center, hole * (1.04 + 0.12 * float(k)), PI * 0.10, PI * 0.90, 28, Color(hot.lerp(amber, f), 0.45 - 0.15 * float(k)), 1.5, false)
			# The photon ring.
			var rim := NeonCut.circle(center, hole + 1.2, 64)
			var photon := Color("68118e") if infected else Color(1.0, 0.93, 0.78)
			var photon_core := Color("a048c4") if infected else Color(1.0, 0.97, 0.88)
			TriBatch.on(canvas).polyline(rim, Color(photon, 0.14 + 0.12 * feeding), 5.0 + 1.5 * feeding, false)
			TriBatch.on(canvas).polyline(rim, Color(photon_core, 0.95), 1.5 + 0.4 * feeding, false)
			(glow.loops as Array).append([rim, photon, 0.9])
			# A bright spot circling the photon ring.
			var orbit := spin * 1.4
			var spot := center + Vector2(cos(orbit), sin(orbit) * flatten * 1.8).rotated(tilt) * (hole + 1.2)
			TriBatch.on(canvas).circle(spot, 2.4, Color(photon_core, 0.95))
			(glow.spots as Array).append([spot, body * 0.35, Color(photon, 0.45)])
		for k in streaks:
			var mix := float(k) / float(streaks - 1)
			var radius_k := lerpf(1.10, 2.40, mix)
			var warm := hot.lerp(amber, clampf(mix * 2.2, 0.0, 1.0)).lerp(ember, clampf(mix * 2.0 - 1.0, 0.0, 1.0))
			var grain := 0.55 + 0.45 * sin(float(k) * 12.9 + 1.3)
			for j in segments:
				var a0 := TAU * float(j) / float(segments)
				var a1 := TAU * float(j + 1) / float(segments)
				var middle := (a0 + a1) * 0.5
				if (sin(middle) > 0.0) != (half == 1): continue
				# Brighter on the left (swinging toward us), slow swirls running round.
				var beam := 0.30 + 0.70 * (0.5 + 0.5 * cos(middle - PI))
				# Bright clumps ride round the disc, the inner streaks faster than the outer ones.
				var speed := 2.6 / pow(radius_k, 1.5)
				var swirl := 0.22 + 0.78 * pow(0.5 + 0.5 * cos(2.0 * (middle - spin * speed) + float(k) * 0.35), 2.0)
				var alpha := minf(1.0, pow(1.0 - mix, 1.35) * 0.80 * beam * swirl * (0.55 + 0.45 * grain) * (1.0 + 0.3 * feeding))
				var p0 := Vector2(cos(a0), sin(a0) * flatten).rotated(tilt) * body * radius_k * (1.0 + 0.16 * sin(a0))
				var p1 := Vector2(cos(a1), sin(a1) * flatten).rotated(tilt) * body * radius_k * (1.0 + 0.16 * sin(a1))
				TriBatch.on(canvas).line(center + p0, center + p1, Color(warm, alpha), 1.8 + 1.9 * (1.0 - mix), false)

## A direction round a trail cap at `angle` from `outward`, shortened along `outward` by `squash`.
static func _cap_direction(outward: Vector2, angle: float, squash: float) -> Vector2:
	var d := outward.rotated(angle)
	var along := d.dot(outward)
	return d - outward * along * (1.0 - squash)

## The comet's damage trail as one smooth streak of light. Each point is a circle of damage (radius
## * sqrt of its life ratio, plus 8.5 reach); a strip through them (shared edge vertices, so it
## holds together round a turn) is filled with a gradient across its width: white-hot in the
## middle, then bright, then deep saturated blue, fading to a faint soft edge with no hard
## outline. The gradient is additive light drawn behind the comet; fine streaks run along it
## and sparks twinkle in it. `heads` ({owner id: comet position}) lets the newest end run on to
## the comet itself. `elapsed` drives the twinkle.
## `fades` (owner -> 0..1) shrinks a head that is on its way out: when a comet dies the world keeps its last position as a head that thins to nothing,
## so the trail narrows smoothly into a point instead of changing or being cut off all at once (user request 2026-10-17).
static func draw_trails(canvas: CanvasItem, glow: Dictionary, trails: Array, elapsed: float, heads: Dictionary = {}, fades: Dictionary = {}) -> void:
	TriBatch.begin(canvas)
	_trails_shapes(canvas, glow, trails, elapsed, heads, fades)
	TriBatch.send(canvas) # all its shapes in one draw call (2026-10-29)

static func _trails_shapes(canvas: CanvasItem, glow: Dictionary, trails: Array, elapsed: float, heads: Dictionary = {}, fades: Dictionary = {}) -> void:
	var runs: Array = []
	var current: Array = []
	var last_owner := -999
	# Comets append to the shared list in turn, so with several comets the points of one owner are
	# interleaved with the others'; run detection needs them grouped (the bug where only one
	# comet showed its trail). Sorting by owner keeps each owner's own order.
	var grouped: Array = []
	var by_owner := {}
	for trail: Dictionary in trails:
		var key := int(trail.get("owner", 0))
		if not by_owner.has(key):
			by_owner[key] = []
			grouped.append(by_owner[key])
		(by_owner[key] as Array).append(trail)
	var ordered: Array = []
	for group: Array in grouped: ordered.append_array(group)
	for trail: Dictionary in ordered:
		var life_ratio := clampf(float(trail.life) / Special.COMET_TRAIL_LIFE, 0.0, 1.0)
		var core := float(trail.radius) * sqrt(life_ratio)
		var point := {"pos": Vector2(trail.pos), "reach": core + 8.5, "core": core, "alpha": minf(1.0, float(trail.life) / 0.9), "owner": int(trail.get("owner", 0)), "radius": float(trail.radius), "infected": bool(trail.get("infected", false))}
		var owner := int(trail.get("owner", 0))
		if not current.is_empty() and (owner != last_owner or Vector2(current[-1].pos).distance_to(point.pos) > 90.0):
			runs.append(current)
			current = []
		current.append(point)
		last_owner = owner
	if not current.is_empty(): runs.append(current)
	for run: Array in runs:
		var newest: Dictionary = run[-1]
		if heads.has(newest.owner) and Vector2(heads[newest.owner]).distance_to(newest.pos) < (90.0 if float(fades.get(newest.owner, 1.0)) >= 1.0 else 260.0):
			var fade: float = float(fades.get(newest.owner, 1.0))
			run.append({"pos": Vector2(heads[newest.owner]), "reach": maxf(0.3, (float(newest.radius) + 8.5) * fade), "core": float(newest.radius) * fade, "alpha": fade, "owner": newest.owner, "radius": newest.radius, "infected": bool(newest.get("infected", false))})
	# Across the width: offset from the middle (in reach), brightness and colour.
	var offsets := [-1.0, -0.66, -0.34, -0.12, 0.0, 0.12, 0.34, 0.66, 1.0]
	var strengths := [0.05, 0.28, 0.62, 0.95, 1.0, 0.95, 0.62, 0.28, 0.05]
	var tints := [Color(0.02, 0.12, 0.85), Color(0.04, 0.28, 1.0), Color(0.12, 0.48, 1.0), Color(0.55, 0.82, 1.0), Color(0.95, 0.98, 1.0), Color(0.55, 0.82, 1.0), Color(0.12, 0.48, 1.0), Color(0.04, 0.28, 1.0), Color(0.02, 0.12, 0.85)]
	for run: Array in runs:
		if run.size() < 2: continue
		var run_tints: Array = [Color(0.01, 0.02, 0.08), Color(0.03, 0.06, 0.18), Color(0.16, 0.03, 0.42), Color(0.38, 0.06, 0.76), Color(0.62, 0.16, 1.0), Color(0.38, 0.06, 0.76), Color(0.16, 0.03, 0.42), Color(0.03, 0.06, 0.18), Color(0.01, 0.02, 0.08)] if bool(run[0].get("infected", false)) else tints
		var count := run.size()
		var normals: Array = []
		for i in count:
			var before: Vector2 = run[maxi(i - 1, 0)].pos
			var after: Vector2 = run[mini(i + 1, count - 1)].pos
			var direction := (after - before)
			normals.append(direction.orthogonal().normalized() if direction.length() > 0.01 else Vector2.UP)
		# Each point's nine band positions and colours are worked out once (2026-10-29 optimisation: building them per quad, with
		# two small arrays each, cost a comet 1.2 ms a frame); the quads then just pick from the rows.
		var bands := offsets.size()
		var row_pos := PackedVector2Array()
		var row_col := PackedColorArray()
		row_pos.resize(count * bands)
		row_col.resize(count * bands)
		for i in count:
			var at := Vector2(run[i].pos)
			var span := Vector2(normals[i]) * float(run[i].reach)
			var light := float(run[i].alpha) * 0.85
			for side in bands:
				row_pos[i * bands + side] = at + span * float(offsets[side])
				# Light is stronger near the head and thins toward the old end.
				row_col[i * bands + side] = Color(run_tints[side], float(strengths[side]) * light)
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		points.resize((count - 1) * (bands - 1) * 6)
		colours.resize(points.size())
		var w := 0
		for i in count - 1:
			for c in bands - 1:
				# (i,c) (i,c+1) (i+1,c) | (i,c+1) (i+1,c+1) (i+1,c)
				for k: int in [i * bands + c, i * bands + c + 1, (i + 1) * bands + c, i * bands + c + 1, (i + 1) * bands + c + 1, (i + 1) * bands + c]:
					points[w] = row_pos[k]; colours[w] = row_col[k]; w += 1
		# A rounded cap where a trail stops for good (its comet died, user request 2026-10-20 with a
		# sketch): a half disc in the same gradient, bulging past the last point along the trail.
		# Both ends get a cap (user request 2026-10-21: the trail ended flat while the glow round the
		# comet was round). The head end is its own piece: the same colour bands as the ribbon, bent
		# round in a half-ellipse a little shorter than it is wide, so it reads as the ribbon flowing
		# into the comet's glow rather than a disc stuck on; the comet body is drawn over its middle.
		var ends: Array = [[run[0], run[1], 1.0], [run[count - 1], run[count - 2], 0.8 if heads.has(int(run[count - 1].owner)) else 1.0]]
		for pair: Array in ends:
			var tail: Dictionary = pair[0]
			var squash: float = pair[2]
			var outward: Vector2 = Vector2(tail.pos) - Vector2(pair[1].pos)
			outward = outward.normalized() if outward.length() > 0.01 else Vector2.RIGHT
			var reach := float(tail.reach)
			var steps := 10
			for ring in offsets.size() / 2:
				var outer_side: int = ring
				var inner_side: int = ring + 1
				for k in steps:
					var a0 := -PI * 0.5 + PI * float(k) / float(steps)
					var a1 := -PI * 0.5 + PI * float(k + 1) / float(steps)
					var d0 := _cap_direction(outward, a0, squash)
					var d1 := _cap_direction(outward, a1, squash)
					var r_out := reach * absf(float(offsets[outer_side]))
					var r_in := reach * absf(float(offsets[inner_side]))
					var c_out := Color(run_tints[outer_side], float(strengths[outer_side]) * float(tail.alpha) * 0.85)
					var c_in := Color(run_tints[inner_side], float(strengths[inner_side]) * float(tail.alpha) * 0.85)
					var at := Vector2(tail.pos)
					points.append_array(PackedVector2Array([at + d0 * r_out, at + d0 * r_in, at + d1 * r_out, at + d0 * r_in, at + d1 * r_in, at + d1 * r_out]))
					colours.append_array(PackedColorArray([c_out, c_in, c_out, c_in, c_in, c_out]))
		var tris: PackedVector2Array = glow.back_tris
		var tri_colours: PackedColorArray = glow.back_colors
		tris.append_array(points) # whole arrays at once (2026-10-29 optimisation, was one append per vertex)
		tri_colours.append_array(colours)
		glow.back_tris = tris
		glow.back_colors = tri_colours
		# Fine bright streaks running along the length, like the light of a long exposure.
		for streak in [-0.62, -0.30, 0.30, 0.62, 0.0]:
			var line := PackedVector2Array()
			var line_colours := PackedColorArray()
			for i in count:
				# At the old end the streaks draw together into the middle and fade, so the tail closes round
				# instead of stopping in a row of line ends (user report 2026-10-21).
				var taper := smoothstep(0.0, 1.0, float(i) / 5.0)
				line.append(Vector2(run[i].pos) + Vector2(normals[i]) * float(run[i].reach) * float(streak) * taper)
				line_colours.append(Color(0.55 + 0.4 * (1.0 - absf(streak)), 0.85, 1.0, (0.55 if streak == 0.0 else 0.35) * float(run[i].alpha) * taper))
			# A trail whose comet is gone ends blunt and round (user sketch 2026-10-22): each side streak bends round the end in a
			# half circle, so the pairs meet in a U like the ribbon's own round cap, instead of stopping in a cut line.
			if not heads.has(int(run[count - 1].owner)) and streak != 0.0 and count >= 2:
				var end: Dictionary = run[count - 1]
				var out := (Vector2(end.pos) - Vector2(run[count - 2].pos)).normalized()
				var side := Vector2(normals[count - 1])
				var ring := float(end.reach) * absf(float(streak))
				var start_angle := (side * signf(float(streak))).angle()
				var turn := out.angle() - start_angle
				turn = wrapf(turn, -PI, PI)
				for k in range(1, 9):
					line.append(Vector2(end.pos) + Vector2.from_angle(start_angle + turn * float(k) / 8.0) * ring)
					line_colours.append(Color(0.55 + 0.4 * (1.0 - absf(streak)), 0.85, 1.0, 0.35 * float(end.alpha)))
			TriBatch.on(canvas).polyline_colours(line, line_colours, 1.0 if streak != 0.0 else 1.8, false)
		# A strong glow along the middle.
		for i in count:
			(glow.spots as Array).append([run[i].pos, float(run[i].reach) * 1.6, Color(0.20, 0.45, 1.0, 0.16 * float(run[i].alpha))])
		# Sparks, keyed to each point's own place so they never flicker as old points expire.
		for i in count:
			var seed_value := fposmod(sin(float(run[i].pos.x) * 0.173 + float(run[i].pos.y) * 0.291) * 43758.5453, 1.0)
			var twinkle := sin(elapsed * 5.0 + seed_value * TAU)
			if twinkle < 0.30: continue
			var spread := sin(seed_value * 40.0)
			NeonCut.sparkle(canvas, glow, run[i].pos + normals[i] * float(run[i].reach) * 0.8 * spread, 3.6 * twinkle * float(run[i].alpha), Color(0.6, 0.82, 1.0))


# ------------------------------------------------------------------------------------------
# Heavier designs from the concept sheets: 단발, 연사, 폭발, 성간 파쇄자, 종말의 관측자, 맥동 성핵,
# 시공 도약, 절단자.
# ------------------------------------------------------------------------------------------

static func _noise(i: int, j: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(j) * 78.233) * 43758.5453, 1.0)

## A wandering line over a sphere's surface: from `source` (a unit vector), heading round, taking
## `steps` steps of `step_len` radians, the heading jittering as it goes. Returns unit vectors.
static func _surface_path(source: Vector3, heading: float, steps: int, step_len: float, seed_value: int) -> Array:
	var points: Array = []
	var n := source.normalized()
	var h := heading
	for step in steps:
		var t1 := n.cross(Vector3(0, 1, 0))
		if t1.length() < 0.2: t1 = n.cross(Vector3(1, 0, 0))
		t1 = t1.normalized()
		var t2 := n.cross(t1).normalized()
		var direction := t1 * cos(h) + t2 * sin(h)
		n = (n * cos(step_len) + direction * sin(step_len)).normalized()
		points.append(n)
		h += (_noise(seed_value + step, 7) - 0.5) * 1.7
	return points

## A jagged line from `a` to `b`, each point thrown sideways by up to `amp`.
static func _lightning(a: Vector2, b: Vector2, amp: float, steps: int, seed_value: int) -> PackedVector2Array:
	var line := PackedVector2Array([a])
	var along := b - a
	var across := along.orthogonal().normalized()
	for i in range(1, steps):
		line.append(a + along * (float(i) / float(steps)) + across * (_noise(seed_value, i) - 0.5) * 2.0 * amp)
	line.append(b)
	return line

## A lumpy ball of stones: `count` rounded stones set over a sphere (at slightly different heights,
## so the outline is bumpy), turned by `spin`, drawn far to near and each outlined in `seam`
## light. Stones within `hole_dot` of the viewer's axis are left out (leaving a gap, for the
## observer's eye); pass 2.0 for no gap. With `outline` (alpha > 0) the stones get no lines of
## their own: the whole heap is drawn twice, first every stone fattened in `outline`, then the
## stones over it, so only the outer silhouette shows a rim (user request 2026-10-20).
static func _cluster(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, spin: Basis, count: int, spread: float, dark: Color, bright: Color, seam: Color, seed_value: int, hole_dot: float, edge_glow: bool = true, outline: Color = Color(0, 0, 0, 0)) -> void:
	var cells: Array = []
	for i in count:
		var y := 1.0 - 2.0 * (float(i) + 0.5) / float(count)
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var phi := float(i) * 2.39996
		var n := spin * Vector3(cos(phi) * ring, y, sin(phi) * ring)
		if n.z > hole_dot + 0.02 or n.z < -0.46: continue
		cells.append([n, i])
	cells.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).z < (b[0] as Vector3).z)
	var light := NeonCut.LIGHT.normalized()
	var silhouette := outline.a > 0.0
	var tiles: Array = []
	for cell: Array in cells:
		var n: Vector3 = cell[0]
		var i := int(cell[1])
		# Near the hollow in front and near the far side a stone grows smaller, so it comes and goes smoothly as the heap turns.
		var presence := smoothstep(hole_dot + 0.02, hole_dot - 0.20, n.z) * smoothstep(-0.46, -0.16, n.z)
		if presence <= 0.02: continue
		var bulge := 0.90 + 0.18 * _noise(i + seed_value, 1)
		var t1 := n.cross(Vector3(0, 1, 0))
		if t1.length() < 0.1: t1 = n.cross(Vector3(1, 0, 0))
		t1 = t1.normalized()
		var t2 := n.cross(t1).normalized()
		var tile := PackedVector2Array()
		for j in 9:
			var a := float(j) * TAU / 9.0 + float(i)
			var reach := radius * spread * (0.72 + 0.55 * _noise(i + seed_value, j)) * presence
			var v := n * radius * bulge + (t1 * cos(a) + t2 * sin(a)) * reach
			tile.append(center + Vector2(v.x, v.y))
		var triangles := Geometry2D.triangulate_polygon(tile)
		if triangles.is_empty(): continue
		if NeonCut.capturing: NeonCut.captured.append(tile.duplicate()) # the stones of a heap are part of the shape of the body
		var lit := maxf(n.dot(light), 0.0)
		var tone := dark.lerp(bright, pow(lit, 1.2)).lerp(Color.WHITE, pow(lit, 8.0) * 0.25)
		tone = tone.darkened(0.2 * clampf(-n.z, 0.0, 1.0))
		var edge := PackedVector2Array(tile)
		edge.append(tile[0])
		if silhouette:
			tiles.append([tile, edge, tone, lit, triangles])
			continue
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, tile, PackedColorArray([tone]))
		TriBatch.on(canvas).polyline(edge, Color(seam, 0.55), 4.0, false)
		TriBatch.on(canvas).polyline(edge, Color(seam.lerp(Color.WHITE, 0.5), 0.95), 1.4, false)
		if edge_glow: (glow.loops as Array).append([edge, seam, 0.5])
	if not silhouette: return
	# Rim pass: a wide soft band and a bright line round every stone; the fill pass then covers all of
	# it except what sticks out past the heap's outer edge.
	for entry: Array in tiles: TriBatch.on(canvas).polyline(entry[1], Color(outline, outline.a * 0.45), 11.0, false)
	for entry: Array in tiles: TriBatch.on(canvas).polyline(entry[1], Color(outline.lerp(Color.WHITE, 0.35), outline.a), 5.0, false)
	for entry: Array in tiles:
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), entry[4], entry[0], PackedColorArray([entry[2]]))
		# Facet light inside a stone instead of an outline: a soft brighter core toward the key light.
		var middle := Vector2.ZERO
		for point: Vector2 in entry[0]: middle += point
		middle /= float((entry[0] as PackedVector2Array).size())
		var inner := PackedVector2Array()
		for point: Vector2 in entry[0]: inner.append(middle + (point - middle) * 0.55)
		# Uniformly shrinking a polygon preserves its triangulation.
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), entry[4], inner, PackedColorArray([Color((entry[2] as Color).lightened(0.18), 0.55 * float(entry[3]) + 0.15)]))

## Soft additive light BEHIND the world's own drawing (it shows only where nothing opaque covers
## it, so it can sit "inside" something): a fan fading from `colour` at `at` to nothing at `radius`.
static func _back_glow(glow: Dictionary, at: Vector2, radius: float, colour: Color) -> void:
	var tris: PackedVector2Array = glow.back_tris
	var tri_colours: PackedColorArray = glow.back_colors
	var segments := 24
	var ring := Transform2D(Vector2(radius, 0.0), Vector2(0.0, radius), at) * RadialGradient.unit_circle(segments)
	for i in segments:
		tris.append(at); tris.append(ring[i]); tris.append(ring[i + 1])
		tri_colours.append(colour); tri_colours.append(Color(colour, 0.0)); tri_colours.append(Color(colour, 0.0))
	glow.back_tris = tris
	glow.back_colors = tri_colours

## A faceted, glowing diamond (four lit facets, a white outline and a bloom), `half_w` wide and
## `half_h` long along `angle`.
static func _glow_diamond(canvas: CanvasItem, glow: Dictionary, at: Vector2, half_w: float, half_h: float, angle: float, colour: Color, pulse: float = 1.0) -> void:
	var along := Vector2.from_angle(angle)
	var across := along.orthogonal()
	var tip := at + along * half_h
	var tail := at - along * half_h
	var left := at + across * half_w
	var right := at - across * half_w
	var lit := colour.lerp(Color.WHITE, 0.85)
	var mid := colour.lerp(Color.WHITE, 0.45)
	var dark := colour.darkened(0.25)
	NeonCut.triangles(canvas, PackedVector2Array([tip, left, at, tip, at, right, tail, left, at, tail, at, right]), PackedColorArray([lit, lit, lit, mid, mid, mid, mid, mid, mid, dark, dark, dark]))
	var loop := PackedVector2Array([tip, left, tail, right, tip])
	if NeonCut.capturing: NeonCut.captured.append(PackedVector2Array([tip, left, tail, right]))
	TriBatch.on(canvas).polyline(loop, Color(1.0, 1.0, 1.0, 0.95), 1.5, false)
	TriBatch.on(canvas).line(tip, tail, Color(1.0, 1.0, 1.0, 0.45), 1.0, false)
	TriBatch.on(canvas).line(left, right, Color(1.0, 1.0, 1.0, 0.45), 1.0, false)
	(glow.loops as Array).append([loop, colour, 1.0])
	(glow.spots as Array).append([at, half_h * 1.7, Color(colour, 0.50 * pulse)])

## A pointed almond (pointed top and bottom), `half_w` wide and `half_h` tall, about `at`.
static func _almond(at: Vector2, half_w: float, half_h: float) -> PackedVector2Array:
	var lens := PackedVector2Array()
	for i in 21:
		var t := -1.0 + 2.0 * float(i) / 20.0
		lens.append(at + Vector2(half_w * pow(1.0 - t * t, 0.9), half_h * t))
	for i in range(20, -1, -1):
		var t := -1.0 + 2.0 * float(i) / 20.0
		lens.append(at + Vector2(-half_w * pow(1.0 - t * t, 0.9), half_h * t))
	return lens

## The 시공 도약 crystal on its own (an elongated octahedron turning about its long axis, burning
## white-blue inside), drawn at `at`, `alpha` translucent and `scale` times its size.
static func _warp_crystal(canvas: CanvasItem, glow: Dictionary, at: Vector2, body: float, yaw: float, neon: Color, charge: float, alpha: float) -> void:
	if alpha <= 0.02: return
	var half_height := body * 1.45
	var waist := body * 0.90
	var spin := Basis(Vector3(0, 1, 0), yaw)
	var top := spin * Vector3(0, -half_height, 0)
	var bottom := spin * Vector3(0, half_height, 0)
	var corners: Array[Vector3] = []
	for k in 4:
		var a := float(k) * PI * 0.5 + PI * 0.25
		corners.append(spin * Vector3(cos(a) * waist, 0.0, sin(a) * waist))
	var faces: Array = []
	for k in 4:
		var j := (k + 1) % 4
		faces.append([top, corners[k], corners[j]])
		faces.append([bottom, corners[j], corners[k]])
	_solid(canvas, glow, at, faces, Color(0.10, 0.07, 0.36), Color(0.82, 0.88, 1.0), neon, 1.0, true, alpha)
	(glow.spots as Array).append([at, body * (1.1 + 0.5 * charge), Color(0.65, 0.78, 1.0, (0.50 + 0.30 * charge) * alpha)])
	TriBatch.on(canvas).circle(at, body * 0.10, Color(1, 1, 1, 0.9 * alpha))

## The flash at a muzzle the moment it fires (`strength` 1 at the shot, fading to 0): a hot spot and
## a few short rays. The bullet is a real shot and is drawn by world.gd, not here.
static func _flash(canvas: CanvasItem, glow: Dictionary, muzzle: Vector2, facing: Vector2, body: float, colour: Color, strength: float) -> void:
	if strength <= 0.02: return
	for r in 5:
		var ray := facing.rotated((float(r) - 2.0) * 0.30)
		TriBatch.on(canvas).line(muzzle, muzzle + ray * body * (0.5 + 0.3 * float(r % 2)) * strength, Color(colour.lerp(Color.WHITE, 0.4), 0.8 * strength), 2.0, false)
	(glow.spots as Array).append([muzzle, body * 0.9 * strength, Color(colour, 0.6 * strength)])


## A flat-shaded solid made of 3D faces (corners about the centre), with a neon outline.
static func _solid(canvas: CanvasItem, glow: Dictionary, center: Vector2, faces: Array, dark: Color, bright: Color, rim: Color, halo: float, outline_hull: bool = true, alpha: float = 1.0) -> void:
	var light := NeonCut.LIGHT.normalized()
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var lines := PackedVector2Array()
	var hull_points := PackedVector2Array()
	for face: Array in faces:
		var middle3 := Vector3.ZERO
		for corner: Vector3 in face: middle3 += corner
		middle3 /= float(face.size())
		var normal: Vector3 = ((face[1] as Vector3) - (face[0] as Vector3)).cross((face[2] as Vector3) - (face[0] as Vector3)).normalized()
		if normal.dot(middle3) < 0.0: normal = -normal
		for corner: Vector3 in face: hull_points.append(center + Vector2(corner.x, corner.y))
		if normal.z <= 0.0: continue
		var lit := maxf(normal.dot(light), 0.0)
		var tone := dark.lerp(bright, pow(lit, 1.3)).lerp(Color.WHITE, pow(lit, 8.0) * 0.45)
		tone.a = alpha
		for k in range(1, face.size() - 1):
			for corner: Vector3 in [face[0], face[k], face[k + 1]]:
				points.append(center + Vector2(corner.x, corner.y)); colours.append(tone)
		for k in face.size():
			var c0: Vector3 = face[k]
			var c1: Vector3 = face[(k + 1) % face.size()]
			lines.append(center + Vector2(c0.x, c0.y)); lines.append(center + Vector2(c1.x, c1.y))
	NeonCut.triangles(canvas, points, colours)
	if NeonCut.capturing and alpha > 0.3 and hull_points.size() > 2:
		var solid_hull := Geometry2D.convex_hull(hull_points)
		if solid_hull.size() > 3:
			solid_hull.remove_at(solid_hull.size() - 1)
			NeonCut.captured.append(solid_hull) # a solid is body: the aimed contour includes it (2026-10-21)
	TriBatch.on(canvas).multiline(lines, Color(rim.lerp(Color.WHITE, 0.5), 0.7 * alpha), 1.0, false)
	var hull := Geometry2D.convex_hull(hull_points) if outline_hull else PackedVector2Array()
	if hull.size() > 2:
		TriBatch.on(canvas).polyline(hull, Color(rim.lerp(Color.WHITE, 0.25), alpha), 2.0, false)
		TriBatch.on(canvas).polyline(hull, Color(1, 1, 1, 0.85 * alpha), 0.9, false)
		if halo > 0.0 and alpha > 0.05: (glow.loops as Array).append([hull, rim * alpha, halo])

## 단발: a lilac crystal with one thin cannon sitting flat on a face; the bore brightens as it
## readies and a pink bolt leaves when it fires.
static func _single(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var attack := float(enemy.get("attack", 1.0))
	var ready := clampf(1.0 - attack / 2.0, 0.0, 1.0)
	var fired := clampf((attack - 1.75) / 0.25, 0.0, 1.0)
	var aim3 := Vector3(facing.x, facing.y, 0.30).normalized()
	var radius := body * 0.90
	var palette := [Color(0.20, 0.12, 0.44), Color(0.90, 0.82, 1.0)]
	NeonGem.draw(canvas, glow, center, radius, float(options.turn_hint), "large", int(options.seed), float(options.hit), colour, palette, {"axis": aim3, "align": true, "halo": false})
	var face := Vector3(center.x, center.y, 0.0) + aim3 * (radius * NeonGem.face_reach() - radius * 0.05)
	var muzzle := NeonGem.draw_barrel(canvas, glow, face, aim3, radius * 0.70, radius * 0.19, colour, maxf(0.3, maxf(ready, fired)), [colour.darkened(0.62), colour.lerp(Color.WHITE, 0.5)], 1, float(options.turn_hint) * 0.8)
	# The bullet itself is a real hostile shot leaving this muzzle; only the flash is drawn here.
	_flash(canvas, glow, muzzle, facing, body, Color(1.0, 0.35, 0.72), fired)

## 연사: a sharp, pointed pink crystal with swept-back wings and a short multi-barrel cannon that
## spins; pink bolts stream out one after another.
static func _rapid(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var facing := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var attack := float(enemy.get("attack", 0.3))
	var ready := clampf(1.0 - attack / 0.75, 0.0, 1.0)
	var aim3 := Vector3(facing.x, facing.y, 0.50).normalized()
	var radius := body * 0.82
	var back := -facing
	for k in 2:
		var side := 1.0 if k == 0 else -1.0
		var dir := back.rotated(side * 0.55)
		_spike(canvas, glow, center, radius * 0.55, Vector3(dir.x, dir.y, 0.15 * side), radius * 1.05, radius * 0.20, colour.lerp(Color.WHITE, 0.2), false)
	var palette := [Color(0.20, 0.08, 0.34), Color(1.0, 0.86, 0.96)]
	NeonGem.draw(canvas, glow, center, radius, 0.0, "large", int(options.seed), float(options.hit), colour, palette, {"axis": aim3, "point": true, "stretch": Vector3(1.6, 0.8, 0.8), "taper": 0.45, "roll": 0.5, "halo": false})
	var nose := Vector3(center.x, center.y, 0.0) + aim3 * (radius * 1.6 * 0.9)
	var muzzle := NeonGem.draw_barrel(canvas, glow, nose - aim3 * radius * 0.30, aim3, radius * 0.58, radius * 0.30, colour, 0.35 + 0.65 * ready, [colour.darkened(0.62), colour.lerp(Color.WHITE, 0.5)], 4, elapsed * 6.0)
	# The flash only right after a real shot (the rules reset `attack` to its 0.75 s period); a fresh
	# meteor starts with 0.8-1.6 s and must not show a flash before it has fired (user report 2026-10-20).
	var just_fired := clampf((attack - 0.60) / 0.15, 0.0, 1.0) if attack <= 0.751 else 0.0
	_flash(canvas, glow, muzzle, facing, body, Color(1.0, 0.40, 0.78), just_fired)

## 폭발: a dark rock split by molten seams that glow brighter as it charges (warning), shaking,
## with chunks drifting off it and sparks thrown out.
static func _blast(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	# Redesigned 2026-10-20 (user request: no spoke/spike look; an explosive identity with a halo).
	# Idle: a calm heat corona behind the rock and embers drifting away, breathing slowly; nothing about it says "about to blow". Arming (the rules'
	# `warning`, 1 s): anticipation -- the rock squeezes in while the light and the embers are drawn
	# into it, the seams go white, and at the very end it swells for an instant. The burst and its
	# aftermath are the world's enemy_explosion effect.
	var warning := float(enemy.get("warning", 0.0))
	var heat := clampf(1.0 - warning, 0.0, 1.0) if warning > 0.0 else 0.0
	var gather := heat * heat * (3.0 - 2.0 * heat)
	var swell := pow(heat, 10.0)
	var breath := 0.5 + 0.5 * sin(elapsed * 1.3 + float(int(options.seed) % 7))
	var c := center + Vector2(sin(elapsed * 70.0), cos(elapsed * 61.0)) * body * 0.035 * gather
	var seed_value := int(options.seed)
	var size := body * 0.92 * (1.0 - 0.10 * gather + 0.22 * swell)
	var ember := Color(1.0, 0.52, 0.16)
	var white_hot := Color(1.0, 0.93, 0.78)
	# The halo behind everything.
	for k in 3:
		_back_glow(glow, c, body * (1.5 + 0.35 * float(k) + 0.12 * breath + 0.9 * gather), Color(ember.lerp(white_hot, 0.5 * gather), (0.30 - 0.07 * float(k)) + 0.35 * gather))
	# (The ring of flame tongues was removed on 2026-10-21: it stood apart from the rock, user report.)
	# Embers: drifting out while idle, pulled in while arming.
	for k in 9:
		var cycle := fposmod(elapsed * (0.35 + 0.05 * float(k % 4)) + float(k) * 0.37, 1.0)
		var out := cycle if gather < 0.05 else 1.0 - cycle
		var d := Vector2.from_angle(float(k) * 2.4 + float(seed_value % 5))
		var at := c + d * body * (1.0 + 1.3 * out * (1.0 - 0.5 * gather))
		TriBatch.on(canvas).circle(at, 1.0 + 1.6 * (1.0 - out), Color(1.0, 0.75, 0.35, 0.85 * (1.0 - out * 0.8)))
	NeonGem.draw(canvas, glow, c, size, turn, "large", seed_value, float(options.hit), colour, [Color(0.07, 0.03, 0.12), Color(0.52, 0.30, 0.50)], {"halo": false})
	# Fissures: part of the model, molten while idle and white-hot as it arms.
	var hot := Color(1.0, 0.50 + 0.35 * gather, 0.15 + 0.50 * gather).lerp(Color.WHITE, gather * 0.6)
	_face_cracks(canvas, glow, c, seed_value, hot, heat, size / 0.92)
	if gather > 0.0:
		# The light drawn into it: rings closing in on the rock.
		for k in 2:
			var cycle := fposmod(elapsed * 2.4 + float(k) * 0.5, 1.0)
			TriBatch.on(canvas).arc(c, body * (2.4 - 1.4 * cycle), 0.0, TAU, 40, Color(white_hot, 0.5 * gather * cycle), 2.0, false)
	(glow.spots as Array).append([c, body * (1.0 + 0.6 * gather), Color(ember, 0.24 + 0.36 * gather)])

## Cracks in the planes of the faces that NeonGem.draw just drew (`last_faces`): a trunk from near the middle of the face toward an edge, forking
## once; a groove with a lit wall, a dark wall and a molten floor. A crack never leaves its face, and it thins as the face turns edge-on.
static func _face_cracks(canvas: CanvasItem, glow: Dictionary, center: Vector2, seed_value: int, hot: Color, heat: float, body: float) -> void:
	for entry: Array in NeonGem.last_faces:
		var corners: Array = entry[2]
		var normal: Vector3 = entry[3]
		var face_id: int = int(entry[4])
		var facing := clampf(normal.z, 0.0, 1.0)
		if facing < 0.02: continue
		var middle := Vector3.ZERO
		for corner: Vector3 in corners: middle += corner
		middle /= float(corners.size())
		var first: Vector3 = (corners[0] as Vector3) - middle
		var face_radius := first.length()
		var t1 := first.normalized()
		var t2 := normal.cross(t1).normalized()
		var branches := 2 + int(_noise(face_id + seed_value, 40) * 2.0)
		for branch in branches:
			var heading := _noise(face_id * 7 + branch + seed_value, 41) * TAU
			var origin := (t1 * cos(heading + 2.0) + t2 * sin(heading + 2.0)) * face_radius * 0.18 * _noise(face_id + branch, 42)
			var run := PackedVector2Array()
			var point := middle + origin + normal * 0.6
			for step in 5:
				var turn_angle := heading + (_noise(face_id * 11 + branch * 5 + step + seed_value, 43) - 0.5) * 1.1
				point += (t1 * cos(turn_angle) + t2 * sin(turn_angle)) * face_radius * 0.17
				if (point - middle).length() > face_radius * 0.78: break
				run.append(center + Vector2(point.x, point.y))
			if run.size() < 2: continue
			for i in run.size() - 1:
				var width := lerpf(2.8, 1.0, float(i) / float(run.size())) * (0.4 + 0.6 * facing) * clampf(body / 30.0, 0.7, 1.4)
				var a: Vector2 = run[i]
				var b: Vector2 = run[i + 1]
				var side := (b - a).orthogonal().normalized()
				if side.dot(NeonCut.LIGHT_2D) > 0.0: side = -side
				TriBatch.on(canvas).line(a, b, Color(0.02, 0.0, 0.03, 0.97 * facing), width + 1.6, false)
				TriBatch.on(canvas).line(a + side * (width * 0.5 + 0.5), b + side * (width * 0.5 + 0.5), Color(1.0, 0.80, 0.68, 0.85 * facing), 1.0, false)
				TriBatch.on(canvas).line(a - side * (width * 0.5 + 0.5), b - side * (width * 0.5 + 0.5), Color(0.0, 0.0, 0.0, 0.85 * facing), 1.0, false)
				TriBatch.on(canvas).line(a, b, Color(hot, (0.35 + 0.65 * heat) * facing), maxf(0.5, width * 0.40), false)
			(glow.loops as Array).append([run, hot, (0.22 + 0.4 * heat) * facing])
		(glow.spots as Array).append([center + Vector2(middle.x, middle.y), body * 0.30 * facing, Color(1.0, 0.55, 0.2, (0.20 + 0.25 * heat) * facing)])

## 성간 파쇄자 (boss): a lumpy heap of big lilac stones with a hollow worn into its middle; the light
## sits down inside that hollow (under the stones, never over them) and leaks out through the
## gaps, a white star at its bottom. The boss always faces the player, so it barely turns: the
## stones only drift a little. Three small crystal shards circle it with no trail; pebbles drift, and the
## second phase (an animated change, see `evo`) is bigger and crimson with spikes and flare arcs.
static func _crusher(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var phase := int(enemy.get("phase", 1))
	var flash := float(enemy.get("phase_flash", 0.0))
	# `evo` is 0 in the first phase; in the second it rises 0 -> 1 over the 1.5 s of the change and stays at 1. `surge` is the burst in the
	# middle of that change. The second phase is bigger, hot crimson instead of pink, with a brighter core, spikes and flare arcs.
	var evo := 0.0 if phase < 2 else smoothstep(0.0, 1.0, 1.0 - flash / 1.5)
	var surge := sin(evo * PI) if phase >= 2 and flash > 0.0 else 0.0
	var radius := body * 0.92 * (1.0 + 0.10 * evo + 0.14 * surge)
	var pink := colour.lerp(Color(1.0, 0.24, 0.18), evo)
	var seed_value := int(options.seed)
	var spin := Basis(Vector3(0.3, 1.0, 0.2).normalized(), 0.35 * sin(elapsed * 0.35) + float(seed_value % 7) * 0.1)
	var throb := 0.5 + 0.5 * sin(elapsed * 3.0)
	# The hollow and the core inside it: the light, then a sharp faceted jewel that reflects it, both under every stone (user request 2026-10-18).
	var amethyst := Color(0.66, 0.40, 1.0).lerp(Color(1.0, 0.30, 0.55), evo)
	_radiance(canvas, glow, center, radius, amethyst, elapsed, evo, surge)
	# The heart beats (lub-dub every 1.6 s, faster in the second phase): the crystal swells a little and its light flares with it
	# (user request 2026-10-21: the core had too little presence; brighter, like a final boss).
	var beat := _heartbeat(elapsed * (1.0 + 0.35 * evo))
	var core_size := radius * (0.66 + 0.08 * evo + 0.12 * surge + 0.03 * throb + 0.05 * beat)
	var hot := Color(1.0, 0.86, 1.0).lerp(Color(1.0, 0.80, 0.62), evo)
	# The light round the crystal, inside the hollow: a soft bright pool that swells with each beat.
	for k in 4:
		TriBatch.on(canvas).circle(center, core_size * (1.25 - 0.22 * float(k)), Color(amethyst.lerp(hot, 0.25 * float(k)), 0.10 + 0.07 * float(k) + 0.10 * beat))
	# A long, pointed crystal standing upright and rolling about its axis; its faces catch the light one after another (no particles).
	NeonGem.draw(canvas, glow, center, core_size, elapsed * 0.45, "large", seed_value + 99, 0.0, amethyst.lerp(hot, 0.35), [Color(0.42, 0.16, 0.92).lerp(Color(0.80, 0.10, 0.30), evo), Color(1.0, 0.98, 1.0)], {"halo": false, "angle": -PI * 0.5, "point": true, "stretch": Vector3(1.65, 0.80, 0.80), "taper": 0.55, "roll": elapsed * 0.55, "twinkle": elapsed * 0.45})
	# The fire inside it: a white-hot seam down its length and a heart of light at its middle.
	var seam_top := center + Vector2.UP * core_size * 1.05
	var seam_bottom := center + Vector2.DOWN * core_size * 1.05
	TriBatch.on(canvas).line(seam_top, seam_bottom, Color(hot, 0.35 + 0.3 * beat), core_size * 0.22, false)
	TriBatch.on(canvas).line(seam_top.lerp(center, 0.25), seam_bottom.lerp(center, 0.25), Color(1, 1, 1, 0.55 + 0.4 * beat), core_size * 0.08, false)
	TriBatch.on(canvas).circle(center, core_size * (0.20 + 0.08 * beat), Color(hot, 0.65))
	TriBatch.on(canvas).circle(center, core_size * (0.10 + 0.05 * beat), Color(1, 1, 1, 0.95))
	(glow.spots as Array).append([center, core_size * (1.6 + 0.6 * beat), Color(hot, 0.45 + 0.35 * beat)])
	(glow.spots as Array).append([center, radius * (2.4 + 0.5 * beat), Color(amethyst, 0.22 + 0.18 * beat)])
	# The stones, over it, with a hollow left open at the front.
	var dark := Color(0.19, 0.06, 0.44).lerp(Color(0.34, 0.04, 0.16), evo)
	var lit := Color(0.86, 0.66, 1.0).lerp(Color(1.0, 0.62, 0.55), evo)
	var rim := Color(0.80, 0.52, 1.0).lerp(Color(1.0, 0.34, 0.26), evo)
	_cluster(canvas, glow, center, radius, spin, 24, 0.38, dark, lit, rim, seed_value, 0.80, false, Color(rim.lerp(Color(1.0, 0.45, 0.85), 0.4), 0.95))
	_core_flare(canvas, glow, center, core_size, radius, hot, amethyst, elapsed, beat, seed_value)
	if phase >= 2:
		# Flare arcs sweeping round the whole, and eight red spikes standing out of it, both growing with the change.
		for k in 4:
			var start := elapsed * 0.6 + float(k) * TAU / 4.0
			var swept := PackedVector2Array()
			for step in 13: swept.append(center + Vector2.from_angle(start + float(step) * 0.07) * radius * 1.45)
			TriBatch.on(canvas).polyline(swept, Color(1.0, 0.40, 0.30, 0.7 * evo), 3.0, false)
			TriBatch.on(canvas).polyline(swept, Color(1.0, 0.92, 0.85, 0.85 * evo), 1.0, false)
			(glow.loops as Array).append([swept, pink, 0.6 * evo])
		for i in 8:
			var angle := float(i) * TAU / 8.0 - elapsed * 0.45
			var direction := Vector2.from_angle(angle)
			var reach := radius * (1.0 + 0.5 * evo)
			var spike := PackedVector2Array([center + direction * radius * 1.12 + direction.orthogonal() * radius * 0.07, center + direction * reach * 1.12, center + direction * radius * 1.12 - direction.orthogonal() * radius * 0.07])
			TriBatch.on(canvas).polygon(spike, Color(1.0, 0.26, 0.18, 0.92 * evo))
			TriBatch.on(canvas).polyline(spike, Color(1.0, 0.82, 0.70, 0.9 * evo), 1.0, false)
	# Three crystal shards circle it, in both phases, with no trail.
	var orbit := body * 0.92 * 1.85 # the same orbit the rules use (special_enemies.gd boss_shards), so the hit test matches the picture
	for i in 3:
		var angle := elapsed * 0.75 + float(i) * TAU / 3.0
		var at := center + Vector2.from_angle(angle) * orbit
		NeonGem.draw(canvas, glow, at, body * 0.92 * 0.30, 0.0, "large", seed_value + i, 0.0, pink, [Color(0.18, 0.10, 0.40).lerp(Color(0.32, 0.05, 0.08), evo), Color(0.96, 0.90, 1.0)], {"angle": angle + PI * 0.5, "point": true, "stretch": Vector3(2.2, 0.95, 0.95), "taper": 0.40, "roll": float(i) * 1.7, "halo": false})
		(glow.spots as Array).append([at, body * 0.92 * 0.4, Color(pink, 0.35)])
	# Keep one shared angular velocity. Different speeds eventually phase-lock the pebbles on
	# one side, whereas a fixed TAU/count phase keeps this halo evenly distributed forever.
	for i in 9:
		var drift := elapsed * 0.45 + float(i) * TAU / 9.0
		NeonGem.draw(canvas, glow, center + Vector2.from_angle(drift) * radius * (2.35 + 0.25 * sin(float(i) * 2.0)), radius * 0.07, elapsed + float(i), "small", seed_value + 30 + i, 0.0, Color(0.85, 0.6, 1.0).lerp(Color(1.0, 0.5, 0.4), evo), [Color(0.12, 0.06, 0.28), Color(0.85, 0.75, 1.0)], {"halo": false})
	# The change itself: shock rings leaving the boss, and a white flash at the very start.
	if phase >= 2 and flash > 0.0:
		var t := 1.0 - flash / 1.5
		for k in 3:
			var ring := clampf(t * 1.5 - float(k) * 0.25, 0.0, 1.0)
			if ring > 0.0 and ring < 1.0: TriBatch.on(canvas).arc(center, radius * (1.0 + 3.2 * ring), 0.0, TAU, 72, Color(1.0, 0.55 - 0.2 * float(k), 0.4, 0.85 * (1.0 - ring)), 6.0 * (1.0 - ring) + 1.0, false)
		if t < 0.25: TriBatch.on(canvas).circle(center, radius * 1.3, Color(1.0, 0.95, 0.9, 0.5 * (1.0 - t / 0.25)))
		_phase_burst(canvas, glow, center, radius, flash, 1.5, pink)

## A heartbeat: two quick pulses (lub-dub) and a rest, 0..1, period 1.6 s of `time`.
static func _heartbeat(time: float) -> float:
	var t := fposmod(time, 1.6)
	return maxf(exp(-pow((t - 0.10) / 0.07, 2.0)), 0.7 * exp(-pow((t - 0.36) / 0.08, 2.0)))

## The crusher's core shining out through the stones (user request 2026-10-21): a four-pointed star of light turning slowly over the
## hollow, long thin rays that flare with every heartbeat, a ring of light pushed out by each beat and little arcs of energy
## crackling from the crystal to the stones round it.
static func _core_flare(canvas: CanvasItem, glow: Dictionary, center: Vector2, core_size: float, radius: float, hot: Color, amethyst: Color, elapsed: float, beat: float, seed_value: int) -> void:
	var turn := elapsed * 0.25
	for k in 4:
		var direction := Vector2.from_angle(turn + float(k) * PI * 0.5)
		var length := radius * ((1.05 if k % 2 == 0 else 0.75) + 0.45 * beat)
		var side := direction.orthogonal() * core_size * 0.10
		TriBatch.on(canvas).polygon_colours(PackedVector2Array([center + side, center + direction * length, center - side]), PackedColorArray([Color(hot, 0.55 + 0.3 * beat), Color(hot, 0.0), Color(hot, 0.55 + 0.3 * beat)]))
		TriBatch.on(canvas).line(center, center + direction * length * 0.7, Color(1, 1, 1, 0.45 + 0.4 * beat), 1.2, false)
	# Thinner diagonal rays between them.
	for k in 4:
		var direction := Vector2.from_angle(turn + PI * 0.25 + float(k) * PI * 0.5)
		TriBatch.on(canvas).line(center + direction * core_size * 0.3, center + direction * radius * (0.55 + 0.25 * beat), Color(hot, 0.35 + 0.3 * beat), 1.0, false)
	TriBatch.on(canvas).circle(center, core_size * (0.16 + 0.06 * beat), Color(1, 1, 1, 0.9))
	# The ring each beat sends out.
	var since := fposmod(elapsed, 1.6)
	if since < 0.9:
		var u := since / 0.9
		TriBatch.on(canvas).arc(center, radius * (0.6 + 1.3 * u), 0.0, TAU, 64, Color(hot, 0.55 * (1.0 - u)), 3.0 * (1.0 - u) + 0.6, false)
		(glow.loops as Array).append([_ring_points(center, radius * (0.6 + 1.3 * u), 48), amethyst, 0.5 * (1.0 - u)])
	# Arcs of energy jumping from the crystal to the stones, a new set every 0.12 s.
	var tick := int(elapsed / 0.12)
	for k in 3:
		var angle := float((tick * 7 + k * 13 + seed_value) % 31) / 31.0 * TAU
		var from := center + Vector2.from_angle(angle) * core_size * 0.5
		var to := center + Vector2.from_angle(angle + 0.25) * radius * 0.92
		var bolt := PackedVector2Array([from])
		for j in 4:
			var u := float(j + 1) / 5.0
			var wiggle := sin(float(tick * 3 + j * 5 + k) * 2.7) * radius * 0.07
			bolt.append(from.lerp(to, u) + (to - from).orthogonal().normalized() * wiggle)
		bolt.append(to)
		TriBatch.on(canvas).polyline(bolt, Color(hot, 0.5), 2.4, false)
		TriBatch.on(canvas).polyline(bolt, Color(1, 1, 1, 0.85), 1.0, false)
		(glow.loops as Array).append([bolt, amethyst, 0.6])

static func _ring_points(center: Vector2, radius: float, steps: int) -> PackedVector2Array:
	return NeonCut.circle(center, radius, steps)

## The light the crusher's core gives off, in place of a flat disc: a soft fan of colour that fades toward the stones, slow shafts of light
## turning behind them and a pool of glows of falling strength (user request 2026-10-18).
static func _radiance(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, amethyst: Color, elapsed: float, evo: float, surge: float) -> void:
	# The halo behind the whole body: several overlapping glows of falling strength, denser than before.
	for k in 5:
		_back_glow(glow, center, radius * (1.25 + 0.65 * float(k) + 0.5 * surge), Color(amethyst, 0.62 - 0.08 * float(k) + 0.2 * surge))
	var deep := Color(0.10, 0.02, 0.20).lerp(Color(0.20, 0.02, 0.06), evo)
	RadialGradient.disc(canvas, center, radius, Color(amethyst.darkened(0.30), 0.95), Color(deep, 0.95), 48)
	for k in 9:
		var angle := elapsed * 0.22 + float(k) * TAU / 9.0
		var reach := radius * (1.7 + 0.25 * sin(elapsed * 1.3 + float(k) * 2.0) + 0.3 * surge)
		var strength := 0.30 * (0.55 + 0.45 * sin(elapsed * 1.6 + float(k) * 1.4)) + 0.2 * surge
		var side := Vector2.from_angle(angle).orthogonal() * radius * 0.10
		# Corners in order round the shaft (the former order crossed itself and failed to triangulate).
		TriBatch.on(canvas).polygon_colours(PackedVector2Array([center + side, center - side, center + Vector2.from_angle(angle) * reach - side * 3.0, center + Vector2.from_angle(angle) * reach + side * 3.0]), PackedColorArray([Color(amethyst, strength), Color(amethyst, strength), Color(amethyst, 0.0), Color(amethyst, 0.0)]))

## The 절단자's trail (user request 2026-10-18): a smooth ribbon through the places it has been in the last 0.65 s, with a pale core, soft light along it and sparks
## flung off to both sides. It fades by time, so it never ends in a cut.
## Fixed 2026-10-20: the ribbon leaves the body's V notch (its engine), not its centre; it follows the
## body wherever it is drawn (shake, codex preview) by shifting the recorded path by the same amount;
## a jump in the path (teleport, a new run-in) starts a fresh ribbon; and each quad goes down as two
## plain triangles, so a sharp turn can no longer fail to triangulate.
static func _rush_trail(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, size: float, elapsed: float, seed_value: int, center: Vector2 = Vector2.INF, back: Vector2 = Vector2.ZERO) -> void:
	var trail: Array = enemy.get("rush_trail", [])
	if trail.size() < 2: return
	var shift: Vector2 = (center - Vector2(enemy.pos)) if center != Vector2.INF else Vector2.ZERO
	var points: Array[Vector2] = []
	var fades: Array[float] = []
	for entry: Array in trail:
		var at: Vector2 = Vector2(entry[0]) + shift
		if not points.is_empty() and at.distance_to(points[points.size() - 1]) > size * 4.0:
			points.clear(); fades.clear() # a jump: only the part after it is drawn
		points.append(at)
		fades.append(clampf(1.0 - (elapsed - float(entry[1])) / 0.65, 0.0, 1.0))
	# The newest end sits on the notch the engine burns from.
	if center != Vector2.INF:
		points.append(center + back * size * 0.30)
		fades.append(1.0)
	var count := points.size()
	if count < 2: return
	var strip_points := PackedVector2Array()
	var strip_colours := PackedColorArray()
	# Three ribbons on top of each other (a wide soft one, the body, a pale core), each a strip of quads whose width and strength follow the fade
	# of the point it passes, so the whole thing narrows smoothly to nothing.
	# Wider since 2026-10-21 (user request: the trail looked meagre), with a fourth outer haze.
	for layer: Array in [[2.6, Color(0.55, 0.05, 0.65), 0.14], [1.9, Color(0.85, 0.12, 0.75), 0.26], [1.25, Color(1.0, 0.32, 0.80), 0.58], [0.40, Color(1.0, 0.88, 0.97), 0.95]]:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var colours := PackedColorArray()
		var heading := Vector2.RIGHT
		for i in count:
			var span := points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]
			if span.length_squared() > 0.01: heading = span.normalized()
			var width := size * 0.95 * pow(fades[i], 0.8) * float(layer[0])
			left.append(points[i] + heading.orthogonal() * width)
			right.append(points[i] - heading.orthogonal() * width)
			colours.append(Color(layer[1], float(layer[2]) * fades[i]))
		for i in count - 1:
			if fades[i] <= 0.0 and fades[i + 1] <= 0.0: continue
			for v: Array in [[left[i], colours[i]], [left[i + 1], colours[i + 1]], [right[i + 1], colours[i + 1]], [left[i], colours[i]], [right[i + 1], colours[i + 1]], [right[i], colours[i]]]:
				strip_points.append(v[0]); strip_colours.append(v[1])
	NeonCut.triangles(canvas, strip_points, strip_colours)
	# An electric core running down the middle, re-forming as it flickers, and embers shed off it.
	var zap := int(elapsed * 20.0)
	for i in range(0, count - 1, 2):
		if fades[i] <= 0.05: continue
		var bolt := _lightning(points[i], points[mini(i + 2, count - 1)], size * 0.18 * fades[i], 3, seed_value + zap + i)
		TriBatch.on(canvas).polyline(bolt, Color(1.0, 0.75, 0.95, 0.85 * fades[i]), 1.4, false)
	for k in 14:
		var index := (k * 5 + zap) % (count - 1)
		if fades[index] <= 0.0: continue
		var drift := Vector2.from_angle(_noise(seed_value + k, zap) * TAU) * size * (0.6 + 0.9 * (1.0 - fades[index]))
		TriBatch.on(canvas).circle(points[index] + drift, 1.2 + 2.0 * fades[index], Color(1.0, 0.6, 0.9, 0.85 * fades[index]))
	for i in range(0, count, 3):
		if fades[i] > 0.0: (glow.spots as Array).append([points[i], size * 1.2 * fades[i], Color(1.0, 0.25, 0.70, 0.24 * fades[i])])
	# Sparks flung off to both sides.
	for k in 34:
		var index := (k * 7 + int(elapsed * 30.0) * 3) % (count - 1)
		if fades[index] <= 0.0: continue
		var direction := Vector2.from_angle(_noise(seed_value + k, int(elapsed * 30.0)) * TAU)
		TriBatch.on(canvas).line(points[index] + direction * size * 0.6, points[index] + direction * size * (0.9 + 1.4 * _noise(seed_value + k, 11)), Color(1.0, 0.7, 0.9, 0.8 * fades[index]), 1.6, false)

## 종말의 관측자 (boss), copied from the concept picture and the Leer-style eye: a lumpy heap of dark
## violet stones with a round socket ringed in violet light at the front, and in it a pointed,
## almond-shaped glowing eye (red-pink iris, dark slit pupil, white glints) that follows the
## player. Round it a ring of eight chunky stone plates edged in pink light, then big glowing
## faceted diamonds at the four compass points with smaller ones between them (and, in the
## second phase, tiny ones in the gaps), thin rings outside (one more per phase). The boss faces
## the player, so nothing turns much; the light just breathes.
static func _observer(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var phase := int(enemy.get("phase", 1))
	var radius := body * 0.70
	var violet := Color(0.74, 0.36, 1.0)
	var seed_value := int(options.seed)
	var breathe := 0.5 + 0.5 * sin(elapsed * 2.0)
	# Phase 3+: the former body rebuilt thousands of triangles for rocks, iris fibres, tendrils, halo, crown and wings every redraw.
	# Keep the pieces that really move as independently transformed baked textures; only gaze, damage cracks and hit reactions stay live.
	if phase >= 3:
		_observer_p3_textured(canvas, glow, enemy, center, radius, elapsed, aim, colour, seed_value)
		return
	# 각성 (second bar, phases 3-4): a crown of long crystal blades behind everything, gold and violet,
	# and the body warms toward crimson (user request 2026-10-20: the model grows with each phase).
	var awake := 1.0 if phase >= 3 else 0.0
	var evolved: bool = bool(enemy.get("evolved", false))
	if evolved: _observer_wings(canvas, glow, center, radius, elapsed)
	if phase >= 2: _observer_halo(canvas, glow, center, radius, elapsed, phase + (1 if evolved else 0))
	if phase >= 3: _observer_crown(canvas, glow, center, radius, elapsed, 4 if evolved else phase)
	for layer in phase + 1:
		var ring_radius := radius * (2.75 + 0.14 * float(layer))
		for arc in 8:
			var start := float(arc) * TAU / 8.0 + 0.2 + elapsed * 0.12 * (1.0 if layer % 2 == 0 else -1.0)
			var seg := NeonCut.circle(center, ring_radius, 6, start, start + TAU / 8.0 * 0.62) # 10 points until 2026-10-30 (perf)
			TriBatch.on(canvas).polyline(seg, Color(violet, 0.70), 1.4 + 0.5 * float(layer), false)
			(glow.loops as Array).append([seg, violet, 0.3])
	# Diamonds: big at the compass points, smaller between them.
	for k in 4:
		var d := Vector2.from_angle(float(k) * PI * 0.5 - PI * 0.5 + elapsed * 0.10)
		_glow_diamond(canvas, glow, center + d * radius * (2.35 + 0.10 * sin(elapsed * 1.8 + float(k) * 1.6)), radius * 0.26, radius * 0.62, d.angle(), colour, 0.75 + 0.35 * sin(elapsed * 2.6 + float(k)))
		var diag := Vector2.from_angle(float(k) * PI * 0.5 - PI * 0.25 + elapsed * 0.10)
		_glow_diamond(canvas, glow, center + diag * radius * (2.05 + 0.08 * sin(elapsed * 2.1 + float(k) * 2.3)), radius * 0.17, radius * 0.38, diag.angle(), colour, 0.75 + 0.35 * sin(elapsed * 3.0 + float(k) * 1.3))
	if phase >= 2:
		for k in 8:
			var gap := Vector2.from_angle(float(k) * PI * 0.25 - PI * 0.125 + elapsed * 0.10)
			_glow_diamond(canvas, glow, center + gap * radius * (1.78 + 0.05 * sin(elapsed * 2.6 + float(k))), radius * 0.08, radius * 0.19, gap.angle(), colour, 0.7 + 0.4 * sin(elapsed * 3.4 + float(k) * 0.9))
	# Eight chunky stone plates, each with its own health (10,000); a broken one is gone.
	var plate_health: Array = enemy.get("plates", [])

	for i in 8:
		if i < plate_health.size() and float(plate_health[i]) <= 0.0: continue
		var plate_strength: float = clampf(float(plate_health[i]) / Special.EYE_PLATE_HEALTH, 0.0, 1.0) if i < plate_health.size() else 1.0
		var a0 := float(i) * TAU / 8.0 - PI * 0.5 + 0.06 - elapsed * 0.18
		var a1 := a0 + TAU / 8.0 - 0.12
		var plate := PackedVector2Array()
		var steps := 6
		for step in steps + 1:
			var a := lerpf(a0, a1, float(step) / float(steps))
			plate.append(center + Vector2.from_angle(a) * radius * (1.62 + 0.05 * (_noise(i, step) - 0.5)))
		for step in range(steps, -1, -1):
			var a := lerpf(a0, a1, float(step) / float(steps))
			plate.append(center + Vector2.from_angle(a) * radius * (1.28 + 0.06 * (_noise(i + 20, step) - 0.5)))
		var shade := 0.5 + 0.5 * cos((a0 + a1) * 0.5 + PI * 0.25)
		if NeonCut.capturing: NeonCut.captured.append(plate.duplicate()) # the shield plates are part of the aimed body
		TriBatch.on(canvas).polygon(plate, Color(0.12, 0.06, 0.26).lerp(Color(0.40, 0.24, 0.66), shade))
		var inner := PackedVector2Array()
		var plate_middle := center + Vector2.from_angle((a0 + a1) * 0.5) * radius * 1.45
		for point in plate: inner.append(plate_middle + (point - plate_middle) * 0.62)
		TriBatch.on(canvas).polygon(inner, Color(0.24, 0.13, 0.44).lerp(Color(0.58, 0.40, 0.84), shade))
		var outline := PackedVector2Array(plate)
		outline.append(plate[0])
		# Light chases round the plates.
		var chase := 0.5 + 0.5 * sin(elapsed * 3.0 - float(i) * 0.8)
		TriBatch.on(canvas).polyline(outline, Color(1.0, 0.5, 0.88, (0.35 + 0.4 * chase) * (0.45 + 0.55 * plate_strength)), 3.4, false)
		TriBatch.on(canvas).polyline(outline, Color(1.0, 0.82, 0.96, (0.6 + 0.4 * chase) * (0.45 + 0.55 * plate_strength)), 1.2, false)
		TriBatch.on(canvas).line(plate[2], plate[plate.size() - 3], Color(1.0, 0.7, 0.9, 0.35), 1.0, false)
		# Each plate cracks with its own health (75 / 50 / 25%), not the boss's (user request 2026-10-21).
		var crack_stage := shield_crack_stage(plate_strength)
		if crack_stage > 0: _shield_cracks(canvas, plate, plate_middle, crack_stage, i + seed_value, elapsed)
	# The heap with its round socket.
	var wobble := Basis(Vector3(0, 0, 1), elapsed * 0.22) * Basis(Vector3(1, 0, 0), 0.06 * sin(elapsed * 0.7))
	TriBatch.on(canvas).circle(center, radius * 1.02, Color(0.04, 0.0, 0.08))
	_cluster(canvas, glow, center, radius * 1.05, wobble, 22, 0.40, Color(0.09, 0.05, 0.20).lerp(Color(0.18, 0.03, 0.10), awake), Color(0.52, 0.34, 0.80).lerp(Color(0.85, 0.45, 0.55), awake), colour, seed_value, 0.70, false, Color(colour.lerp(Color(1.0, 0.78, 0.35), awake * 0.6), 0.95))
	if phase >= 4 or bool(enemy.get("evolved", false)): _observer_cracks(canvas, glow, center, radius, elapsed, seed_value)
	var socket := radius * 0.80
	TriBatch.on(canvas).circle(center, socket, Color(0.03, 0.0, 0.07))
	var socket_ring := NeonCut.circle(center, socket, 48)
	TriBatch.on(canvas).polyline(socket_ring, Color(0.80, 0.45, 1.0, 0.55), 6.0, false)
	TriBatch.on(canvas).polyline(socket_ring, Color(0.95, 0.80, 1.0, 0.95), 1.8, false)
	(glow.loops as Array).append([socket_ring, violet, 1.0])
	# The eye (user request 2026-10-18, after the reference picture): a round glowing eyeball, deep magenta at its rim and hot pink round the iris, fibres
	# running out of a black vertical slit, a glassy highlight, and dark tendrils wrapping over its edge. It breathes and follows the player.
	var looks := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.ZERO
	var eye_r := radius * 0.70
	var eye_at := center + looks * radius * 0.04
	var breath := 0.6
	var flicker := 0.93 + 0.07 * sin(elapsed * 7.3) * sin(elapsed * 2.9 + 1.0)
	_back_glow(glow, eye_at, radius * 2.7, Color(1.0, 0.08, 0.50, 0.42 * flicker))
	TriBatch.on(canvas).circle(eye_at, eye_r * 1.05, Color(0.16, 0.0, 0.13))
	var iris_at := eye_at + looks * eye_r * 0.16
	var eye_steps := 56
	for shade: Array in [[1.0, Color(0.36, 0.0, 0.28), Color(0.80, 0.05, 0.52), false], [0.84, Color(0.80, 0.05, 0.52, 0.0), Color(1.0, 0.32, 0.74, 0.95), true], [0.54, Color(1.0, 0.38, 0.78, 0.0), Color(1.0, 0.80, 0.94, 1.0), true]]:
		var around: Vector2 = iris_at if bool(shade[3]) else eye_at
		RadialGradient.disc(canvas, around, eye_r * float(shade[0]), shade[2], shade[1], eye_steps)
	# Fibres of the iris.
	for k in 44:
		var fibre := Vector2.from_angle(float(k) * TAU / 44.0 + elapsed * 0.04)
		var reach := eye_r * (0.50 + 0.16 * _noise(seed_value + k, 8))
		TriBatch.on(canvas).line(iris_at + fibre * eye_r * 0.17, iris_at + fibre * reach, Color(1.0, 0.92, 0.97, 0.18 + 0.22 * _noise(seed_value + k, 9)), 1.0, false)
	# The slit.
	var slit_w := eye_r * 0.11
	var slit_h := eye_r * 0.50
	var slit := PackedVector2Array()
	for i in 32: slit.append(iris_at + Vector2(cos(float(i) * TAU / 32.0) * slit_w, sin(float(i) * TAU / 32.0) * slit_h))
	TriBatch.on(canvas).polygon(slit, Color(0.03, 0.0, 0.05))
	TriBatch.on(canvas).polyline(PackedVector2Array(slit) + PackedVector2Array([slit[0]]), Color(1.0, 0.72, 0.92, 0.85), 1.6, false)
	# The glassy highlight and a sheen along the rim.
	var gloss := PackedVector2Array()
	for i in 20: gloss.append(eye_at + Vector2(-0.38, -0.36) * eye_r + Vector2(cos(float(i) * TAU / 20.0) * 0.17, sin(float(i) * TAU / 20.0) * 0.08).rotated(-0.6) * eye_r)
	TriBatch.on(canvas).polygon(gloss, Color(1.0, 1.0, 1.0, 0.92))
	TriBatch.on(canvas).circle(eye_at + Vector2(0.30, 0.34) * eye_r, eye_r * 0.045, Color(1, 1, 1, 0.75))
	TriBatch.on(canvas).arc(eye_at, eye_r * 0.90, PI * 1.05, PI * 1.55, 20, Color(1, 1, 1, 0.40), 3.0, false)
	var lens_loop := NeonCut.circle(eye_at, eye_r, 56)
	TriBatch.on(canvas).polyline(lens_loop, Color(1.0, 0.45, 0.82, 0.9), 4.0, false)
	TriBatch.on(canvas).polyline(lens_loop, Color(1.0, 0.92, 0.97, 0.95), 1.2, false)
	# Dark tendrils reaching over the edge of the eye, writhing slowly.
	for i in 9:
		var sway := sin(elapsed * 0.7 + float(i) * 1.7)
		var start_angle := float(i) * TAU / 9.0 + 0.35 * sin(elapsed * 0.4 + float(i))
		var turn_way := 1.0 if i % 2 == 0 else -1.0
		var left_edge := PackedVector2Array()
		var right_edge := PackedVector2Array()
		var path_steps := 8
		for step in path_steps + 1:
			var f := float(step) / float(path_steps)
			var a := start_angle + turn_way * f * (0.55 + 0.20 * sway)
			var r := eye_r * (1.30 - 0.66 * f + 0.05 * sin(f * 5.0 + float(i)))
			var at := eye_at + Vector2.from_angle(a) * r
			var tangent := Vector2.from_angle(a + PI * 0.5 * turn_way)
			var wide := eye_r * 0.20 * pow(1.0 - f, 0.9)
			left_edge.append(at + tangent.orthogonal() * wide)
			right_edge.append(at - tangent.orthogonal() * wide)
		var tendril := PackedVector2Array(left_edge)
		for step in range(path_steps, -1, -1): tendril.append(right_edge[step])
		if not Geometry2D.triangulate_polygon(tendril).is_empty():
			TriBatch.on(canvas).polygon(tendril, Color(0.05, 0.0, 0.10, 0.96))
			TriBatch.on(canvas).polyline(left_edge, Color(0.62, 0.22, 0.86, 0.55), 1.2, false)
	(glow.loops as Array).append([lens_loop, colour, 1.8])
	(glow.spots as Array).append([eye_at, radius * (2.0 + 0.3 * breath), Color(1.0, 0.08, 0.50, 0.34 * flicker)])
	(glow.spots as Array).append([eye_at, radius * 1.0, Color(1.0, 0.30, 0.70, 0.30 * flicker)])
	(glow.spots as Array).append([iris_at, radius * 0.42, Color(1.0, 0.86, 0.92, 0.32 * flicker)])
	var flash := float(enemy.get("phase_flash", 0.0))
	if flash > 0.0: _phase_burst(canvas, glow, center, radius, flash, 1.7, colour.lerp(Color(1.0, 0.8, 0.4), awake * 0.5))

static func _observer_texture(canvas: CanvasItem, texture: Texture2D, center: Vector2, size: Vector2, rotation: float = 0.0, modulate: Color = Color.WHITE) -> void:
	canvas.draw_set_transform(center, rotation, Vector2.ONE)
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, modulate)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Phase-three observer split by motion class: the core never deforms, the aura only rotates, the wings only breathe, each plate only
## orbits/disappears. Four imported SVG textures therefore replace the old per-frame rock cluster, radial gradients and blade polygons.
static func _observer_p3_textured(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, radius: float, elapsed: float, aim: Vector2, colour: Color, seed_value: int) -> void:
	var beat := sin(elapsed * 1.3)
	_observer_texture(canvas, OBSERVER_P3_WINGS, center + Vector2(0.0, radius * 0.18), Vector2(radius * 9.2, radius * (4.55 + 0.16 * beat)))
	_observer_texture(canvas, OBSERVER_P3_AURA, center, Vector2.ONE * radius * 8.3, -elapsed * 0.08)
	_observer_texture(canvas, OBSERVER_P3_CORE, center, Vector2.ONE * radius * 3.55)

	var plate_health: Array = enemy.get("plates", [])
	for i in 8:
		if i < plate_health.size() and float(plate_health[i]) <= 0.0: continue
		var strength := clampf(float(plate_health[i]) / Special.EYE_PLATE_HEALTH, 0.0, 1.0) if i < plate_health.size() else 1.0
		var angle := float(i) * TAU / 8.0 - PI * 0.5 - elapsed * 0.18
		var plate_center := center + Vector2.from_angle(angle) * radius * 1.47
		_observer_texture(canvas, OBSERVER_P3_PLATE, plate_center, Vector2(radius * 0.78, radius * 0.39), angle + PI * 0.5,
			Color(1.0, 0.62 + 0.38 * strength, 0.78 + 0.22 * strength, 0.50 + 0.50 * strength))
		var crack_stage := shield_crack_stage(strength)
		if crack_stage > 0:
			var tangent := Vector2.from_angle(angle + PI * 0.5)
			var radial := Vector2.from_angle(angle)
			for crack in crack_stage:
				var offset := (float(crack) - float(crack_stage - 1) * 0.5) * radius * 0.11
				TriBatch.on(canvas).line(plate_center - tangent * radius * 0.22 + radial * offset,
					plate_center + tangent * radius * 0.22 - radial * offset, Color(1.0, 0.78, 0.92, 0.8), 1.4, false)

	# The eye still follows the player. Only the pupil/highlight move over the baked iris.
	var looks := center.direction_to(aim) if aim.distance_squared_to(center) > 1.0 else Vector2.ZERO
	var eye_r := radius * 0.70
	var iris_at := center + looks * eye_r * 0.20
	var slit := PackedVector2Array()
	for i in 24:
		var a := float(i) * TAU / 24.0
		slit.append(iris_at + Vector2(cos(a) * eye_r * 0.10, sin(a) * eye_r * 0.48))
	TriBatch.on(canvas).polygon(slit, Color(0.025, 0.0, 0.04))
	TriBatch.on(canvas).polyline(slit + PackedVector2Array([slit[0]]), Color(1.0, 0.72, 0.92, 0.85), 1.4, false)
	TriBatch.on(canvas).circle(iris_at + Vector2(-0.28, -0.30) * eye_r, eye_r * 0.075, Color(1.0, 1.0, 1.0, 0.88))

	if bool(enemy.get("evolved", false)): _observer_cracks(canvas, glow, center, radius, elapsed, seed_value)
	# One approximate capture contour replaces hundreds of captured sub-polygons while keeping targeting/status coats around the whole body.
	if NeonCut.capturing:
		var captured := PackedVector2Array()
		for i in 32: captured.append(center + Vector2.from_angle(float(i) * TAU / 32.0) * radius * 1.72)
		NeonCut.captured.append(captured)
	_back_glow(glow, center, radius * 4.2, Color(1.0, 0.18, 0.38, 0.25))
	(glow.spots as Array).append([center, radius * 2.2, Color(colour, 0.28)])
	(glow.spots as Array).append([iris_at, radius * 0.48, Color(1.0, 0.78, 0.92, 0.34)])
	var flash := float(enemy.get("phase_flash", 0.0))
	if flash > 0.0: _phase_burst(canvas, glow, center, radius, flash, 1.7, colour.lerp(Color(1.0, 0.8, 0.4), 0.5))

## 맥동 성핵: a dark crystal ball whose muzzles are sunk into its faces (round ports in pink light).
## The pink spikes standing out of the ports are the loaded rounds and mean it is ready. When the
## volley leaves in every direction the spikes are gone; two seconds later they begin to rise
## again, slowly, and stand fully by the time it charges (rings spreading, spikes glowing
## brighter), then go out again.
static func _pulse_core(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var warning := float(enemy.get("warning", 0.0))
	var charge := clampf(1.0 - warning / 0.9, 0.0, 1.0) if warning > 0.0 else 0.0
	# Seconds since the last volley; the cycle is 3.4 s, the volley going out as the charge ends.
	var since_fire := 2.5 + (0.9 - warning) if warning > 0.0 else maxf(0.0, 2.5 - float(enemy.get("attack", 0.0)))
	var grow := clampf((since_fire - 2.0) / 1.4, 0.0, 1.0)
	grow = grow * grow * (3.0 - 2.0 * grow)
	if float(enemy.get("attack", 0.0)) > 2.5 and warning <= 0.0: grow = 1.0
	var flash := clampf(1.0 - since_fire / 0.3, 0.0, 1.0) if warning <= 0.0 else 0.0
	var beat := 0.5 + 0.5 * sin(elapsed * 4.0)
	var ball := body * 0.82
	var spin := NeonGem.spin_basis(int(options.seed), turn)
	var back: Array = []
	var front: Array = []
	for i in NeonGem.face_count():
		var data := NeonGem.face_data(i)
		var n: Vector3 = spin * (data[0] as Vector3)
		(back if n.z < 0.0 else front).append([i, n, float(data[1])])
	var length := body * 0.62 * grow * (1.0 + 0.25 * charge)
	for item: Array in back:
		if length > 1.0: _spike(canvas, glow, center, ball * float(item[2]), item[1], length, body * 0.14, colour, false)
	NeonGem.draw(canvas, glow, center, ball, turn, "medium", int(options.seed), float(options.hit), colour, [Color(0.06, 0.03, 0.14), Color(0.52, 0.36, 0.72)], {"halo": false})
	for item: Array in front:
		var n: Vector3 = item[1]
		if n.z > 0.10:
			var model_n: Vector3 = NeonGem.face_data(int(item[0]))[0]
			var t1 := model_n.cross(Vector3(0, 1, 0))
			if t1.length() < 0.2: t1 = model_n.cross(Vector3(1, 0, 0))
			t1 = t1.normalized()
			var t2 := model_n.cross(t1).normalized()
			var port_centre := model_n * ball * float(item[2])
			var rim := PackedVector2Array()
			var hole := PackedVector2Array()
			for j in 14:
				var a := float(j) * TAU / 14.0
				var ring_dir := t1 * cos(a) + t2 * sin(a)
				var outer: Vector3 = spin * (port_centre + ring_dir * ball * 0.19)
				var inner: Vector3 = spin * (port_centre + ring_dir * ball * 0.12)
				rim.append(center + Vector2(outer.x, outer.y))
				hole.append(center + Vector2(inner.x, inner.y))
			if not Geometry2D.triangulate_polygon(rim).is_empty():
				TriBatch.on(canvas).polygon(rim, Color(colour, 0.85).lerp(Color.WHITE, flash))
				TriBatch.on(canvas).polygon(hole, Color(0.03, 0.0, 0.07).lerp(Color(1.0, 0.6, 0.9), clampf(0.2 * beat + 0.6 * charge + flash, 0.0, 1.0)))
				var ring_loop := PackedVector2Array(rim)
				ring_loop.append(rim[0])
				TriBatch.on(canvas).polyline(ring_loop, Color(1.0, 0.8, 0.95, 0.9), 1.0, false)
		if length > 1.0:
			_spike(canvas, glow, center, ball * float(item[2]), n, length, body * 0.14, colour, false)
			var tip := center + Vector2(n.x, n.y) * (ball * float(item[2]) + length)
			TriBatch.on(canvas).circle(tip, maxf(1.5, body * 0.045), Color(1.0, 0.88, 0.97, 0.5 + 0.5 * grow))
			(glow.spots as Array).append([tip, body * 0.35, Color(colour, 0.35 * grow + 0.3 * charge)])
	(glow.spots as Array).append([center, ball * (0.9 + 0.8 * charge), Color(1.0, 0.4, 0.75, 0.16 + 0.28 * charge)])
	if charge > 0.0:
		TriBatch.on(canvas).arc(center, lerpf(ball, Special.PULSE_RADIUS, charge), 0.0, TAU, 72, Color(1.0, 0.5, 0.85, 0.7 * (1.0 - charge * 0.6)), 2.5, false)

## 시공 도약, a teleporter. Idle it is a tall faceted diamond crystal turning about its long axis,
## burning white-blue inside, with a tilted neon ring round its waist carrying three small
## diamonds, light pillars up and down from its points and time ripples along the ring's plane.
## When it prepares to leap (the warning) the crystal GLITCHES: colour-split ghosts jitter off it,
## bright scan bars tear across it, it thins out and shards peel away in a stream toward the
## place it will land, where a vertical gate opens, a ring contracts onto the spot and a ghost of
## the crystal assembles. When it arrives the gate flares, a white shock ring and a cross of light
## burst out and the crystal snaps in out of a flicker while scattered shards rush back into it.
static func _warp(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, turn: float, elapsed: float, colour: Color, options: Dictionary) -> void:
	var infected := bool(enemy.get("infected", false))
	var warning := float(enemy.get("warning", 0.0))
	var attack := float(enemy.get("attack", 3.0))
	var progress := clampf(1.0 - warning / 1.0, 0.0, 1.0) if warning > 0.0 else 0.0
	var since_arrival := clampf(3.0 - attack, 0.0, 3.0) if warning <= 0.0 else 99.0
	var arriving := since_arrival < 0.7
	var tilt := -0.22
	var flatten := 0.30
	var neon_base := INFECTED_LIGHT if infected else Color(0.52, 0.60, 1.0)
	var neon := neon_base.lerp(Color("ad54cc") if infected else Color.WHITE, (0.12 if infected else 0.3) * progress)
	var spin_rate := 1.1 + 6.0 * progress
	var seed_value := int(options.seed)
	var yaw := elapsed * 0.9
	var tick := int(elapsed * 22.0)
	var dest := center
	if enemy.has("aim") and enemy.has("pos"): dest = center + (Vector2(enemy.aim) - Vector2(enemy.pos))
	var has_dest := warning > 0.0 and dest.distance_to(center) > 8.0
	var warp_glow := INFECTED_COLOUR if infected else Color(0.35, 0.40, 1.0)
	_back_glow(glow, center, body * (3.0 + progress), Color(warp_glow, 0.40 + 0.25 * progress))
	# ---- the place it is about to land
	if has_dest:
		_back_glow(glow, dest, body * 2.4, Color(warp_glow.lerp(neon, 0.3), 0.55 * progress))
		var gate_h := body * 1.9 * (0.3 + 0.7 * progress)
		var gate_w := body * 0.55 * (0.3 + 0.7 * progress)
		for layer in 3:
			var gate := PackedVector2Array()
			for step in 41:
				var a := TAU * float(step) / 40.0
				gate.append(dest + Vector2(cos(a) * gate_w * (1.0 - 0.22 * float(layer)), sin(a) * gate_h * (1.0 - 0.22 * float(layer))))
			TriBatch.on(canvas).polyline(gate, Color(neon.lerp(Color.WHITE, 0.2 * float(layer)), 0.7 - 0.15 * float(layer)), 2.2 - 0.4 * float(layer), false)
			(glow.loops as Array).append([gate, neon, 0.6])
		for k in 5:
			var swirl_angle := elapsed * 3.0 + float(k) * TAU / 5.0
			var swirl := PackedVector2Array()
			for step in 9:
				var f := float(step) / 8.0
				swirl.append(dest + Vector2(cos(swirl_angle + f * 1.6) * gate_w * (1.0 - f * 0.9), sin(swirl_angle + f * 1.6) * gate_h * (1.0 - f * 0.9)))
			TriBatch.on(canvas).polyline(swirl, Color(neon.lerp(Color.WHITE, 0.10 if infected else 0.55), 0.65), 1.4, false)
		var close := body * (3.4 - 2.2 * progress)
		TriBatch.on(canvas).arc(dest, close, 0.0, TAU, 56, Color(neon, 0.8), 2.0, false)
		for k in 4:
			var tick_angle := float(k) * PI * 0.5 + elapsed * 1.5
			TriBatch.on(canvas).line(dest + Vector2.from_angle(tick_angle) * close, dest + Vector2.from_angle(tick_angle) * (close - body * 0.4), Color(neon.lerp(Color.WHITE, 0.15 if infected else 0.8), 0.9), 2.0, false)
		_warp_crystal(canvas, glow, dest, body * (0.5 + 0.5 * progress), -yaw, neon, progress, 0.25 + 0.6 * progress * progress)
		# A stream of shards peeling off the crystal and racing to the gate.
		for k in 18:
			var u := fposmod(elapsed * 1.7 + float(k) / 18.0, 1.0)
			var lateral := sin(u * PI * 3.0 + float(k) * 1.7) * body * 0.30 * (1.0 - u)
			var at := center.lerp(dest, u) + (dest - center).orthogonal().normalized() * lateral
			var behind := center.lerp(dest, maxf(0.0, u - 0.06)) + (dest - center).orthogonal().normalized() * lateral
			TriBatch.on(canvas).line(behind, at, Color(neon, 0.6 * sin(u * PI) * progress), 1.6, false)
			NeonCut.sparkle(canvas, glow, at, body * 0.13 * sin(u * PI) * progress, neon.lerp(Color.WHITE, 0.12 if infected else 0.55))
	# ---- the crystal where it stands
	var solidity := 1.0
	var jitter := 0.0
	if warning > 0.0:
		solidity = 1.0 - 0.72 * progress * progress
		jitter = progress * (0.3 + 0.7 * _noise(tick, 3))
	elif arriving:
		solidity = clampf(since_arrival / 0.3, 0.15, 1.0)
		jitter = (1.0 - clampf(since_arrival / 0.5, 0.0, 1.0)) * (0.3 + 0.7 * _noise(tick, 5))
	# Colour-split ghosts jittering off it.
	if jitter > 0.02:
		var ghosts := [[-1.0, Color("260438")], [1.0, Color("8b22af")]] if infected else [[-1.0, Color(0.30, 0.85, 1.0)], [1.0, Color(1.0, 0.35, 0.80)]]
		for ghost in ghosts:
			var offset := Vector2(float(ghost[0]) * body * 0.45 * jitter * (0.5 + _noise(tick, 7)), (_noise(tick, 9) - 0.5) * body * 0.2 * jitter)
			_warp_crystal(canvas, glow, center + offset, body, yaw, ghost[1], progress, 0.35 * jitter)
	_warp_crystal(canvas, glow, center, body, yaw, neon, progress, solidity)
	# Scan bars tearing across it.
	if jitter > 0.05:
		for bar in 5:
			var y := (_noise(tick + bar, 11) - 0.5) * body * 2.8
			var shift := (_noise(tick + bar, 13) - 0.5) * body * 1.2 * jitter
			TriBatch.on(canvas).rect(Rect2(center + Vector2(-body * 0.95 + shift, y), Vector2(body * 1.9, maxf(1.5, body * 0.06))), Color(neon.lerp(Color.WHITE, 0.12 if infected else 0.6), 0.65 * jitter))
	# ---- the ring, pillars and ripples (they shrink and dim as it thins out)
	var ring_radius := body * 1.34 * (1.0 - 0.45 * progress * progress)
	var half_height := body * 1.45
	for sign in [-1.0, 1.0]:
		var tip := center + Vector2(0, half_height * sign)
		for layer: Array in [[0.30, 0.16], [0.14, 0.30], [0.05, 0.55]]:
			var width := body * float(layer[0]) * (1.0 + 0.2 * sin(elapsed * 3.0 + sign))
			var far := tip + Vector2(0, sign * body * (2.2 + 1.2 * progress))
			var shade := float(layer[1]) * (0.8 + 0.4 * progress) * solidity
			TriBatch.on(canvas).polygon_colours(PackedVector2Array([tip + Vector2(-width, 0), tip + Vector2(width, 0), far]), PackedColorArray([Color(neon, shade), Color(neon, shade), Color(neon, 0.0)]))
		NeonCut.sparkle(canvas, glow, tip, body * (0.45 + 0.15 * sin(elapsed * 4.0 + sign)) * (1.0 + 0.5 * progress) * solidity, neon)
	var period := 1.3 - 0.7 * progress
	for k in 3:
		var age := fposmod(elapsed, period) + float(k) * period
		if age >= 3.0 * period: continue
		var phase := age / (3.0 * period)
		var ripple := PackedVector2Array()
		for step in 29:
			var a := TAU * float(step) / 28.0
			ripple.append(center + Vector2(cos(a), sin(a) * flatten).rotated(tilt) * ring_radius * (1.1 + 1.5 * phase))
		TriBatch.on(canvas).polyline(ripple, Color(neon, 0.55 * (1.0 - phase) * solidity), 1.6, false)
	var segments := 36 # 64 until 2026-10-30 (perf: 384 triangles a ring)
	for half in 2:
		for j in segments:
			var a0 := TAU * float(j) / float(segments)
			var a1 := TAU * float(j + 1) / float(segments)
			var middle := (a0 + a1) * 0.5
			if (sin(middle) > 0.0) != (half == 1): continue
			var glint := pow(0.5 + 0.5 * cos(middle - elapsed * spin_rate), 4.0)
			var inner0 := center + Vector2(cos(a0), sin(a0) * flatten).rotated(tilt) * ring_radius
			var inner1 := center + Vector2(cos(a1), sin(a1) * flatten).rotated(tilt) * ring_radius
			var outer0 := center + Vector2(cos(a0), sin(a0) * flatten).rotated(tilt) * (ring_radius + body * 0.20)
			var outer1 := center + Vector2(cos(a1), sin(a1) * flatten).rotated(tilt) * (ring_radius + body * 0.20)
			var quad := PackedVector2Array([inner0, inner1, outer1, outer0])
			if Geometry2D.triangulate_polygon(quad).is_empty(): continue
			TriBatch.on(canvas).polygon(quad, Color(neon, (0.35 + 0.45 * glint) * solidity))
			TriBatch.on(canvas).line(inner0, inner1, Color(0.9, 0.93, 1.0, 0.85 * solidity), 1.4, false)
			TriBatch.on(canvas).line(outer0, outer1, Color(1, 1, 1, 0.95 * solidity), 1.6, false)
		for k in 3:
			var angle := elapsed * (0.9 + 2.5 * progress) + float(k) * TAU / 3.0
			if (sin(angle) > 0.0) != (half == 1): continue
			var at := center + Vector2(cos(angle), sin(angle) * flatten).rotated(tilt) * (ring_radius + body * 0.10)
			_glow_diamond(canvas, glow, at, body * 0.10, body * 0.22, -PI * 0.5 + tilt * 0.4, Color(0.7, 0.8, 1.0), 0.9 * solidity)
	# ---- arrival
	if arriving:
		var phase := since_arrival / 0.7
		var burst := body * (0.6 + 3.4 * phase)
		TriBatch.on(canvas).arc(center, burst, 0.0, TAU, 64, Color(1, 1, 1, 0.9 * (1.0 - phase)), 3.0 * (1.0 - phase) + 1.0, false)
		TriBatch.on(canvas).arc(center, burst * 0.62, 0.0, TAU, 48, Color(neon, 0.8 * (1.0 - phase)), 2.0, false)
		(glow.spots as Array).append([center, body * (1.5 + 2.0 * (1.0 - phase)), Color(0.8, 0.9, 1.0, 0.7 * (1.0 - phase))])
		for k in 4:
			var d := Vector2.from_angle(float(k) * PI * 0.5 + 0.0)
			TriBatch.on(canvas).line(center - d * burst * 1.4, center + d * burst * 1.4, Color(1, 1, 1, 0.65 * (1.0 - phase)), 2.0, false)
		for k in 12:
			var inward := clampf(1.0 - phase * 1.6, 0.0, 1.0)
			var shard_angle := float(k) * TAU / 12.0 + 0.3
			var at := center + Vector2.from_angle(shard_angle) * body * (0.3 + 2.4 * inward)
			NeonCut.sparkle(canvas, glow, at, body * 0.14 * inward, Color(0.85, 0.9, 1.0))

## 절단자, after the concept picture: a glossy dark violet arrowhead with a deep V cut in its
## tail and a second, glowing chevron inlaid on top of it, every edge burning pink-white and red
## lightning forking across it, a magenta flame and speed streaks behind.
static func _rush(canvas: CanvasItem, glow: Dictionary, enemy: Dictionary, center: Vector2, body: float, elapsed: float, aim: Vector2, colour: Color, options: Dictionary) -> void:
	var velocity := Vector2(enemy.get("velocity", Vector2.ZERO))
	var warning := float(enemy.get("warning", 0.0))
	var heading := center.angle_to_point(aim)
	if warning <= 0.0 and velocity.length() > 40.0: heading = velocity.angle()
	var forward := Vector2.from_angle(heading)
	var back := -forward
	var side := back.orthogonal()
	var dashing := float(enemy.get("dash", 0.0)) > 0.0
	var size := body * 1.02
	var heat := 0.55 + 0.45 * sin(elapsed * 8.0) + (0.4 if warning > 0.0 or dashing else 0.0)
	var seed_value := int(options.seed)
	_back_glow(glow, center, size * 2.2, Color(1.0, 0.15, 0.65, 0.35 + 0.15 * heat))
	# The flame grows out of the V notch itself (it hung free of the body before, user report 2026-10-21).
	NeonSpecials._flame(glow, center + back * size * 0.22, back, size * (3.4 if dashing else 1.8), size * 0.42, colour, elapsed, seed_value)
	_rush_trail(canvas, glow, enemy, size, elapsed, seed_value, center, back)
	var spin := Basis(Vector3(0, 0, 1), heading) * Basis(Vector3(1, 0, 0), 0.20 * sin(elapsed * 2.5))
	var nose := spin * Vector3(size, 0, 0)
	var top := spin * Vector3(-0.02 * size, 0, 0.32 * size)
	var bottom := spin * Vector3(-0.02 * size, 0, -0.32 * size)
	var left := spin * Vector3(-0.88 * size, 1.00 * size, 0)
	var right := spin * Vector3(-0.88 * size, -1.00 * size, 0)
	var notch := spin * Vector3(-0.30 * size, 0, 0.04 * size)
	var mid_left := spin * Vector3(-0.45 * size, 0.52 * size, 0.16 * size)
	var mid_right := spin * Vector3(-0.45 * size, -0.52 * size, 0.16 * size)
	var fore_left := spin * Vector3(0.42 * size, 0.26 * size, 0.16 * size)
	var fore_right := spin * Vector3(0.42 * size, -0.26 * size, 0.16 * size)
	var faces := [
		[nose, top, fore_left], [nose, fore_left, left], [fore_left, top, mid_left], [fore_left, mid_left, left], [top, notch, mid_left], [mid_left, notch, left],
		[nose, top, fore_right], [nose, fore_right, right], [fore_right, top, mid_right], [fore_right, mid_right, right], [top, notch, mid_right], [mid_right, notch, right],
		[nose, bottom, left], [nose, bottom, right], [bottom, left, notch], [bottom, right, notch]]
	_solid(canvas, glow, center, faces, Color(0.08, 0.02, 0.17), Color(0.78, 0.54, 0.96), Color(1.0, 0.32, 0.82), 1.0, false)
	# Barbs (user request 2026-10-21: sharper, meaner): serrated teeth along both leading edges, a long
	# prong trailing from each wing tip and the nose drawn out to a needle; two-tone like the body.
	var barb_dark := Color(0.20, 0.04, 0.30)
	var barb_lit := Color(0.92, 0.55, 1.0)
	for wing: Vector3 in [left, right]:
		var edge_from := Vector2(nose.x, nose.y)
		var edge_to := Vector2(wing.x, wing.y)
		var out := (edge_to - edge_from).orthogonal().normalized()
		if out.dot(edge_from.lerp(edge_to, 0.5)) < 0.0: out = -out
		for k in 3:
			var f := 0.28 + 0.22 * float(k)
			var root := center + edge_from.lerp(edge_to, f)
			var root2 := center + edge_from.lerp(edge_to, f + 0.12)
			var tip := root2 + out * size * (0.22 + 0.05 * float(k)) + (edge_to - edge_from).normalized() * size * 0.10
			TriBatch.on(canvas).polygon(PackedVector2Array([root, tip, root2]), barb_dark)
			TriBatch.on(canvas).polygon(PackedVector2Array([root, tip, root.lerp(root2, 0.5)]), barb_lit)
			TriBatch.on(canvas).polyline(PackedVector2Array([root, tip, root2]), Color(1.0, 0.45, 0.88, 0.95), 1.4, false)
		var prong_root := center + edge_to
		var prong_tip := prong_root + back * size * 0.55 + (edge_to - edge_from).normalized() * size * 0.12
		var prong_side := (prong_tip - prong_root).orthogonal().normalized() * size * 0.07
		TriBatch.on(canvas).polygon(PackedVector2Array([prong_root + prong_side, prong_tip, prong_root - prong_side]), barb_dark)
		TriBatch.on(canvas).polyline(PackedVector2Array([prong_root + prong_side, prong_tip, prong_root - prong_side]), Color(1.0, 0.45, 0.88, 0.95), 1.4, false)
		(glow.spots as Array).append([prong_tip, size * 0.25, Color(1.0, 0.3, 0.75, 0.35)])
	var needle := center + Vector2(nose.x, nose.y) + forward * size * 0.35
	var needle_side := forward.orthogonal() * size * 0.06
	TriBatch.on(canvas).polygon(PackedVector2Array([center + Vector2(nose.x, nose.y) + needle_side, needle, center + Vector2(nose.x, nose.y) - needle_side]), barb_lit)
	(glow.spots as Array).append([needle, size * 0.3, Color(1.0, 0.85, 0.95, 0.4)])
	# The true outline, V cut and all (a convex hull would close the notch).
	var silhouette := PackedVector2Array([center + Vector2(nose.x, nose.y), center + Vector2(left.x, left.y), center + Vector2(notch.x, notch.y), center + Vector2(right.x, right.y), center + Vector2(nose.x, nose.y)])
	TriBatch.on(canvas).polyline(silhouette, Color(1.0, 0.45, 0.88, 0.9), 4.0, false)
	TriBatch.on(canvas).polyline(silhouette, Color(1.0, 0.95, 0.99), 1.4, false)
	(glow.loops as Array).append([silhouette, Color(1.0, 0.3, 0.8), 1.1])
	# The inlaid chevron: a second, smaller arrowhead lying on the first, glowing at its edges.
	var chev_nose := spin * Vector3(0.64 * size, 0, 0.30 * size)
	var chev_left := spin * Vector3(-0.58 * size, 0.62 * size, 0.30 * size)
	var chev_inner := spin * Vector3(-0.14 * size, 0, 0.33 * size)
	var chev_right := spin * Vector3(-0.58 * size, -0.62 * size, 0.30 * size)
	var chev_in_left := spin * Vector3(-0.30 * size, 0.30 * size, 0.32 * size)
	var chev_in_right := spin * Vector3(-0.30 * size, -0.30 * size, 0.32 * size)
	var ridge_faces := [[chev_nose, chev_left, chev_in_left], [chev_nose, chev_in_left, chev_inner], [chev_nose, chev_inner, chev_in_right], [chev_nose, chev_in_right, chev_right]]
	if chev_nose.z > -0.05:
		var ridge_points := PackedVector2Array()
		var ridge_colours := PackedColorArray()
		var tones := [Color(0.58, 0.30, 0.82), Color(0.90, 0.62, 1.0), Color(0.90, 0.62, 1.0), Color(0.58, 0.30, 0.82)]
		for index in ridge_faces.size():
			for corner: Vector3 in ridge_faces[index]:
				ridge_points.append(center + Vector2(corner.x, corner.y)); ridge_colours.append(tones[index])
		NeonCut.triangles(canvas, ridge_points, ridge_colours)
		var chev_loop := PackedVector2Array([center + Vector2(chev_nose.x, chev_nose.y), center + Vector2(chev_left.x, chev_left.y), center + Vector2(chev_in_left.x, chev_in_left.y), center + Vector2(chev_inner.x, chev_inner.y), center + Vector2(chev_in_right.x, chev_in_right.y), center + Vector2(chev_right.x, chev_right.y), center + Vector2(chev_nose.x, chev_nose.y)])
		TriBatch.on(canvas).polyline(chev_loop, Color(1.0, 0.35, 0.85, 0.85), 4.5, false)
		TriBatch.on(canvas).polyline(chev_loop, Color(1.0, 0.92, 0.98, 1.0), 1.6, false)
		(glow.loops as Array).append([chev_loop, Color(1.0, 0.3, 0.8), 1.0])
	# Red lightning forking across the whole face, re-forming a dozen times a second.
	var flicker := int(elapsed * 12.0)
	var stems := [[top, nose], [top, left], [top, right], [fore_left, mid_left], [fore_right, mid_right], [mid_left, notch], [mid_right, notch], [fore_left, left], [fore_right, right], [nose.lerp(top, 0.5), mid_left], [nose.lerp(top, 0.5), mid_right], [chev_left, left], [chev_right, right]]
	for stem: Array in stems:
		var a: Vector3 = stem[0]
		var b: Vector3 = stem[1]
		if (a.z + b.z) * 0.5 < -0.02: continue
		var bolt_line := _lightning(center + Vector2(a.x, a.y), center + Vector2(b.x, b.y), size * 0.045, 5, seed_value + flicker + int(a.x))
		TriBatch.on(canvas).polyline(bolt_line, Color(1.0, 0.18, 0.45, 0.85), 3.0, false)
		TriBatch.on(canvas).polyline(bolt_line, Color(1.0, 0.82, 0.92, 0.95), 1.0, false)
		(glow.loops as Array).append([bolt_line, Color(1.0, 0.25, 0.6), 0.5 + 0.2 * heat])
		var middle := bolt_line[bolt_line.size() / 2]
		var branch := _lightning(middle, middle + (center + Vector2(b.x, b.y) - middle).rotated(0.9) * 0.45, size * 0.03, 3, seed_value + flicker + 5)
		TriBatch.on(canvas).polyline(branch, Color(1.0, 0.4, 0.7, 0.75), 1.4, false)
	(glow.spots as Array).append([center, size * 1.3, Color(1.0, 0.2, 0.65, 0.22 + 0.15 * heat)])

## A phase change round a boss (user request 2026-10-20: stronger every time): three shock rings
## racing out, long rays of light, a ring of shards flung outward and a white core flash.
## `flash` counts down from `span` seconds.
static func _phase_burst(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, flash: float, span: float, colour: Color) -> void:
	var t := clampf(1.0 - flash / span, 0.0, 1.0)
	var fade := 1.0 - t
	for k in 3:
		var ring := clampf(t * 1.4 - float(k) * 0.18, 0.0, 1.0)
		if ring <= 0.0 or ring >= 1.0: continue
		var r := radius * (1.2 + 6.0 * ring)
		TriBatch.on(canvas).arc(center, r, 0.0, TAU, 96, Color(colour, 0.5 * (1.0 - ring)), 14.0 * (1.0 - ring) + 2.0, false)
		TriBatch.on(canvas).arc(center, r, 0.0, TAU, 96, Color(1.0, 0.97, 0.92, 0.9 * (1.0 - ring)), 3.0 * (1.0 - ring) + 1.0, false)
	for k in 18:
		var angle := float(k) * TAU / 18.0 + 0.3 * sin(float(k) * 2.7)
		var d := Vector2.from_angle(angle)
		var length := radius * (2.0 + 5.0 * t) * (0.7 + 0.3 * sin(float(k) * 1.9))
		var side := d.orthogonal() * radius * 0.07 * fade
		TriBatch.on(canvas).polygon(PackedVector2Array([center + side, center + d * length, center - side]), Color(colour.lerp(Color.WHITE, 0.5), 0.55 * fade))
	for k in 14:
		var d := Vector2.from_angle(float(k) * TAU / 14.0 + 0.2)
		var at := center + d * radius * (1.1 + 4.0 * t)
		var shard := PackedVector2Array([at + d * 10.0 * fade, at + d.orthogonal() * 3.0, at - d * 6.0, at - d.orthogonal() * 3.0])
		TriBatch.on(canvas).polygon(shard, Color(colour.lightened(0.3), fade))
	if t < 0.3: TriBatch.on(canvas).circle(center, radius * (1.0 + 1.5 * t), Color(1.0, 0.97, 0.92, 0.7 * (1.0 - t / 0.3)))
	(glow.spots as Array).append([center, radius * (3.0 + 3.0 * t), Color(colour, 0.6 * fade)])

## Final boss from phase 2: a turning halo of thin red-violet light behind the rings.
static func _observer_halo(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, elapsed: float, phase: int) -> void:
	var red := Color(1.0, 0.2, 0.35)
	for k in 2 + phase:
		var r := radius * (3.15 + 0.22 * float(k))
		var start := elapsed * (0.3 + 0.1 * float(k)) * (1.0 if k % 2 == 0 else -1.0)
		for arc in 3:
			var a0 := start + float(arc) * TAU / 3.0
			TriBatch.on(canvas).arc(center, r, a0, a0 + 1.4, 24, Color(red, 0.35 + 0.1 * float(phase - 2)), 2.0, false)
	_back_glow(glow, center, radius * 4.2, Color(red, 0.18 + 0.06 * float(phase - 2)))

## 각성 crown: long blades of violet and gold behind the body, breathing outward, sparks at the tips.
static func _observer_crown(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, elapsed: float, phase: int) -> void:
	var blades := 12 if phase < 4 else 16
	for k in blades:
		var angle := float(k) * TAU / float(blades) - elapsed * 0.08
		var d := Vector2.from_angle(angle)
		var long_one := k % 2 == 0
		var reach := radius * ((3.3 if long_one else 2.7) + 0.15 * sin(elapsed * 2.0 + float(k)))
		var base := center + d * radius * 1.5
		var half := d.orthogonal() * radius * (0.16 if long_one else 0.11)
		var tip := center + d * reach
		var gold := Color(1.0, 0.80, 0.38)
		var violet := Color(0.58, 0.30, 1.0)
		var tone := gold if long_one else violet
		TriBatch.on(canvas).polygon(PackedVector2Array([base + half, tip, base - half]), Color(tone.darkened(0.45), 0.95))
		TriBatch.on(canvas).polygon(PackedVector2Array([base + half * 0.4, tip, base]), Color(tone, 0.9))
		TriBatch.on(canvas).polyline(PackedVector2Array([base + half, tip, base - half]), Color(tone.lightened(0.5), 0.95), 1.4, false)
		(glow.spots as Array).append([tip, radius * 0.35, Color(tone, 0.45)])

## The evolved form (2026-10-21): two great wings of crimson blades edged in gold, beating slowly, with
## light running along their edges -- behind everything else.
static func _observer_wings(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, elapsed: float) -> void:
	var beat := sin(elapsed * 1.3)
	for side: float in [-1.0, 1.0]:
		for k in 6:
			var spread := deg_to_rad(-62.0 + 22.0 * float(k)) + 0.10 * beat * side
			var d := Vector2(side * cos(spread), sin(spread) - 0.25)
			d = d.normalized()
			var base := center + Vector2(side * radius * 1.3, -radius * 0.3)
			var length := radius * (4.4 - 0.35 * absf(float(k) - 2.0))
			var tip := base + d * length
			var w := d.orthogonal() * radius * (0.22 - 0.02 * float(k))
			var bend := d.orthogonal() * side * radius * 0.35
			var blade := PackedVector2Array([base + w, base.lerp(tip, 0.55) + bend + w * 0.6, tip, base.lerp(tip, 0.55) + bend - w * 0.6, base - w])
			# Plain triangle fans (a bent blade is not always a simple polygon to triangulate).
			var hub := base.lerp(tip, 0.45) + bend * 0.8
			var fan := PackedVector2Array()
			var fan_colours := PackedColorArray()
			for i in blade.size():
				for p: Vector2 in [hub, blade[i], blade[(i + 1) % blade.size()]]:
					fan.append(p); fan_colours.append(Color(0.32, 0.03, 0.10, 0.96))
			for p: Vector2 in [base, base.lerp(tip, 0.55) + bend + w * 0.2, tip]:
				fan.append(p); fan_colours.append(Color(0.85, 0.16, 0.30, 0.95))
			NeonCut.triangles(canvas, fan, fan_colours)
			TriBatch.on(canvas).polyline(blade + PackedVector2Array([blade[0]]), Color(1.0, 0.82, 0.42, 0.95), 1.8, false)
			var run := fposmod(elapsed * 0.7 + float(k) * 0.13, 1.0)
			(glow.spots as Array).append([base.lerp(tip, run), radius * 0.35, Color(1.0, 0.6, 0.3, 0.45)])
		(glow.spots as Array).append([center + Vector2(side * radius * 3.0, -radius * 0.8), radius * 3.0, Color(1.0, 0.2, 0.35, 0.18)])

## Phase 4: the heap splits along burning cracks that flicker, and lightning jumps across it.
static func _observer_cracks(canvas: CanvasItem, glow: Dictionary, center: Vector2, radius: float, elapsed: float, seed_value: int) -> void:
	var flicker := 0.7 + 0.3 * sin(elapsed * 17.0) * sin(elapsed * 5.3)
	for k in 6:
		var d := Vector2.from_angle(float(k) * TAU / 6.0 + 0.4)
		var line := _lightning(center + d * radius * 0.82, center + d * radius * 1.12, radius * 0.06, 5, seed_value + k)
		TriBatch.on(canvas).polyline(line, Color(1.0, 0.3, 0.3, 0.8 * flicker), 4.0, false)
		TriBatch.on(canvas).polyline(line, Color(1.0, 0.9, 0.8, flicker), 1.5, false)
	var jump := int(elapsed * 9.0)
	for k in 2:
		var a := Vector2.from_angle(_noise(seed_value + jump, k) * TAU) * radius * 1.05
		var b := Vector2.from_angle(_noise(seed_value + jump, k + 7) * TAU) * radius * 2.4
		var bolt := _lightning(center + a, center + b, radius * 0.18, 8, jump + k)
		TriBatch.on(canvas).polyline(bolt, Color(1.0, 0.25, 0.4, 0.75), 3.0, false)
		TriBatch.on(canvas).polyline(bolt, Color(1, 1, 1, 0.9), 1.0, false)
		(glow.loops as Array).append([bolt, Color(1.0, 0.3, 0.4), 0.8])

## A shield plate cracks with its own health (`part` 0..1 of EYE_PLATE_HEALTH): stage 0 above
## SHIELD_CRACKS[0], then one stage per threshold passed (user requests 2026-10-20/21).
const SHIELD_CRACKS := [0.75, 0.50, 0.25]

static func shield_crack_stage(part: float) -> int:
	part = clampf(part, 0.0, 1.0)
	var stage := 0
	for limit: float in SHIELD_CRACKS:
		if part < limit: stage += 1
	return stage

## Modelled cracks over one shield plate: a jagged dark fissure lit by a thin hot seam, more and
## longer with each stage; the last stage glows and flickers.
static func _shield_cracks(canvas: CanvasItem, plate: PackedVector2Array, middle: Vector2, stage: int, seed_value: int, elapsed: float) -> void:
	var count := stage * 2 - 1
	for k in count:
		var from: Vector2 = plate[(k * 3 + seed_value) % plate.size()]
		var to := middle.lerp(plate[(k * 5 + seed_value + 4) % plate.size()], 0.35 + 0.2 * float(stage))
		var line := _lightning(from.lerp(middle, 0.15), to, from.distance_to(to) * 0.12, 5, seed_value * 7 + k)
		TriBatch.on(canvas).polyline(line, Color(0.02, 0.0, 0.05, 0.95), 2.6, false)
		var heat := 0.55 + 0.45 * sin(elapsed * 9.0 + float(k)) if stage >= 3 else 0.6
		TriBatch.on(canvas).polyline(line, Color(1.0, 0.55, 0.85, 0.35 + 0.35 * heat * float(stage) / 3.0), 1.0, false)
