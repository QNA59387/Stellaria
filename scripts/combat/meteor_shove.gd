extends RefCounted
## Meteors shoving meteors (user request 2026-10-29): a dashing 돌진 / 연속 돌진 ploughs through its own side and a 차원 이동 landing
## among them blasts them aside. A meteor thrown hard into the edge of the field bounces off and takes WALL_SHARE of its own maximum
## health (dark grey numbers), so the player can bait a charge into a crowd. The 반중력 shot's push counts the same way.

const WALL_SHARE := 0.30
const WALL_SPEED := 160.0 # the least speed into the wall that hurts
const SHOVE_TIME := 1.2 # how long after a push a wall still hurts
const DASH_REACH := 70.0 # beyond the dashing meteor's own radius
const DASH_POWER := 950.0
const WARP_REACH := 170.0
const WARP_POWER := 1150.0
const MASSES := {0: 1.0, 1: 0.55, 2: 2.2}

## Pushes every meteor within `reach` of `origin` (but `source`, bosses, 차원 추격자 and 보물) away, harder when closer and lighter.
static func shove(s: RefCounted, origin: Vector2, reach: float, power: float, source: Dictionary, show := true) -> int:
	var pushed := 0
	for other: Dictionary in s.enemies:
		if other == source or other.hp <= 0 or int(other.kind) in [13, 14, 24, 26] or bool(other.get("boss_summoned", false)): continue
		var gap: Vector2 = Vector2(other.pos) - origin
		var d := gap.length()
		if d > reach + float(other.radius): continue
		# One push per meteor per charge or landing (a charge passes it over several frames).
		if not source.is_empty() and int(other.get("shoved_by", -1)) == int(source.id) and float(other.get("shoved_until", -1.0)) > float(s.elapsed): continue
		if not source.is_empty(): other.shoved_by = int(source.id)
		var dir := gap / d if d > 0.5 else Vector2.from_angle(float(int(other.id)) * 1.7)
		var mass: float = float(MASSES.get(int(other.kind), 1.2))
		other.velocity = Vector2(other.get("velocity", Vector2.ZERO)) + dir * power * clampf(1.2 - d / (reach + 1.0), 0.35, 1.0) / mass
		mark(s, other)
		pushed += 1
	if pushed > 0 and show: s.effect.emit("shove", origin, Vector2.ZERO, reach) # only when it threw someone new
	return pushed

## A push that can end against a wall (the 반중력 shot calls this too).
static func mark(s: RefCounted, e: Dictionary) -> void:
	e.shoved_until = float(s.elapsed) + SHOVE_TIME
	e.shove_left = SHOVE_TIME # while it lasts the meteor flies on its throw (SpecialEnemies.drift steers and brakes far less)

## Called when the field's edge turns `e` back: a pushed meteor arriving fast takes its wall damage, once per push.
static func hit_wall(s: RefCounted, e: Dictionary, speed_in: float) -> void:
	if float(e.get("shoved_until", -1.0)) <= float(s.elapsed) or speed_in < WALL_SPEED: return
	e.shoved_until = -1.0
	var amount := float(e.max_hp) * WALL_SHARE
	s.Effects.hit(s, "wall", e, amount, false, false, "wall")
	s.effect.emit("wall_hit", e.pos, Vector2.ZERO, float(e.radius))
