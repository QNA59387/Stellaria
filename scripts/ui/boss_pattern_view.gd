extends RefCounted
## Drawing for the boss pattern library (BossMoves): each pattern's telegraph while the boss winds
## up, and the hazards it leaves (zones, embers and pools, marks, falling stars, safe circles,
## clones, the open weak point, summoned rocks' burst timers, the closing arena). Colours follow the
## phase ramp (BossMoves.colour).
##
## Quality pass (user request 2026-10-20: "스킬 이펙트 퀄리티가 너무 제각각"): every effect is built
## from the same few layered pieces — glow lines (soft band, colour, white core), rune circles,
## gradient discs and rings, motes drawn in toward a point — so no pattern is a bare circle or dot.

const BossMoves = preload("res://scripts/combat/boss_moves.gd")
const NeonCut = preload("res://scripts/ui/neon_cut.gd")
const CRYSTAL_COLOUR := Color(0.35, 1.0, 0.70)
const WHITE_HOT := Color(1.0, 0.97, 0.92)
const SAFE_GREEN := Color(0.40, 1.0, 0.60)
const Fonts = preload("res://scripts/ui/fonts.gd")

## --- Shared pieces ---

## A line of light: a wide soft band, the colour and a white-hot core.
static func _glow_line(c: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float, strength: float = 1.0) -> void:
	c.draw_line(a, b, Color(col, 0.18 * strength), width * 3.0, false)
	c.draw_line(a, b, Color(col, 0.75 * strength), width, false)
	c.draw_line(a, b, Color(WHITE_HOT, 0.85 * strength), maxf(1.0, width * 0.3), false)

## A ring of light (same three layers as `_glow_line`).
static func _glow_ring(c: CanvasItem, at: Vector2, r: float, col: Color, width: float, strength: float = 1.0, from: float = 0.0, to: float = TAU) -> void:
	var steps := maxi(16, int(r * 0.4))
	c.draw_arc(at, r, from, to, steps, Color(col, 0.18 * strength), width * 3.0, false)
	c.draw_arc(at, r, from, to, steps, Color(col, 0.8 * strength), width, false)
	c.draw_arc(at, r, from, to, steps, Color(WHITE_HOT, 0.8 * strength), maxf(1.0, width * 0.3), false)

## A disc that is faint in the middle and strong at its edge (a danger area), `alpha` at the edge.
static func _danger_disc(c: CanvasItem, at: Vector2, r: float, col: Color, alpha: float) -> void:
	var steps := 40
	for k in steps:
		var d0 := Vector2.from_angle(float(k) * TAU / float(steps))
		var d1 := Vector2.from_angle(float(k + 1) * TAU / float(steps))
		c.draw_polygon(PackedVector2Array([at, at + d0 * r, at + d1 * r]), PackedColorArray([Color(col, alpha * 0.25), Color(col, alpha), Color(col, alpha)]))

## A band between two radii fading toward `outer`.
static func _danger_band(c: CanvasItem, at: Vector2, inner: float, outer: float, col: Color, alpha: float, from: float = 0.0, to: float = TAU) -> void:
	var steps := 48
	for k in steps:
		var a0 := lerpf(from, to, float(k) / float(steps))
		var a1 := lerpf(from, to, float(k + 1) / float(steps))
		var d0 := Vector2.from_angle(a0)
		var d1 := Vector2.from_angle(a1)
		c.draw_polygon(PackedVector2Array([at + d0 * inner, at + d0 * outer, at + d1 * outer, at + d1 * inner]), PackedColorArray([Color(col, alpha), Color(col, alpha * 0.2), Color(col, alpha * 0.2), Color(col, alpha)]))

## A rune circle: a ring, ticks turning one way and broken arcs turning the other; `ready` (0..1)
## fills a charge arc round it.
static func _rune(c: CanvasItem, at: Vector2, r: float, col: Color, time: float, ready: float, strength: float = 1.0) -> void:
	_glow_ring(c, at, r, col, 2.0, 0.8 * strength)
	for k in 16:
		var a := float(k) * TAU / 16.0 + time * 0.8
		var long_tick := k % 4 == 0
		c.draw_line(at + Vector2.from_angle(a) * r * 0.86, at + Vector2.from_angle(a) * r * (0.72 if long_tick else 0.8), Color(col.lightened(0.3), 0.85 * strength), 2.0 if long_tick else 1.2, false)
	for k in 3:
		var a0 := -time * 1.3 + float(k) * TAU / 3.0
		c.draw_arc(at, r * 0.62, a0, a0 + 1.3, 16, Color(col, 0.7 * strength), 2.0, false)
	if ready > 0.0: _glow_ring(c, at, r * 1.12, col.lerp(WHITE_HOT, 0.3), 3.0, strength, -PI * 0.5, -PI * 0.5 + TAU * ready)

## Motes of light drawn in toward `at` from `reach` away, faster as `ready` rises.
static func _gather(c: CanvasItem, at: Vector2, reach: float, col: Color, time: float, ready: float, count: int = 14) -> void:
	for k in count:
		var cycle := fposmod(time * (0.7 + 1.3 * ready) + float(k) / float(count), 1.0)
		var angle := float(k) * TAU / float(count) + time * 0.6 + (1.0 - cycle) * 1.2
		var distance := reach * (1.0 - cycle) + 8.0
		var mote := at + Vector2.from_angle(angle) * distance
		var behind := at + Vector2.from_angle(angle - 0.15) * (distance + 14.0)
		c.draw_line(behind, mote, Color(col.lightened(0.3), 0.6 * cycle), 2.0, false)
		c.draw_circle(mote, 1.0 + 2.2 * cycle, Color(WHITE_HOT, 0.9 * cycle))

## Sparks flung out of `at` (a short burst, `t` 0..1).
static func _sparks(c: CanvasItem, at: Vector2, reach: float, col: Color, t: float, count: int, seed_value: int) -> void:
	for k in count:
		var d := Vector2.from_angle(float(k) * TAU / float(count) + float(seed_value % 7))
		var from := at + d * reach * t
		c.draw_line(from, from + d * reach * 0.25 * (1.0 - t), Color(col.lerp(WHITE_HOT, 0.5), 1.0 - t), 2.0, false)

## A crosshair: four brackets closing in on `at` as `ready` rises.
static func _crosshair(c: CanvasItem, at: Vector2, r: float, col: Color, ready: float) -> void:
	var gap := r * (1.0 + 0.6 * (1.0 - ready))
	for k in 4:
		var d := Vector2.from_angle(float(k) * PI * 0.5 + PI * 0.25)
		var corner := at + d * gap
		c.draw_line(corner, corner - d.rotated(PI * 0.25) * r * 0.35, Color(col, 0.9), 2.5, false)
		c.draw_line(corner, corner - d.rotated(-PI * 0.25) * r * 0.35, Color(col, 0.9), 2.5, false)

## --- Telegraphs ---

