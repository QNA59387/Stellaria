extends RefCounted
## How rifts and zones look (MASTER_PLAN_V2 P6): the zone's background wash, 유성우's warning circles, 차원 붕괴's damage zone,
## elite and bounty marks, and the line at the top with the rift's name and seconds left. Static, drawn by world.gd.

const Rifts = preload("res://scripts/combat/rifts.gd")
const GOLD := Color(1.0, 0.82, 0.30)
const AFFIX_COLOURS := {"shield": Color(0.55, 0.85, 1.0), "haste": Color(1.0, 0.62, 0.25), "leech": Color(1.0, 0.30, 0.42)}

## Under everything the world draws: the zone's wash over the background.
static func tint(canvas: CanvasItem, state: RefCounted, view: Rect2) -> void:
	var wash: Color = Rifts.zone_tint(state)
	if wash.a > 0.003: canvas.draw_rect(view, wash)

## On the ground (under the meteors): 차원 붕괴's zone and 유성우's warnings.
static func ground(canvas: CanvasItem, state: RefCounted, view: Rect2, time: float) -> void:
	var amount: float = Rifts.collapse_amount(state)
	if amount > 0.0:
		var safe: Rect2 = Rifts.collapse_rect(state)
		var outside := Color(0.55, 0.05, 0.22, 0.40 * amount)
		# Four bands round the safe rectangle (the view may be wider than the field on the final boss's evolved field).
		canvas.draw_rect(Rect2(view.position, Vector2(view.size.x, safe.position.y - view.position.y)), outside)
		canvas.draw_rect(Rect2(Vector2(view.position.x, safe.end.y), Vector2(view.size.x, view.end.y - safe.end.y)), outside)
		canvas.draw_rect(Rect2(Vector2(view.position.x, safe.position.y), Vector2(safe.position.x - view.position.x, safe.size.y)), outside)
		canvas.draw_rect(Rect2(Vector2(safe.end.x, safe.position.y), Vector2(view.end.x - safe.end.x, safe.size.y)), outside)
		var pulse := 0.65 + 0.35 * sin(time * 6.0)
		canvas.draw_rect(safe, Color(1.0, 0.35, 0.6, 0.9 * amount * pulse), false, 3.0)
		canvas.draw_rect(safe.grow(-6.0), Color(1.0, 0.75, 0.85, 0.35 * amount), false, 1.5)
	for rock: Dictionary in state.rift_rocks:
		var at: Vector2 = rock.pos
		var reach := float(rock.radius)
		if float(rock.left) > 0.0:
			var fill := 1.0 - float(rock.left) / float(rock.total)
			canvas.draw_circle(at, reach, Color(1.0, 0.55, 0.15, 0.10 + 0.14 * fill))
			canvas.draw_arc(at, reach, 0.0, TAU, 40, Color(1.0, 0.70, 0.30, 0.85), 2.5, true)
			canvas.draw_arc(at, maxf(4.0, reach * fill), 0.0, TAU, 32, Color(1.0, 0.92, 0.6, 0.9), 2.0, true)
			# The rock coming down: a bright point dropping from above onto the centre.
			var drop := at + Vector2(-60.0, -220.0) * (1.0 - fill)
			canvas.draw_line(drop, drop + Vector2(-18.0, -60.0), Color(1.0, 0.8, 0.45, 0.5 * fill), 4.0, true)
			canvas.draw_circle(drop, 7.0, Color(1.0, 0.85, 0.55, 0.4 + 0.6 * fill))
		else:
			var fade := clampf(float(rock.boom) / Rifts.SHOWER_BOOM, 0.0, 1.0)
			canvas.draw_arc(at, reach * (1.25 - 0.25 * fade), 0.0, TAU, 40, Color(1.0, 0.85, 0.5, fade), 5.0 * fade + 1.0, true)

## Over the meteors: elite rings with the affix and the bounty mark.
static func marks(canvas: CanvasItem, state: RefCounted, font: Font, time: float) -> void:
	for enemy: Dictionary in state.enemies:
		if enemy.hp <= 0: continue
		var affix := String(enemy.get("elite", ""))
		var reach := float(enemy.radius) * 1.12 + 6.0
		if affix != "":
			var colour: Color = AFFIX_COLOURS.get(affix, GOLD)
			canvas.draw_arc(enemy.pos, reach, 0.0, TAU, 40, Color(GOLD, 0.95), 3.0, true)
			canvas.draw_arc(enemy.pos, reach + 5.0, time * 2.0, time * 2.0 + 2.2, 20, colour, 2.5, true)
			canvas.draw_arc(enemy.pos, reach + 5.0, time * 2.0 + PI, time * 2.0 + PI + 2.2, 20, colour, 2.5, true)
			var label := "정예 · " + String(Rifts.ELITE_NAMES.get(affix, affix))
			var at := Vector2(enemy.pos) + Vector2(-60.0, -reach - 14.0)
			canvas.draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, 4, Color(0, 0, 0, 0.85))
			canvas.draw_string(font, at, label, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 14, colour.lightened(0.25))
		if bool(enemy.get("bounty", false)):
			var spin := time * 1.6
			var ring := reach + 10.0
			canvas.draw_arc(enemy.pos, ring, 0.0, TAU, 44, Color(Rifts.TABLE.bounty.colour, 0.9), 2.5, true)
			for i in 4:
				var direction := Vector2.from_angle(spin + float(i) * TAU / 4.0)
				canvas.draw_line(Vector2(enemy.pos) + direction * (ring - 6.0), Vector2(enemy.pos) + direction * (ring + 12.0), Color(1.0, 0.92, 0.5), 3.0, true)
			var tag_at := Vector2(enemy.pos) + Vector2(-60.0, -ring - 18.0)
			canvas.draw_string_outline(font, tag_at, "현상금", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 16, 4, Color(0, 0, 0, 0.9))
			canvas.draw_string(font, tag_at, "현상금", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 16, Color(1.0, 0.9, 0.45))

## The line at the top of the view while a rift runs: its name and the whole seconds left.
static func hud(canvas: CanvasItem, state: RefCounted, view: Rect2, font: Font) -> void:
	if state.rift.is_empty(): return
	var id := String(state.rift.id)
	var rift: Dictionary = Rifts.TABLE[id]
	var k: float = view.size.x / 1280.0
	var text := "균열 · %s  %d초" % [String(rift.name), ceili(Rifts.time_left(state))]
	if id == "elite":
		var ids: Array = state.rift.get("elites", [])
		text += "  (%d / %d)" % [int(state.rift.get("killed", 0)), ids.size()]
	var at := Vector2(view.position.x, view.position.y + 112.0 * k)
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, view.size.x, int(18 * k), 5, Color(0, 0, 0, 0.85))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, view.size.x, int(18 * k), Color(rift.colour).lightened(0.25))
