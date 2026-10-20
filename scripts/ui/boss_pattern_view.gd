extends RefCounted
## Drawing for the boss pattern library (BossMoves): each pattern's telegraph while the boss winds
## up, and the hazards it leaves (zones, embers and pools, safe circles, clones, the open weak
## point, summoned rocks' burst timers). Colours follow the phase ramp (BossMoves.colour).

const BossMoves = preload("res://scripts/combat/boss_moves.gd")

## The telegraph of boss `e`'s pattern (drawn while `e.warning` counts down).
static func telegraph(c: CanvasItem, s: RefCounted, e: Dictionary, glows: Array) -> void:
	var id := int(e.get("move", 0))
	if id == 0 or float(e.get("warning", 0.0)) <= 0.0: return
	var col: Color = BossMoves.colour(e)
	var ready := 1.0 - float(e.warning) / maxf(0.01, float(e.get("warning_total", 1.0)))
	var pulse: float = 0.5 + 0.5 * sin(s.elapsed * (8.0 + 14.0 * ready))
	var at: Vector2 = e.pos
	var r := float(e.radius)
	var aim: Vector2 = Vector2(e.get("aim", s.player))
	var direction := at.direction_to(aim) if aim.distance_squared_to(at) > 1.0 else Vector2.DOWN
	match id:
		1: # aimed lasers: thin lines gathering toward the aim, one per laser
			var count := BossMoves.Patterns.count(1, int(e.move_n)) + (1 if int(e.move_n) >= 2 and int(e.kind) == 13 else 0)
			for k in count:
				var spread := (float(k) - float(count - 1) * 0.5) * 0.16 * (1.0 - 0.5 * ready)
				c.draw_line(at, at + direction.rotated(spread) * 1500.0, Color(col, 0.18 + 0.4 * ready), 1.5 + 2.0 * ready, true)
			glows.append([at + direction * r, r * (0.6 + ready), Color(col, 0.5 * ready)])
		2: # dash: the lane it will charge down, filling as it nears
			var side := direction.orthogonal() * r
			var far := at + direction * 900.0
			c.draw_colored_polygon(PackedVector2Array([at + side, far + side, far - side, at - side]), Color(col, 0.08 + 0.12 * ready))
			c.draw_line(at + side, far + side, Color(col, 0.6 + 0.3 * pulse), 2.0, true)
			c.draw_line(at - side, far - side, Color(col, 0.6 + 0.3 * pulse), 2.0, true)
			for k in 8:
				var d: float = fposmod(float(k) * 110.0 + s.elapsed * (200.0 + 500.0 * ready), 880.0)
				var tip := at + direction * d
				c.draw_polyline(PackedVector2Array([tip - direction * 14.0 + side * 0.35, tip, tip - direction * 14.0 - side * 0.35]), Color(col, 0.8), 3.0, true)
		3: # stop-turn ring: the ring it will release, swelling
			c.draw_arc(at, r * (1.2 + 0.6 * ready), 0.0, TAU, 48, Color(col, 0.5 + 0.4 * pulse), 3.0, true)
			for k in 12:
				var dot: Vector2 = at + Vector2.from_angle(float(k) * TAU / 12.0 + s.elapsed) * r * (1.2 + 0.6 * ready)
				c.draw_circle(dot, 3.0, Color(col.lerp(Color.WHITE, 0.5), 0.9))
		4: # spiral: arms of light turning faster
			for arm in 3:
				var points := PackedVector2Array()
				for k in 12: points.append(at + Vector2.from_angle(s.elapsed * 4.0 * ready + float(arm) * TAU / 3.0 + float(k) * 0.18) * r * (0.6 + 0.12 * float(k)))
				c.draw_polyline(points, Color(col, 0.5 * ready + 0.2), 2.5, true)
		6, 7, 13, 16, 17, 18, 20: # heavy patterns: their hazards draw themselves; the boss gathers light
			for k in 3:
				var cycle: float = fposmod(s.elapsed * 1.6 + float(k) / 3.0, 1.0)
				c.draw_arc(at, r * (2.8 - 1.8 * cycle), 0.0, TAU, 40, Color(col.lightened(0.3), 0.7 * cycle), 3.0, true)
			if id == 13:
				# The clock: a ring of ticks round the boss where the hand will sweep.
				for k in 12:
					var a := float(k) * TAU / 12.0
					c.draw_line(at + Vector2.from_angle(a) * r * 2.2, at + Vector2.from_angle(a) * r * 2.6, Color(col, 0.8), 3.0, true)
				c.draw_arc(at, r * 2.4, 0.0, TAU, 64, Color(col, 0.4), 1.5, true)
			if id == 16:
				for k in 10:
					var a: float = float(k) * TAU / 10.0 - s.elapsed * 3.0
					var cycle: float = fposmod(s.elapsed * 1.2 + float(k) * 0.1, 1.0)
					c.draw_line(at + Vector2.from_angle(a) * r * (4.0 - 3.0 * cycle), at + Vector2.from_angle(a + 0.3) * r * (3.6 - 3.0 * cycle), Color(col, 0.7 * cycle), 2.0, true)
		8: # summons: beams of light reaching out
			for k in 4:
				var a: float = float(k) * TAU / 4.0 + s.elapsed
				c.draw_line(at, at + Vector2.from_angle(a) * r * (1.5 + 2.5 * ready), Color(col, 0.6), 3.0, true)
		9: # weak point opening: the shell parts
			c.draw_arc(at, r * 0.6, 0.0, TAU, 32, Color(1.0, 0.95, 0.8, 0.5 + 0.5 * ready), 4.0, true)
		10, 12: # fan / orb: aim wedge toward where the player is heading
			var ahead: Vector2 = s.player + s.velocity * 0.45
			var a0 := at.angle_to_point(ahead)
			var spread := 0.9 * (1.0 + 0.15 * float(int(e.move_n) - 1)) if id == 10 else 0.2
			c.draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(a0 - spread * 0.5) * 520.0, at + Vector2.from_angle(a0 + spread * 0.5) * 520.0]), Color(col, 0.07 + 0.10 * ready))
			if id == 12: c.draw_circle(at + direction * r * 1.2, r * 0.25 * (0.4 + ready), Color(col.lerp(Color.WHITE, 0.4), 0.9))
		11: # shapes forming round the body
			for k in 8:
				var a: float = float(k) * TAU / 8.0 + s.elapsed * 1.5
				c.draw_rect(Rect2(at + Vector2.from_angle(a) * r * 1.8 - Vector2(4, 4), Vector2(8, 8)), Color(col, 0.6 + 0.3 * ready))
		14: # grid: gun ports open at the screen edges
			for k in 6:
				var x := 1280.0 * (float(k) + 0.5) / 6.0
				c.draw_circle(Vector2(x, 712), 6.0 + 4.0 * ready, Color(col, 0.8))
		15: # pool: a spot of light sliding down from the eye to the floor
			c.draw_circle(at.lerp(s.player, ready), 30.0 * ready + 6.0, Color(col, 0.25))
		19: # shield plates glow before they fire
			c.draw_arc(at, r * 1.6, 0.0, TAU, 48, Color(col, 0.4 + 0.4 * pulse), 4.0, true)
		5: # marks: a sphere of light thrown up from the body
			c.draw_circle(at + Vector2(0, -r * (1.0 + 2.0 * ready)), r * 0.25, Color(col.lerp(Color.WHITE, 0.5), 0.9))