## The telegraph of boss `e`'s pattern (drawn while `e.warning` counts down).
static func telegraph(c: CanvasItem, s: RefCounted, e: Dictionary, glows: Array) -> void:
	var id := int(e.get("move", 0))
	if id == 0 or float(e.get("warning", 0.0)) <= 0.0: return
	var col: Color = BossMoves.colour(e)
	var ready := 1.0 - float(e.warning) / maxf(0.01, float(e.get("warning_total", 1.0)))
	var time: float = s.elapsed
	var pulse: float = 0.5 + 0.5 * sin(time * (8.0 + 14.0 * ready))
	var at: Vector2 = e.pos
	var r := float(e.radius)
	var n := int(e.get("move_n", 1))
	var aim: Vector2 = Vector2(e.get("aim", s.player))
	var direction := at.direction_to(aim) if aim.distance_squared_to(at) > 1.0 else Vector2.DOWN
	# Every telegraph: light drawn into the body, stronger for heavy patterns.
	var heavy: bool = BossMoves.Patterns.weight_of(id) == BossMoves.Patterns.Weight.HEAVY
	_gather(c, at, r * (2.6 if heavy else 1.9), col, time, ready, 18 if heavy else 10)
	glows.append([at, r * (1.6 + 1.2 * ready), Color(col, (0.35 if heavy else 0.2) * (0.5 + 0.5 * ready))])
	match id:
		1: # aimed lasers: beams of light gathering on the aim, a reticle on the target
			var count := BossMoves.Patterns.count(1, n) + (1 if n >= 2 and int(e.kind) == 13 else 0)
			for k in count:
				var spread := (float(k) - float(count - 1) * 0.5) * 0.16 * (1.0 - 0.5 * ready)
				_glow_line(c, at + direction.rotated(spread) * r, at + direction.rotated(spread) * 1500.0, col, 1.0 + 2.5 * ready, 0.35 + 0.5 * ready)
			_crosshair(c, aim, 26.0, col.lerp(WHITE_HOT, 0.4), ready)
			glows.append([at + direction * r, r * (0.6 + ready), Color(col, 0.6 * ready)])
		2: # dash: the lane fills from the boss outward; chevrons race down it; fire gathers behind
			var side := direction.orthogonal() * r
			var far := at + direction * 900.0
			var filled := at + direction * 900.0 * ready
			c.draw_polygon(PackedVector2Array([at + side, far + side, far - side, at - side]), PackedColorArray([Color(col, 0.10), Color(col, 0.02), Color(col, 0.02), Color(col, 0.10)]))
			c.draw_colored_polygon(PackedVector2Array([at + side, filled + side, filled - side, at - side]), Color(col, 0.12 + 0.12 * pulse))
			_glow_line(c, at + side, far + side, col, 2.0, 0.6 + 0.3 * pulse)
			_glow_line(c, at - side, far - side, col, 2.0, 0.6 + 0.3 * pulse)
			for k in 9:
				var d: float = fposmod(float(k) * 100.0 + time * (200.0 + 600.0 * ready), 900.0)
				var tip := at + direction * d
				c.draw_polyline(PackedVector2Array([tip - direction * 18.0 + side * 0.45, tip, tip - direction * 18.0 - side * 0.45]), Color(col.lerp(WHITE_HOT, 0.4), 0.85), 4.0, false)
			_gather(c, at - direction * r * 1.2, r * 1.2, Color(1.0, 0.6, 0.2), time, ready, 10)
		3: # stop-turn ring: a rune with the ring's shots already sitting on it
			var ring_r := r * (1.3 + 0.6 * ready)
			_rune(c, at, ring_r, col, time, ready)
			var shots := BossMoves.Patterns.count(3, n)
			for k in shots:
				var dot: Vector2 = at + Vector2.from_angle(float(k) * TAU / float(shots) + time * 0.5) * ring_r
				c.draw_circle(dot, 4.5, Color(col, 0.9))
				c.draw_circle(dot, 2.0, WHITE_HOT)
				glows.append([dot, 12.0, Color(col, 0.5)])
		4: # spiral: tapered arms of light turning faster and faster
			var arms := 2 + (n - 1) if int(e.kind) == 14 else 2
			for arm in arms:
				var left := PackedVector2Array()
				var right := PackedVector2Array()
				for k in 14:
					var f := float(k) / 13.0
					var a := time * (2.0 + 6.0 * ready) + float(arm) * TAU / float(arms) + f * 1.8
					var p := at + Vector2.from_angle(a) * r * (0.7 + 2.2 * f)
					var w := r * 0.16 * (1.0 - f) + 1.0
					left.append(p + Vector2.from_angle(a).orthogonal() * w)
					right.append(p - Vector2.from_angle(a).orthogonal() * w)
				right.reverse()
				var arm_shape := left + right
				if not Geometry2D.triangulate_polygon(arm_shape).is_empty(): c.draw_colored_polygon(arm_shape, Color(col, 0.35 + 0.4 * ready))
				c.draw_polyline(left, Color(WHITE_HOT, 0.6 * ready + 0.2), 1.5, false)
			_rune(c, at, r * 1.4, col, time, ready, 0.6)
		5: # marks: a sphere of light rises from the body, trailing sparks, ready to scatter
			var orb := at + Vector2(0, -r * (1.0 + 2.2 * ready))
			_glow_line(c, at, orb, col, 3.0, 0.5)
			c.draw_circle(orb, r * 0.32, Color(col, 0.6))
			c.draw_circle(orb, r * 0.18, WHITE_HOT)
			_rune(c, orb, r * 0.55, col, time, ready, 0.8)
			glows.append([orb, r * 1.4, Color(col, 0.7)])
		8: # summons: tendrils of light reaching for the spots the rocks will rise from
			var count := BossMoves.Patterns.count(8, n)
			for k in count:
				var a := float(k) * TAU / float(count) + time * 0.4
				var spot := (Vector2(640, 380) + Vector2.from_angle(a) * 300.0).clamp(Vector2(80, 130), Vector2(1200, 640))
				var tip := at.lerp(spot, ready)
				var bend := (tip - at).orthogonal().normalized() * 30.0 * sin(time * 5.0 + float(k))
				var path := PackedVector2Array()
				for step in 9:
					var f := float(step) / 8.0
					path.append(at.lerp(tip, f) + bend * sin(f * PI))
				c.draw_polyline(path, Color(col, 0.3), 9.0, false)
				c.draw_polyline(path, Color(col, 0.9), 3.0, false)
				c.draw_polyline(path, Color(WHITE_HOT, 0.8), 1.0, false)
				_rune(c, spot, 30.0, col, time, ready, ready)
		9: # weak point opening: light splits the shell from inside
			for k in 8:
				var d := Vector2.from_angle(float(k) * TAU / 8.0 + 0.2)
				_glow_line(c, at + d * r * 0.2, at + d * r * (0.6 + 1.2 * ready), Color(1.0, 0.92, 0.7), 2.0 + 3.0 * ready, ready)
			c.draw_circle(at, r * 0.3 * (0.5 + ready), Color(WHITE_HOT, 0.9))
		10, 12: # fan / orb: a lit wedge toward where the player is heading, edged in light
			var ahead: Vector2 = s.player + s.velocity * 0.45
			var a0 := at.angle_to_point(ahead)
			var spread := 0.9 * (1.0 + 0.15 * float(n - 1)) if id == 10 else 0.22
			var reach := 560.0
			var fan := PackedVector2Array([at])
			var colours := PackedColorArray([Color(col, 0.30)])
			for k in 13:
				fan.append(at + Vector2.from_angle(a0 - spread * 0.5 + spread * float(k) / 12.0) * reach)
				colours.append(Color(col, 0.02))
			c.draw_polygon(fan, colours)
			_glow_line(c, at, fan[1], col, 2.0, 0.5 + 0.4 * ready)
			_glow_line(c, at, fan[fan.size() - 1], col, 2.0, 0.5 + 0.4 * ready)
			for k in 4:
				var arc_r := fposmod(time * (220.0 + 400.0 * ready) + float(k) * 140.0, reach)
				c.draw_arc(at, arc_r, a0 - spread * 0.5, a0 + spread * 0.5, 24, Color(col.lerp(WHITE_HOT, 0.4), 0.6 * (1.0 - arc_r / reach)), 2.5, false)
			if id == 10:
				var shots := BossMoves.Patterns.count(10, n)
				for k in shots:
					var dot := at + Vector2.from_angle(a0 + spread * (float(k) / float(maxi(1, shots - 1)) - 0.5)) * r * 1.4
					c.draw_circle(dot, 3.5 + 1.5 * ready, Color(col.lerp(WHITE_HOT, 0.5), 0.9))
			else:
				var orb := at + direction * r * 1.2
				c.draw_circle(orb, r * 0.3 * (0.4 + ready), Color(col, 0.7))
				c.draw_circle(orb, r * 0.16 * (0.4 + ready), WHITE_HOT)
				_gather(c, orb, r, col, time, ready, 8)
				glows.append([orb, r * (0.8 + ready), Color(col, 0.6)])
		11: # shapes of light forming round the body, turning
			for k in 3:
				var a := float(k) * TAU / 3.0 + time * 1.2
				var centre := at + Vector2.from_angle(a) * r * 2.2
				var size := r * 0.6 * (0.4 + 0.6 * ready)
				var shape := PackedVector2Array()
				var corners := 4 if k == 0 else (5 if k == 1 else 4)
				for j in corners * (2 if k == 1 else 1) + 1:
					var reach := size * (1.0 if k != 1 or j % 2 == 0 else 0.45)
					var turn := float(j) * TAU / float(corners * (2 if k == 1 else 1)) + time * 2.0 + (PI * 0.25 if k == 2 else 0.0)
					shape.append(centre + Vector2.from_angle(turn) * reach)
				c.draw_polyline(shape, Color(col, 0.35), 7.0, false)
				c.draw_polyline(shape, Color(col.lerp(WHITE_HOT, 0.4), 0.95), 2.0, false)
				for point: Vector2 in shape: c.draw_circle(point, 3.0, Color(col, 0.9))
		14: # grid: emitters wake along the bottom and left edges, faint lines across the field
			var lines := BossMoves.Patterns.count(14, n)
			for k in lines:
				var x := 1280.0 * (float(k) + 0.5) / float(lines)
				_glow_line(c, Vector2(x, 712), Vector2(x, 712 - 640.0 * ready), col, 1.0, 0.3)
				c.draw_circle(Vector2(x, 712), 7.0 + 5.0 * pulse * ready, Color(col, 0.9))
				c.draw_circle(Vector2(x, 712), 3.0, WHITE_HOT)
			for k in maxi(2, lines - 2):
				var y := 78.0 + 642.0 * (float(k) + 0.5) / float(maxi(2, lines - 2))
				_glow_line(c, Vector2(8, y), Vector2(8 + 1270.0 * ready, y), col, 1.0, 0.25)
				c.draw_circle(Vector2(8, y), 7.0 + 5.0 * pulse * ready, Color(col, 0.9))
		15: # pool: a drop of light falls from the eye onto the player and ripples there
			var drop := at.lerp(s.player, ready * ready)
			_glow_line(c, at, drop, col, 2.0, 0.5)
			c.draw_circle(drop, 8.0, Color(col, 0.8))
			c.draw_circle(drop, 4.0, WHITE_HOT)
			for k in 3:
				var ripple := fposmod(time * 1.5 + float(k) / 3.0, 1.0)
				c.draw_arc(s.player, 20.0 + 60.0 * ripple * ready, 0.0, TAU, 32, Color(col, 0.7 * (1.0 - ripple) * ready), 2.0, false)
		19: # shield plates: the plate ring burns brighter, short rays show where each will fire
			_glow_ring(c, at, r * 1.6, col, 3.0, 0.4 + 0.5 * pulse)
			var plates: Array = e.get("plates", [])
			for i in 8:
				if i < plates.size() and float(plates[i]) <= 0.0: continue
				var arc: Array = s.SpecialEnemies.eye_plate_arc(float(e.age), i)
				var d := Vector2.from_angle(float(arc[0]))
				_glow_line(c, at + d * r * 1.6, at + d * r * (1.6 + 2.5 * ready), col, 2.0, 0.6 * ready)
		22: # curtain: the edges glow where the walls will come from, rows of muzzles lighting up
			for side in 3:
				for k in 16:
					var along := (float(k) + 0.5) / 16.0
					var p := Vector2(1280.0 * along, 82.0) if side == 0 else (Vector2(6.0, 78.0 + 642.0 * along) if side == 1 else Vector2(1274.0, 78.0 + 642.0 * along))
					c.draw_circle(p, 3.0 + 3.0 * ready * (0.5 + 0.5 * sin(time * 10.0 + float(k))), Color(col, 0.85))
			_glow_line(c, Vector2(0, 82), Vector2(1280, 82), col, 2.0, 0.3 + 0.4 * ready)
			_glow_line(c, Vector2(6, 78), Vector2(6, 720), col, 2.0, 0.3 + 0.4 * ready)
			_glow_line(c, Vector2(1274, 78), Vector2(1274, 720), col, 2.0, 0.3 + 0.4 * ready)
		_: # heavy patterns whose hazards draw themselves: a rune on the ground and shock rings drawn in
			_rune(c, at, r * 2.3, col, time, ready, 0.9)
			for k in 3:
				var cycle: float = fposmod(time * 1.6 + float(k) / 3.0, 1.0)
				_glow_ring(c, at, r * (3.4 - 2.2 * cycle), col, 2.0, 0.7 * cycle)
			if id == 13:
				# The clock: a dial round the boss and a hand of light where the sweep will start.
				for k in 12:
					var a := float(k) * TAU / 12.0
					c.draw_line(at + Vector2.from_angle(a) * r * 2.5, at + Vector2.from_angle(a) * r * 2.9, Color(col.lerp(WHITE_HOT, 0.4), 0.9), 3.0, false)
				var hand := at.angle_to_point(s.player) + PI * 0.5
				_glow_line(c, at, at + Vector2.from_angle(hand) * r * 2.9, col, 3.0, ready)
			if id == 16:
				for k in 12:
					var a: float = float(k) * TAU / 12.0 - time * 3.0
					var cycle: float = fposmod(time * 1.2 + float(k) * 0.083, 1.0)
					var p0 := at + Vector2.from_angle(a) * r * (4.5 - 3.5 * cycle)
					var p1 := at + Vector2.from_angle(a + 0.35) * r * (4.0 - 3.5 * cycle)
					_glow_line(c, p0, p1, col, 2.0, cycle)
			if id == 21:
				# The sky is called down: streaks of starlight gathering above the field.
				for k in 10:
					var x := 120.0 + 104.0 * float(k)
					var fall := fposmod(time * 1.3 + float(k) * 0.37, 1.0) * ready
					_glow_line(c, Vector2(x + 60.0, 80.0), Vector2(x + 60.0 - 50.0 * fall, 80.0 + 120.0 * fall), Color(1.0, 0.8, 0.5), 2.0, fall)

## --- Hazards ---

## The hazards the patterns leave on the field.
static func hazards(c: CanvasItem, s: RefCounted, glows: Array) -> void:
	var boss: Dictionary = s.BossFlow.current(s)
	var col: Color = BossMoves.colour(boss) if not boss.is_empty() else Color(1, 0.5, 0.3)
	var time: float = s.elapsed
	for field: Dictionary in s.boss_fields:
		var life := clampf(float(field.life) / maxf(0.01, float(field.total)), 0.0, 1.0)
		var r := float(field.radius)
		var at: Vector2 = field.pos
		if str(field.kind) == "ember":
			# Burning ground: flickering tongues of flame over a hot glow, embers rising off it.
			var fade := minf(1.0, life * 3.0)
			_danger_disc(c, at, r * 1.2, Color(1.0, 0.35, 0.10), 0.30 * fade)
			for k in 5:
				var flick := 0.6 + 0.4 * sin(time * 11.0 + float(k) * 2.1 + at.x)
				var tongue := at + Vector2.from_angle(float(k) * TAU / 5.0 + at.y) * r * 0.35
				var tip := tongue + Vector2(0, -r * 0.9 * flick)
				var side := Vector2(r * 0.22, 0)
				c.draw_colored_polygon(PackedVector2Array([tongue - side, tip, tongue + side]), Color(1.0, 0.55 + 0.3 * flick, 0.15, 0.7 * fade))
			c.draw_circle(at, r * 0.35, Color(1.0, 0.92, 0.6, 0.5 * fade))
			for k in 3:
				var rise := fposmod(time * 0.9 + float(k) * 0.33 + at.x * 0.01, 1.0)
				c.draw_circle(at + Vector2(sin(rise * 6.0 + float(k)) * r * 0.5, -r * 1.6 * rise), 2.0 * (1.0 - rise) + 0.5, Color(1.0, 0.8, 0.4, fade * (1.0 - rise)))
			glows.append([at, r * 1.8, Color(1.0, 0.5, 0.2, 0.3 * fade)])
		else:
			# The following orb (2026-10-23): it charges up (a ring closing in, the disc brightening) and bursts every 0.5 s.
			var charge: float = clampf(float(field.get("charge", 0.0)) / BossMoves.POOL_CHARGE, 0.0, 1.0)
			_danger_disc(c, at, r, col, 0.18 + 0.30 * charge)
			c.draw_arc(at, r * (1.6 - 0.6 * charge), 0.0, TAU, 40, Color(WHITE_HOT, 0.4 + 0.5 * charge), 2.0 + 3.0 * charge, false)
			_rune(c, at, r, col, time, 0.0, 0.85)
			for k in 4:
				var bubble := fposmod(time * 1.4 + float(k) * 0.25, 1.0)
				c.draw_arc(at + Vector2.from_angle(float(k) * 1.9 + time * 0.3) * r * 0.45, 3.0 + 9.0 * bubble, 0.0, TAU, 16, Color(WHITE_HOT, 0.6 * (1.0 - bubble)), 1.5, false)
			glows.append([at, r * 1.4, Color(col, 0.35)])
	for zone: Dictionary in s.boss_zones:
		if str(zone.shape) == "meteor":
			_meteor(c, s, zone, glows)
			continue
		var ready := clampf(float(zone.age) / maxf(0.01, float(zone.delay)), 0.0, 1.0)
		_zone_shape(c, zone, col, ready, bool(zone.hit), time)
	marks(c, s, glows)
	slashes(c, s, glows)
	cover(c, s, glows)
	for safe: Dictionary in BossMoves.active_safe(s):
		var left := clampf(1.0 - (float(safe.age) - float(safe.start)) / maxf(0.01, float(safe.delay) - float(safe.start)), 0.0, 1.0)
		_glow_ring(c, safe.pos, float(safe.radius), Color(0.85, 0.95, 1.0), 3.0, 0.95)
		_glow_ring(c, safe.pos, float(safe.radius) + 8.0, col.lerp(WHITE_HOT, 0.4), 3.0, 0.95, -PI * 0.5, -PI * 0.5 + TAU * left)
		glows.append([safe.pos, float(safe.radius) * 0.8, Color(1.0, 0.97, 0.9, 0.12)])
	for clone: Dictionary in s.boss_clones: _clone(c, s, clone, boss, col, glows)
	for child: Dictionary in s.enemies:
		if not child.has("burst_timer") or child.hp <= 0: continue
		var left := clampf(float(child.burst_timer) / maxf(0.01, float(child.burst_total)), 0.0, 1.0)
		var danger := 1.0 - left
		var warn := col.lerp(Color(1, 0.2, 0.2), danger)
		_glow_ring(c, child.pos, float(child.radius) + 14.0, warn, 3.0, 0.9, -PI * 0.5, -PI * 0.5 + TAU * left)
		if danger > 0.6:
			var beat: float = 0.5 + 0.5 * sin(time * (10.0 + 20.0 * danger))
			glows.append([child.pos, float(child.radius) * 2.0, Color(1.0, 0.25, 0.2, 0.4 * beat)])
	if not boss.is_empty() and float(boss.get("weak", 0.0)) > 0.0:
		# The open weak point: a white-hot core with target brackets turning round it.
		var r := float(boss.radius) * 1.18
		var beat: float = 0.5 + 0.5 * sin(time * 10.0)
		_glow_ring(c, boss.pos, r * (1.25 + 0.06 * beat), Color(1.0, 0.9, 0.6), 3.0)
		for k in 4:
			var a := float(k) * PI * 0.5 + time * 1.5
			_glow_ring(c, boss.pos, r * 1.45, Color(1.0, 0.85, 0.5), 3.0, 0.9, a, a + 0.6)
		c.draw_circle(boss.pos, r * 0.35, Color(WHITE_HOT, 0.8))
		glows.append([boss.pos, r * 2.4, Color(1.0, 0.9, 0.6, 0.45 + 0.2 * beat)])