## The hazards the patterns leave on the field.
static func hazards(c: CanvasItem, s: RefCounted, glows: Array) -> void:
	var boss: Dictionary = s.BossFlow.current(s)
	var col: Color = BossMoves.colour(boss) if not boss.is_empty() else Color(1, 0.5, 0.3)
	for field: Dictionary in s.boss_fields:
		var life := clampf(float(field.life) / maxf(0.01, float(field.total)), 0.0, 1.0)
		var r := float(field.radius)
		if str(field.kind) == "ember":
			c.draw_circle(field.pos, r, Color(1.0, 0.45, 0.15, 0.22 * life))
			c.draw_circle(field.pos, r * 0.45, Color(1.0, 0.85, 0.5, 0.35 * life))
			glows.append([field.pos, r * 1.6, Color(1.0, 0.5, 0.2, 0.25 * life)])
		else:
			c.draw_circle(field.pos, r, Color(col, 0.16 + 0.06 * sin(s.elapsed * 6.0)))
			c.draw_arc(field.pos, r, 0.0, TAU, 48, Color(col, 0.85), 3.0, true)
			c.draw_arc(field.pos, r * 0.7, -s.elapsed * 2.0, -s.elapsed * 2.0 + 4.0, 32, Color(col.lerp(Color.WHITE, 0.4), 0.6), 2.0, true)
	for zone: Dictionary in s.boss_zones:
		var ready := clampf(float(zone.age) / maxf(0.01, float(zone.delay)), 0.0, 1.0)
		var gone := bool(zone.hit)
		var fill := Color(col.lerp(Color.WHITE, 0.6), 0.55) if gone else Color(col, 0.08 + 0.18 * ready)
		_zone_shape(c, zone, fill, Color(col, 0.6 + 0.4 * ready))
	for mark: Dictionary in s.boss_marks:
		if float(mark.age) < float(mark.get("appear", 0.0)): continue
		if mark.get("pillar", false):
			var since := float(mark.age) - float(mark.get("appear", 0.0))
			if since < 0.35:
				var fade := 1.0 - since / 0.35
				c.draw_rect(Rect2(Vector2(mark.pos.x - 10.0 * fade, 0.0), Vector2(20.0 * fade, mark.pos.y)), Color(col.lerp(Color.WHITE, 0.6), 0.7 * fade))
	for safe: Dictionary in BossMoves.active_safe(s):
		var left := clampf(1.0 - (float(safe.age) - float(safe.start)) / maxf(0.01, float(safe.delay) - float(safe.start)), 0.0, 1.0)
		c.draw_arc(safe.pos, float(safe.radius), 0.0, TAU, 64, Color(1.0, 1.0, 1.0, 0.95), 3.0, true)
		c.draw_arc(safe.pos, float(safe.radius) + 6.0, -PI * 0.5, -PI * 0.5 + TAU * left, 64, Color(col.lerp(Color.WHITE, 0.4), 0.95), 4.0, true)
	for clone: Dictionary in s.boss_clones:
		var r := float(boss.radius) * 1.18 if not boss.is_empty() else 50.0
		var flicker: float = 0.35 + 0.25 * sin(s.elapsed * 9.0 + float(clone.pos.x))
		c.draw_arc(clone.pos, r, 0.0, TAU, 48, Color(col, flicker), 3.0, true)
		c.draw_arc(clone.pos, r * 0.55, 0.0, TAU, 32, Color(col, flicker * 0.7), 2.0, true)
	for child: Dictionary in s.enemies:
		if not child.has("burst_timer") or child.hp <= 0: continue
		var left := clampf(float(child.burst_timer) / maxf(0.01, float(child.burst_total)), 0.0, 1.0)
		var danger := 1.0 - left
		c.draw_arc(child.pos, float(child.radius) + 12.0, -PI * 0.5, -PI * 0.5 + TAU * left, 40, Color(col.lerp(Color(1, 0.2, 0.2), danger), 0.9), 3.0, true)
	if not boss.is_empty() and float(boss.get("weak", 0.0)) > 0.0:
		var r := float(boss.radius) * 1.18
		var beat: float = 0.5 + 0.5 * sin(s.elapsed * 10.0)
		c.draw_arc(boss.pos, r * (1.25 + 0.06 * beat), 0.0, TAU, 56, Color(1.0, 0.95, 0.75, 0.9), 4.0, true)
		c.draw_circle(boss.pos, r * 0.35, Color(1.0, 0.95, 0.85, 0.75))
		glows.append([boss.pos, r * 2.4, Color(1.0, 0.9, 0.6, 0.45 + 0.2 * beat)])