## The marks of #5 (moved here from world.gd for the quality pass): a danger disc filling toward its
## edge, a closing crosshair, and a pillar of light where it lands.
static func marks(c: CanvasItem, s: RefCounted, glows: Array) -> void:
	for mark: Dictionary in s.boss_marks:
		if float(mark.age) < float(mark.get("appear", 0.0)): continue # not placed yet
		var col: Color = mark.get("colour", Color("ff8f5f"))
		var r := float(mark.radius)
		var ready := clampf(float(mark.age) / maxf(0.01, float(mark.delay)), 0.0, 1.0)
		if mark.hit:
			var after := clampf((float(mark.age) - float(mark.delay)) / 0.45, 0.0, 1.0)
			c.draw_circle(mark.pos, r * (1.0 + 0.3 * after), Color(WHITE_HOT, 0.6 * (1.0 - after)))
			_glow_ring(c, mark.pos, r * (1.0 + 0.8 * after), col, 4.0, 1.0 - after)
			continue
		_danger_disc(c, mark.pos, r, col, 0.12 + 0.25 * ready)
		_glow_ring(c, mark.pos, r, col, 2.0, 0.8)
		_glow_ring(c, mark.pos, r * ready, col.lerp(WHITE_HOT, 0.3), 2.0, 0.9)
		_crosshair(c, mark.pos, r * 0.45, col.lerp(WHITE_HOT, 0.3), ready)
		if mark.get("pillar", false):
			var since := float(mark.age) - float(mark.get("appear", 0.0))
			if since < 0.35:
				var fade := 1.0 - since / 0.35
				c.draw_rect(Rect2(Vector2(mark.pos.x - 12.0 * fade, 0.0), Vector2(24.0 * fade, mark.pos.y)), Color(col.lerp(WHITE_HOT, 0.6), 0.7 * fade))
		glows.append([mark.pos, r * 1.2, Color(col, 0.25 * ready)])