static func _zone_shape(c: CanvasItem, zone: Dictionary, fill: Color, edge: Color) -> void:
	var at: Vector2 = zone.pos
	match str(zone.shape):
		"ring":
			var inner := float(zone.inner)
			var outer := float(zone.outer)
			var steps := 48
			for k in steps:
				var a0 := float(k) * TAU / float(steps)
				var a1 := float(k + 1) * TAU / float(steps)
				c.draw_colored_polygon(PackedVector2Array([at + Vector2.from_angle(a0) * inner, at + Vector2.from_angle(a0) * outer, at + Vector2.from_angle(a1) * outer, at + Vector2.from_angle(a1) * inner]), fill)
			c.draw_arc(at, inner, 0.0, TAU, 48, edge, 2.0, true)
			c.draw_arc(at, outer, 0.0, TAU, 64, edge, 3.0, true)
		"cross":
			var a := Vector2.from_angle(float(zone.angle))
			var w := float(zone.width) * 0.5
			for axis: Vector2 in [a, a.orthogonal()]:
				var side := axis.orthogonal() * w
				var quad := PackedVector2Array([at - axis * 1600.0 + side, at + axis * 1600.0 + side, at + axis * 1600.0 - side, at - axis * 1600.0 - side])
				c.draw_colored_polygon(quad, fill)
				c.draw_line(quad[0], quad[1], edge, 2.0, true)
				c.draw_line(quad[3], quad[2], edge, 2.0, true)
		"fan", "sector":
			var reach := float(zone.get("reach", 1500.0))
			var spread := float(zone.spread)
			var points := PackedVector2Array([at])
			for k in 17: points.append(at + Vector2.from_angle(float(zone.angle) - spread * 0.5 + spread * float(k) / 16.0) * reach)
			c.draw_colored_polygon(points, fill)
			c.draw_line(at, points[1], edge, 3.0, true)
			c.draw_line(at, points[points.size() - 1], edge, 3.0, true)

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
		return
	var cell := 16.0
	for y in range(78, 720, int(cell)):
		for x in range(0, 1280, int(cell)):
			var middle := Vector2(float(x) + cell * 0.5, float(y) + cell * 0.5)
			var nearest := INF
			for safe: Dictionary in safes: nearest = minf(nearest, middle.distance_to(safe.pos) - float(safe.radius))
			var shade := clampf(nearest / 36.0, 0.0, 1.0)
			if shade > 0.0: c.draw_rect(Rect2(Vector2(x, y), Vector2(cell, cell)), Color(dark, dark.a * shade))