## #21: a falling star. Its landing circle shows 1.1 s before it lands, with a crosshair closing in
## and the star itself streaking down from the upper left; on landing a white flash and a ring.
static func _meteor(c: CanvasItem, s: RefCounted, zone: Dictionary, glows: Array) -> void:
	var age := float(zone.age)
	if age < float(zone.get("shown", 0.0)): return
	var at: Vector2 = zone.pos
	var r := float(zone.radius)
	var col := Color(1.0, 0.62, 0.30)
	var land := float(zone.delay)
	if zone.hit:
		var after := clampf((age - land) / BossMoves.ZONE_FLASH, 0.0, 1.0)
		c.draw_circle(at, r * (1.0 + 0.4 * after), Color(WHITE_HOT, 0.8 * (1.0 - after)))
		_glow_ring(c, at, r * (1.0 + 1.2 * after), col, 5.0, 1.0 - after)
		_sparks(c, at, r * 1.6, col, after, 12, int(at.x))
		glows.append([at, r * 2.5, Color(col, 0.7 * (1.0 - after))])
		return
	var ready := clampf((age - float(zone.get("shown", 0.0))) / maxf(0.01, land - float(zone.get("shown", 0.0))), 0.0, 1.0)
	_danger_disc(c, at, r, Color(1.0, 0.35, 0.15), 0.15 + 0.3 * ready)
	_glow_ring(c, at, r, col, 2.0, 0.7 + 0.3 * ready)
	_crosshair(c, at, r * 0.5, col.lerp(WHITE_HOT, 0.4), ready)
	# The star: a bright head with a long tail, coming down along a slanted path.
	var slant := Vector2(-0.55 + float(zone.get("tilt", 0.0)), -1.0).normalized()
	var head := at + slant * 700.0 * pow(1.0 - ready, 1.6)
	var tail := head + slant * (120.0 + 120.0 * ready)
	c.draw_line(tail, head, Color(col, 0.25), r * 0.7, false)
	c.draw_line(tail, head, Color(col, 0.8), r * 0.3, false)
	c.draw_line(tail.lerp(head, 0.5), head, Color(WHITE_HOT, 0.95), r * 0.12, false)
	c.draw_circle(head, r * 0.22, WHITE_HOT)
	glows.append([head, r * 1.2, Color(col, 0.7)])

## A shaped zone (#6 ring / cross / fan, #17 sector): a gradient fill with hazard stripes running
## across it while it charges, edges of light; a white-hot flash when it goes off.
static func _zone_shape(c: CanvasItem, zone: Dictionary, col: Color, ready: float, gone: bool, time: float) -> void:
	var at: Vector2 = zone.pos
	var fill_alpha := 0.55 if gone else 0.08 + 0.22 * ready
	var tone := col.lerp(WHITE_HOT, 0.6) if gone else col
	var strength := 1.0 if gone else 0.5 + 0.5 * ready
	match str(zone.shape):
		"ring":
			var inner := float(zone.inner)
			var outer := float(zone.outer)
			_danger_band(c, at, inner, outer, tone, fill_alpha)
			_glow_ring(c, at, inner, tone, 2.0, strength)
			_glow_ring(c, at, outer, tone, 3.0, strength)
			if not gone:
				# A charge line sweeping outward from the safe middle.
				_glow_ring(c, at, lerpf(inner, outer, ready), tone.lerp(WHITE_HOT, 0.4), 2.0, 0.8)
		"cross":
			var a := Vector2.from_angle(float(zone.angle))
			var w := float(zone.width) * 0.5
			for axis: Vector2 in [a, a.orthogonal()]:
				var side := axis.orthogonal() * w
				var quad := PackedVector2Array([at - axis * 1600.0 + side, at + axis * 1600.0 + side, at + axis * 1600.0 - side, at - axis * 1600.0 - side])
				c.draw_polygon(quad, PackedColorArray([Color(tone, fill_alpha * 0.6), Color(tone, fill_alpha * 0.6), Color(tone, fill_alpha * 0.6), Color(tone, fill_alpha * 0.6)]))
				c.draw_line(at - axis * 1600.0, at + axis * 1600.0, Color(tone, fill_alpha), w * 0.9, false)
				_glow_line(c, quad[0], quad[1], tone, 2.0, strength)
				_glow_line(c, quad[3], quad[2], tone, 2.0, strength)
				if not gone:
					for k in 10:
						var along := fposmod(float(k) * 160.0 + time * (150.0 + 300.0 * ready), 1600.0) - 800.0
						var p := at + axis * along
						c.draw_line(p + side, p - side, Color(tone, 0.25 + 0.3 * ready), 3.0, false)
		"collapse":
			# The whole field cracking red while the boss charges; the shelters' shadows stay clear (cover() draws them).
			var field: Rect2 = zone.get("field", Rect2(0, 0, 1280, 720))
			c.draw_rect(field, Color(tone, fill_alpha * 0.55))
			if not gone:
				# 2026-10-24 (the cracks read as "worms"): rings of force roll out from the boss, faster as the strike nears, and
				# the light gathers on the boss -- the danger plainly comes from it; the shelters' shadows are the way out.
				for k in 4:
					var wave := fposmod(time * (0.6 + 1.4 * ready) + float(k) * 0.25, 1.0)
					_glow_ring(c, at, 40.0 + 900.0 * wave, tone, 3.0 + 3.0 * ready, (1.0 - wave) * (0.35 + 0.5 * ready))
				_glow_ring(c, at, 70.0 * (1.0 - 0.6 * ready), tone.lerp(WHITE_HOT, 0.5), 5.0, 0.6 + 0.4 * ready)
		"fan", "sector":
			var reach := float(zone.get("reach", 1500.0))
			var spread := float(zone.spread)
			var points := PackedVector2Array([at])
			var colours := PackedColorArray([Color(tone, fill_alpha * 1.4)])
			for k in 17:
				points.append(at + Vector2.from_angle(float(zone.angle) - spread * 0.5 + spread * float(k) / 16.0) * reach)
				colours.append(Color(tone, fill_alpha * 0.5))
			c.draw_polygon(points, colours)
			_glow_line(c, at, points[1], tone, 2.5, strength)
			_glow_line(c, at, points[points.size() - 1], tone, 2.5, strength)
			if not gone:
				for k in 4:
					var arc_r := fposmod(time * (200.0 + 350.0 * ready) + float(k) * 180.0, minf(reach, 900.0))
					c.draw_arc(at, arc_r, float(zone.angle) - spread * 0.5, float(zone.angle) + spread * 0.5, 24, Color(tone.lerp(WHITE_HOT, 0.3), 0.5 * ready), 2.5, false)

## A clone of #20: a flickering ghost of the boss — dark body, ring of plates, a glowing eye — with
## glitch slices sliding sideways, so it reads as the boss but not quite.
static func _clone(c: CanvasItem, s: RefCounted, clone: Dictionary, boss: Dictionary, col: Color, glows: Array) -> void:
	var time: float = s.elapsed
	var r := float(boss.radius) if not boss.is_empty() else 50.0
	var at: Vector2 = clone.pos
	var flicker: float = 0.55 + 0.25 * sin(time * 9.0 + at.x) + 0.2 * sin(time * 23.0 + at.y)
	c.draw_circle(at, r * 0.75, Color(0.05, 0.0, 0.10, 0.75 * flicker))
	for i in 8:
		var a0 := float(i) * TAU / 8.0 - time * 0.18
		_glow_ring(c, at, r * 1.15, col, 3.0, 0.55 * flicker, a0, a0 + TAU / 8.0 - 0.15)
	_glow_ring(c, at, r * 0.55, col, 2.0, 0.8 * flicker)
	var eye := PackedVector2Array()
	for k in 20: eye.append(at + Vector2(cos(float(k) * TAU / 20.0) * r * 0.36, sin(float(k) * TAU / 20.0) * r * 0.22))
	c.draw_colored_polygon(eye, Color(1.0, 0.3, 0.7, 0.8 * flicker))
	c.draw_rect(Rect2(at - Vector2(r * 0.03, r * 0.18), Vector2(r * 0.06, r * 0.36)), Color(0.05, 0.0, 0.08, 0.9))
	var glitch := int(time * 12.0 + at.x)
	for k in 3:
		var y := at.y - r + float((glitch * 37 + k * 53) % int(maxf(1.0, r * 2.0)))
		var shift := float(((glitch + k) % 5) - 2) * 6.0
		c.draw_rect(Rect2(Vector2(at.x - r + shift, y), Vector2(r * 2.0, 3.0)), Color(col.lerp(WHITE_HOT, 0.4), 0.35 * flicker))
	glows.append([at, r * 1.8, Color(col, 0.25 * flicker)])

## The final boss's closing arena (user request 2026-10-20): beyond the wall the field sinks into a
## dark void; the wall is a band of light with teeth pointing inward that turn slowly, and sparks
## run along it. Drawn only while the arena is smaller than the screen.
static func arena_wall(c: CanvasItem, s: RefCounted, glows: Array) -> void:
	var radius := float(s.boss_arena_radius)
	if radius >= 700.0: return
	radius *= s.field_k()
	var at: Vector2 = s.BossSpecial.CENTER
	var time: float = s.elapsed
	var col := Color(0.86, 0.36, 1.0)
	var red := Color(1.0, 0.25, 0.45)
	var breathe: float = 0.5 + 0.5 * sin(time * 3.0)
	_glow_ring(c, at, radius, col.lerp(red, breathe * 0.5), 4.0, 1.0)
	_glow_ring(c, at, radius + 10.0, col, 1.5, 0.5)
	for k in 48:
		var a := float(k) * TAU / 48.0 + time * 0.12
		var d := Vector2.from_angle(a)
		var long_tooth := k % 3 == 0
		var depth := (22.0 if long_tooth else 12.0) * (0.8 + 0.2 * breathe)
		var base_half := d.orthogonal() * (7.0 if long_tooth else 4.0)
		c.draw_colored_polygon(PackedVector2Array([at + d * radius + base_half, at + d * (radius - depth), at + d * radius - base_half]), Color(col.lerp(red, 0.4), 0.85))
	for k in 10:
		var a := time * (0.5 + 0.05 * float(k)) + float(k) * TAU / 10.0
		var p := at + Vector2.from_angle(a) * radius
		c.draw_circle(p, 3.0, WHITE_HOT)
		glows.append([p, 18.0, Color(col, 0.6)])

## Beyond the closing arena's wall the field sinks into a dark void. Drawn over the world with the
## other presentation layers, so the boss's screen tint does not wash it out.
static func arena_void(c: CanvasItem, s: RefCounted) -> void:
	var radius := float(s.boss_arena_radius)
	if radius >= 700.0: return
	radius *= s.field_k()
	var at: Vector2 = s.BossSpecial.CENTER
	var steps := 96
	for k in steps:
		var d0 := Vector2.from_angle(float(k) * TAU / float(steps))
		var d1 := Vector2.from_angle(float(k + 1) * TAU / float(steps))
		c.draw_polygon(PackedVector2Array([at + d0 * (radius + 6.0), at + d0 * (radius + 70.0), at + d1 * (radius + 70.0), at + d1 * (radius + 6.0)]), PackedColorArray([Color(0.06, 0.0, 0.10, 0.25), Color(0.01, 0.0, 0.03, 0.80), Color(0.01, 0.0, 0.03, 0.80), Color(0.06, 0.0, 0.10, 0.25)]))
		c.draw_colored_polygon(PackedVector2Array([at + d0 * (radius + 70.0), at + d0 * 2600.0, at + d1 * 2600.0, at + d1 * (radius + 70.0)]), Color(0.01, 0.0, 0.03, 0.80))

## The darkness of a safe-circle countdown: everything outside the safe circles dims. One circle:
## a soft dark ring from its edge outward with a faint light inside; two: fine cells whose shade
## follows the distance to the nearest circle.
static func safe_overlay(c: CanvasItem, s: RefCounted) -> void:
	var safes := BossMoves.active_safe(s)
	if safes.is_empty(): return
	var dark := Color(0.02, 0.0, 0.05, 0.66)
	if safes.size() == 1:
		var at: Vector2 = safes[0].pos
		var r := float(safes[0].radius)
		var steps := 64
		for k in steps:
			var a0 := float(k) * TAU / float(steps)
			var a1 := float(k + 1) * TAU / float(steps)
			var d0 := Vector2.from_angle(a0)
			var d1 := Vector2.from_angle(a1)
			# The soft edge (r .. r + 36), then solid darkness far past the screen.
			c.draw_polygon(PackedVector2Array([at + d0 * r, at + d0 * (r + 36.0), at + d1 * (r + 36.0), at + d1 * r]), PackedColorArray([Color(dark, 0.0), dark, dark, Color(dark, 0.0)]))
			c.draw_colored_polygon(PackedVector2Array([at + d0 * (r + 36.0), at + d0 * 2000.0, at + d1 * 2000.0, at + d1 * (r + 36.0)]), dark)
		c.draw_circle(at, r, Color(1.0, 0.97, 0.9, 0.06))
		_safe_marker(c, s, safes[0])
		return
	var cell := 16.0
	for y in range(78, 720, int(cell)):
		for x in range(0, 1280, int(cell)):
			var middle := Vector2(float(x) + cell * 0.5, float(y) + cell * 0.5)
			var nearest := INF
			for safe: Dictionary in safes: nearest = minf(nearest, middle.distance_to(safe.pos) - float(safe.radius))
			var shade := clampf(nearest / 36.0, 0.0, 1.0)
			if shade > 0.0: c.draw_rect(Rect2(Vector2(x, y), Vector2(cell, cell)), Color(dark, dark.a * shade))
	for safe: Dictionary in safes: _safe_marker(c, s, safe)