const NeonCut = preload("res://scripts/ui/neon_cut.gd")
const CRYSTAL_COLOUR := Color(0.35, 1.0, 0.70)

## A healing crystal of the final boss's last stand: a green cut gem that beats with each heal,
## tied to the boss by a stream of light flowing toward it, its time left as a ring and its
## health as a thin bar.
static func crystal(c: CanvasItem, s: RefCounted, crystal: Dictionary, glows: Array, hit: float) -> void:
	var at: Vector2 = crystal.pos
	var r := float(crystal.radius)
	var boss: Dictionary = s.BossSpecial.owner(s, int(crystal.crystal_owner))
	var beat := clampf(float(crystal.heal_t) / 2.0, 0.0, 1.0)
	if not boss.is_empty():
		c.draw_line(at, boss.pos, Color(CRYSTAL_COLOUR, 0.25 + 0.3 * beat), 6.0, true)
		c.draw_line(at, boss.pos, Color(1, 1, 1, 0.5), 1.5, true)
		for k in 4:
			var along := fposmod(s.elapsed * 0.8 + float(k) * 0.25, 1.0)
			glows.append([at.lerp(boss.pos, along), 14.0, Color(CRYSTAL_COLOUR, 0.55)])
	var glow_dict := {"loops": [], "tris": PackedVector2Array(), "tri_colors": PackedColorArray(), "spots": []}
	NeonCut.gem(c, glow_dict, at, r * (1.0 + 0.1 * beat), NeonCut.polygon(6, 1.0, Vector2(0.8, 1.2)), s.elapsed * 0.4, CRYSTAL_COLOUR, {"table": 0.5, "core": 0.25, "pulse": beat, "hit": hit, "part": true})
	glows.append([at, r * (2.2 + beat), Color(CRYSTAL_COLOUR, 0.35 + 0.3 * beat)])
	var life := clampf(float(crystal.life) / 10.0, 0.0, 1.0)
	c.draw_arc(at, r + 10.0, -PI * 0.5, -PI * 0.5 + TAU * life, 40, Color(CRYSTAL_COLOUR, 0.8), 3.0, true)
	var health := clampf(float(crystal.hp) / maxf(1.0, float(crystal.max_hp)), 0.0, 1.0)
	c.draw_rect(Rect2(at + Vector2(-r, r + 16.0), Vector2(2.0 * r, 4.0)), Color(0.05, 0.1, 0.08, 0.8))
	c.draw_rect(Rect2(at + Vector2(-r, r + 16.0), Vector2(2.0 * r * health, 4.0)), CRYSTAL_COLOUR)