## What makes the safe circle explain itself to a first-time player (user request 2026-10-22): a bright green rim with "안전 지대" over it,
## chevrons pulsing inward, the seconds left in big digits and as a ring that drains, red warning stripes sweeping over the dark
## outside, and, while the ship is outside, a green arrow from the ship to the circle.
static func _safe_marker(c: CanvasItem, s: RefCounted, safe: Dictionary) -> void:
	var at: Vector2 = safe.pos
	var r := float(safe.radius)
	var left := maxf(0.0, float(safe.delay) - float(safe.age))
	var total := maxf(0.1, float(safe.delay) - float(safe.start))
	var part := clampf(left / total, 0.0, 1.0)
	var t := float(s.elapsed)
	var urgent := 1.0 - part
	# The rim and the draining countdown ring.
	_glow_ring(c, at, r, SAFE_GREEN, 3.0, 0.9 + 0.1 * sin(t * 8.0))
	_glow_ring(c, at, r + 10.0, SAFE_GREEN.lerp(Color(1.0, 0.45, 0.35), urgent), 4.0, 1.0, -PI * 0.5, -PI * 0.5 + TAU * part)
	c.draw_circle(at, r, Color(SAFE_GREEN, 0.06 + 0.04 * sin(t * 4.0)))
	# Chevrons pointing in, pulsing toward the middle.
	for k in 8:
		var d := Vector2.from_angle(float(k) * TAU / 8.0 + 0.2)
		var pull := fposmod(t * 1.4 + float(k) * 0.125, 1.0)
		var tip := at + d * (r + 46.0 - 26.0 * pull)
		var side := d.orthogonal() * 9.0
		c.draw_polyline(PackedVector2Array([tip + d * 9.0 + side, tip, tip + d * 9.0 - side]), Color(SAFE_GREEN, 0.9 * (1.0 - pull)), 3.0, false)
	# The words over it and the seconds in the middle.
	var font := Fonts.button()
	var label := "안전 지대"
	var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var label_at := at + Vector2(-lw * 0.5, -r - 22.0)
	c.draw_string_outline(font, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0.0, 0.1, 0.04, 0.9))
	c.draw_string(font, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, SAFE_GREEN.lightened(0.3))
	var digits := "%.1f" % left
	var number_font: Font = load("res://assets/fonts/Orbitron-Bold.ttf")
	var size_px := 34 + int(10.0 * urgent)
	var dw := number_font.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var digit_at := at + Vector2(-dw * 0.5, size_px * 0.36)
	var digit_colour := Color(1.0, 1.0, 1.0, 0.85).lerp(Color(1.0, 0.5, 0.4, 0.95), urgent)
	c.draw_string_outline(number_font, digit_at, digits, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 6, Color(0, 0, 0, 0.7))
	c.draw_string(number_font, digit_at, digits, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, digit_colour)
	# Warning stripes sweeping over the dark outside, faster as time runs out.
	var sweep := fposmod(t * (0.5 + 1.5 * urgent), 1.0)
	for k in 3:
		var radius := r + 60.0 + (float(k) + sweep) * 120.0
		c.draw_arc(at, radius, 0.0, TAU, 96, Color(1.0, 0.3, 0.25, (0.10 + 0.25 * urgent) * (1.0 - float(k) / 3.0)), 6.0, false)
	# The way in while the ship is outside.
	var player: Vector2 = s.player
	var off := player.distance_to(at) - r
	if off > 0.0:
		var dir := player.direction_to(at)
		var from := player + dir * 34.0
		var to := at - dir * (r - 6.0)
		if from.distance_to(to) > 24.0:
			var dash := 14.0
			var length := from.distance_to(to)
			var k := 0.0
			while k < length - 18.0:
				c.draw_line(from + dir * k, from + dir * minf(k + dash * 0.6, length - 18.0), Color(SAFE_GREEN, 0.85), 3.0, false)
				k += dash
			var side := dir.orthogonal() * 11.0
			c.draw_colored_polygon(PackedVector2Array([to, to - dir * 20.0 + side, to - dir * 20.0 - side]), Color(SAFE_GREEN, 0.95))

## A healing crystal of the final boss's last stand: a green cut gem that beats with each heal,
## tied to the boss by a stream of light flowing toward it, its time left as a ring and its
## health as a thin bar.
## #24 and #25, the dash gimmicks (2026-10-22): the wave as a wide wall of crackling light with arrows on it, faint while it arms at
## the edge; the ring as a bright closing band with the danger inside; both carry "대쉬로 돌파" so the way through is plain.
static func dash_gimmicks(c: CanvasItem, s: RefCounted, glows: Array) -> void:
	var t := float(s.elapsed)
	var hot := Color(1.0, 0.45, 0.25)
	var font := Fonts.button()
	for wave: Dictionary in s.boss_waves:
		if wave.get("curtain", false):
			_curtain(c, s, wave, glows)
			continue
		var line: Array = BossMoves.wave_line(wave)
		var a: Vector2 = line[0]
		var b: Vector2 = line[1]
		var dir: Vector2 = wave.dir
		var half: float = float(wave.width) * 0.5
		var arming: bool = float(wave.arm) > 0.0
		var strength := 0.35 + 0.25 * sin(t * 12.0) if arming else 1.0
		var quad := PackedVector2Array([a - dir * half, b - dir * half, b + dir * half, a + dir * half])
		c.draw_colored_polygon(quad, Color(hot, 0.22 * strength))
		_glow_line(c, a + dir * half, b + dir * half, Color(1.0, 0.8, 0.5), 3.0, strength)
		_glow_line(c, a - dir * half, b - dir * half, hot, 2.0, strength * 0.7)
		var length := a.distance_to(b)
		var across := a.direction_to(b)
		for k in int(length / 90.0):
			var p := a + across * (45.0 + 90.0 * float(k))
			var side := across * 14.0
			c.draw_polyline(PackedVector2Array([p - dir * 6.0 + side, p + dir * 12.0, p - dir * 6.0 - side]), Color(1, 0.95, 0.8, 0.9 * strength), 3.0, false)
		var label := "대쉬로 돌파!"
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var mid := a.lerp(b, 0.5) - dir * (half + 26.0)
		c.draw_string_outline(font, mid - Vector2(w * 0.5, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0.15, 0.02, 0.0, 0.9 * strength))
		c.draw_string(font, mid - Vector2(w * 0.5, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.85, 0.6, strength))
		glows.append([a.lerp(b, 0.5), length * 0.5, Color(hot, 0.18 * strength)])
	for ring: Dictionary in s.boss_rings:
		var at: Vector2 = ring.pos
		var r: float = maxf(2.0, float(ring.radius))
		c.draw_circle(at, r, Color(hot, 0.10))
		_glow_ring(c, at, r, Color(1.0, 0.75, 0.45), BossMoves.RING_WIDTH * 0.45, 1.0)
		c.draw_arc(at, r, 0.0, TAU, 64, Color(1, 1, 1, 0.9), 2.0, false)
		for k in 8:
			var d := Vector2.from_angle(float(k) * TAU / 8.0 + t)
			c.draw_line(at + d * (r + 10.0), at + d * (r + 24.0), Color(1.0, 0.9, 0.7, 0.8), 2.0, false)
		var label := "대쉬로 탈출!"
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var spot := at + Vector2(-w * 0.5, -r - 30.0)
		c.draw_string_outline(font, spot, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0.15, 0.02, 0.0, 0.9))
		c.draw_string(font, spot, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.85, 0.6))
		glows.append([at, r * 1.1, Color(hot, 0.25)])

## #22 탄막 커튼 as a laser wall (2026-10-29): two beams in the boss's colour with the gap between them marked by bright end caps;
## faint while it glows at the edge before moving. Two lines and a few glows instead of ~50 shots.
static func _curtain(c: CanvasItem, s: RefCounted, wave: Dictionary, glows: Array) -> void:
	var line: Array = BossMoves.wave_line(wave)
	var a: Vector2 = line[0]
	var b: Vector2 = line[1]
	var across := a.direction_to(b)
	var tint: Color = wave.get("colour", Color(1.0, 0.4, 0.5))
	var arming: bool = float(wave.arm) > 0.0
	var strength := 0.3 + 0.2 * sin(float(s.elapsed) * 18.0) if arming else 1.0
	var gap_a := a + across * float(wave.gap_from)
	var gap_b := a + across * float(wave.gap_to)
	var width := float(wave.width)
	for piece: Array in [[a, gap_a], [gap_b, b]]:
		var p0: Vector2 = piece[0]
		var p1: Vector2 = piece[1]
		if p0.distance_squared_to(p1) < 4.0: continue
		c.draw_line(p0, p1, Color(tint, 0.35 * strength), width * 1.6, false)
		_glow_line(c, p0, p1, tint, width * 0.45, strength)
		c.draw_line(p0, p1, Color(1, 1, 1, 0.85 * strength), 2.0, false)
		glows.append([p0.lerp(p1, 0.5), p0.distance_to(p1) * 0.5, Color(tint, 0.12 * strength)])
	for cap: Vector2 in [gap_a, gap_b]:
		c.draw_circle(cap, width * 0.6, Color(1, 1, 1, 0.9 * strength))

static func crystal(c: CanvasItem, s: RefCounted, crystal: Dictionary, glows: Array, hit: float) -> void:
	var at: Vector2 = crystal.pos
	var r := float(crystal.radius)
	var boss: Dictionary = s.BossSpecial.owner(s, int(crystal.crystal_owner))
	var beat := clampf(float(crystal.heal_t) / 2.0, 0.0, 1.0)
	if not boss.is_empty():
		_glow_line(c, at, boss.pos, CRYSTAL_COLOUR, 3.0, 0.4 + 0.4 * beat)
		for k in 4:
			var along := fposmod(s.elapsed * 0.8 + float(k) * 0.25, 1.0)
			glows.append([at.lerp(boss.pos, along), 14.0, Color(CRYSTAL_COLOUR, 0.55)])
	var glow_dict := {"loops": [], "tris": PackedVector2Array(), "tri_colors": PackedColorArray(), "spots": []}
	NeonCut.gem(c, glow_dict, at, r * (1.0 + 0.1 * beat), NeonCut.polygon(6, 1.0, Vector2(0.8, 1.2)), s.elapsed * 0.4, CRYSTAL_COLOUR, {"table": 0.5, "core": 0.25, "pulse": beat, "hit": hit, "part": true})
	glows.append([at, r * (2.2 + beat), Color(CRYSTAL_COLOUR, 0.35 + 0.3 * beat)])
	var life := clampf(float(crystal.life) / 10.0, 0.0, 1.0)
	_glow_ring(c, at, r + 10.0, CRYSTAL_COLOUR, 2.0, 0.9, -PI * 0.5, -PI * 0.5 + TAU * life)
	var health := clampf(float(crystal.hp) / maxf(1.0, float(crystal.max_hp)), 0.0, 1.0)
	c.draw_rect(Rect2(at + Vector2(-r, r + 16.0), Vector2(2.0 * r, 4.0)), Color(0.05, 0.1, 0.08, 0.8))
	c.draw_rect(Rect2(at + Vector2(-r, r + 16.0), Vector2(2.0 * r * health, 4.0)), CRYSTAL_COLOUR)

## #23: each lane first as a warning band across the field (filling, chevrons running along it), then
## the cut -- a hot magenta scar drawn behind the cutter's head (the world draws the cutter itself) --
## fading after it has passed.
static func slashes(c: CanvasItem, s: RefCounted, glows: Array) -> void:
	var time: float = s.elapsed
	var col := Color(1.0, 0.25, 0.70)
	for slash: Dictionary in s.boss_slashes:
		var a: Vector2 = slash.from
		var b: Vector2 = slash.to
		var along := a.direction_to(b)
		var side := along.orthogonal() * float(slash.width) * 0.5
		var p := BossMoves.slash_progress(slash)
		if p < 0.0:
			if float(slash.age) < float(slash.start): continue
			var ready := clampf((float(slash.age) - float(slash.start)) / maxf(0.01, float(slash.at) - float(slash.start)), 0.0, 1.0)
			c.draw_colored_polygon(PackedVector2Array([a + side, b + side, b - side, a - side]), Color(col, 0.06 + 0.16 * ready))
			_glow_line(c, a + side, b + side, col, 1.5, 0.4 + 0.5 * ready)
			_glow_line(c, a - side, b - side, col, 1.5, 0.4 + 0.5 * ready)
			var length := a.distance_to(b)
			for k in 12:
				var d := fposmod(float(k) * length / 12.0 + time * (300.0 + 700.0 * ready), length)
				var tip := a + along * d
				c.draw_polyline(PackedVector2Array([tip - along * 14.0 + side * 0.4, tip, tip - along * 14.0 - side * 0.4]), Color(col.lerp(WHITE_HOT, 0.4), 0.5 + 0.4 * ready), 3.0, false)
			continue
		var head := a.lerp(b, p)
		var after := clampf((float(slash.age) - float(slash.at) - BossMoves.SLASH_TIME) / BossMoves.SLASH_LINGER, 0.0, 1.0)
		var fade := 1.0 - after
		c.draw_line(a, head, Color(col, 0.35 * fade), float(slash.width) * (0.9 - 0.5 * after), false)
		c.draw_line(a, head, Color(col.lerp(WHITE_HOT, 0.3), 0.8 * fade), float(slash.width) * 0.25, false)
		c.draw_line(a, head, Color(WHITE_HOT, fade), 3.0, false)
		for k in 6:
			var spark := a.lerp(head, fposmod(float(k) * 0.17 + time * 2.0, 1.0))
			c.draw_line(spark, spark + along.orthogonal().rotated(float(k)) * 18.0 * fade, Color(1.0, 0.8, 0.95, fade), 2.0, false)
		glows.append([head, 70.0, Color(col, 0.5 * fade)])

## The cover #13 raises: a standing crystal shield between the ship and the boss, its life as a ring,
## and the shelter behind it faintly lit.
static func cover(c: CanvasItem, s: RefCounted, glows: Array) -> void:
	var boss: Dictionary = s.BossFlow.current(s)
	for item: Dictionary in s.boss_cover:
		var at: Vector2 = item.pos
		var r := float(item.radius)
		var life := clampf(float(item.life) / maxf(0.01, float(item.total)), 0.0, 1.0)
		var appear := clampf((float(item.total) - float(item.life)) / 0.25, 0.0, 1.0)
		var away := at.direction_to(boss.pos).rotated(PI) if not boss.is_empty() else Vector2.DOWN
		var shelter := PackedVector2Array([at + away.orthogonal() * r, at + away.orthogonal() * r * 1.6 + away * 160.0, at - away.orthogonal() * r * 1.6 + away * 160.0, at - away.orthogonal() * r])
		c.draw_polygon(shelter, PackedColorArray([Color(0.4, 0.9, 1.0, 0.30 * appear), Color(0.4, 0.9, 1.0, 0.04), Color(0.4, 0.9, 1.0, 0.04), Color(0.4, 0.9, 1.0, 0.30 * appear)]))
		# The safe shadow's edges and light running down it (2026-10-24: the shelter looked flat).
		var time: float = float(s.elapsed)
		c.draw_line(shelter[0], shelter[1], Color(0.55, 0.95, 1.0, 0.7 * appear), 2.0, true)
		c.draw_line(shelter[3], shelter[2], Color(0.55, 0.95, 1.0, 0.7 * appear), 2.0, true)
		for k in 3:
			var down := fposmod(time * 0.8 + float(k) / 3.0, 1.0)
			c.draw_line(shelter[0].lerp(shelter[1], down), shelter[3].lerp(shelter[2], down), Color(0.6, 0.95, 1.0, 0.35 * (1.0 - down) * appear), 2.0, true)
		# A dome of light over the hexagon, its rim turning.
		c.draw_circle(at, r * 1.6 * appear, Color(0.35, 0.8, 1.0, 0.10))
		for k in 3:
			var turn := time * 1.5 + float(k) * TAU / 3.0
			c.draw_arc(at, r * 1.6 * appear, turn, turn + 1.2, 16, Color(0.6, 0.95, 1.0, 0.8), 2.5, true)
		var hexagon := PackedVector2Array()
		for k in 6: hexagon.append(at + Vector2.from_angle(float(k) * TAU / 6.0 + PI / 6.0) * r * appear)
		c.draw_colored_polygon(hexagon, Color(0.10, 0.22, 0.34, 0.95))
		var inner := PackedVector2Array()
		for k in 6: inner.append(at + Vector2.from_angle(float(k) * TAU / 6.0 + PI / 6.0) * r * 0.6 * appear)
		c.draw_colored_polygon(inner, Color(0.35, 0.75, 0.95, 0.9))
		_glow_ring(c, at, r * 1.05 * appear, Color(0.45, 0.9, 1.0), 2.5, 0.9)
		_glow_ring(c, at, r * 1.3, Color(0.45, 0.9, 1.0), 2.0, 0.8, -PI * 0.5, -PI * 0.5 + TAU * life)
		glows.append([at, r * 2.0, Color(0.45, 0.9, 1.0, 0.3)])

