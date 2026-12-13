extends "res://scripts/ships/ship_module.gd"
## 스위프트's kit and perks (2026-12-11, per-ship perk table in docs/ai/MOBILE_PLAN.md). Tier 2: 빙결 반사탄 (the parry, Parry) or 냉기 궤적;
## tier 3: 얼음 광선 or 순간 동결. Frozen enemies follow Freeze (+100%, three hits break the ice).

const Freeze = preload("res://scripts/combat/freeze.gd")

## The kit (P3-01: moved here from ShipKits / Freeze / Ultimates, unchanged). chill_damage: its hits on a chilled enemy do
## Freeze.CHILL_DAMAGE. kill_stamina: a kill refills that much dash. The cold trail, the ice beam and 순간 동결 below are statics that
## RunState and Synergy call for any ship (each checks its perk); the module itself only casts 절대 영도.
const KIT := {"chill_damage": true, "kill_stamina": 4.0}

func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	s.Freeze.ultimate(s, s.Ultimates.FREEZE_TIME)

## 냉기 궤적: the ship leaves a trail of cold where it flies. Enemies on it are slowed (TRAIL_SLOW, like a cold zone) and chilled
## (스위프트's +30%); one that stays on it TRAIL_FREEZE_AFTER s in a row freezes for TRAIL_FREEZE s, then the trail leaves it alone
## for TRAIL_REFREEZE s.
const TRAIL_LIFE := 1.5
const TRAIL_GAP := 30.0
const TRAIL_RADIUS := 38.0
const TRAIL_CAP := 48
const TRAIL_SLOW := 0.35
const TRAIL_FREEZE_AFTER := 1.0
const TRAIL_FREEZE := 1.0
const TRAIL_REFREEZE := 2.0

## 얼음 광선: shots become an ice beam (Synergy.fire_beam) of ICE_BEAM_DAMAGE that slows what it touches by Freeze.CHILL_SLOW for
## ICE_BEAM_CHILL s. One firing is one hit on frozen ice.
const ICE_BEAM_DAMAGE := 1.1
const ICE_BEAM_CHILL := 1.0

## 순간 동결: a fatal hit is held off once every STASIS_RECHARGE s. The ship comes back at half health inside a block of ice for
## STASIS_TIME s (nothing hurts it, it cannot move or shoot), then the ice bursts: every enemy within NOVA_RADIUS freezes for
## NOVA_FREEZE s (nothing needs pushing away: nothing near can move).
const STASIS_TIME := 2.0
const STASIS_RECHARGE := 120.0
const NOVA_RADIUS := 900.0
const NOVA_FREEZE := 2.0

static func step_ice(s: RefCounted, dt: float) -> void:
	if s.stat("perk_cold_trail") > 0.0: _step_trail(s, dt)
	elif not s.cold_trail.is_empty():
		s.cold_trail.clear()
		for enemy: Dictionary in s.enemies: enemy.on_trail = false
	if float(s.ice_stasis) > 0.0:
		s.ice_stasis = maxf(0.0, float(s.ice_stasis) - dt)
		if float(s.ice_stasis) <= 0.0 and not s.dying and not s.over: _stasis_over(s)

# --- 냉기 궤적 ---------------------------------------------------------------------------------------------
static func _step_trail(s: RefCounted, dt: float) -> void:
	var trail: Array = s.cold_trail
	for k in range(trail.size() - 1, -1, -1):
		trail[k].life = float(trail[k].life) - dt
		if float(trail[k].life) <= 0.0: trail.remove_at(k)
	if not s.dying and (trail.is_empty() or Vector2(s.player).distance_to(trail[trail.size() - 1].pos) >= TRAIL_GAP):
		trail.append({"pos": Vector2(s.player), "life": TRAIL_LIFE})
		if trail.size() > TRAIL_CAP: trail.pop_front()
	# One box round the whole trail lets in_trail skip the far enemies at once. Each enemy is tested once a tick, body and all, and the
	# answer is kept in `on_trail` for the slow (Effects.motion_scale), the chill bonus (Freeze.chill_factor) and the look (world.gd).
	if not trail.is_empty():
		var box := Rect2(trail[0].pos, Vector2.ZERO)
		for point: Dictionary in trail: box = box.expand(point.pos)
		s.cold_trail_box = box.grow(TRAIL_RADIUS)
	for enemy: Dictionary in s.enemies:
		# Hacked meteors fight for the ship: the trail leaves them alone.
		var on: bool = not trail.is_empty() and enemy.hp > 0 and not bool(enemy.get("untargetable", false)) and not s.Hack.is_hacked(enemy) and in_trail(s, enemy.pos, float(enemy.radius))
		enemy.on_trail = on
		if not on or Freeze.frozen(enemy):
			enemy.trail_time = 0.0
			continue
		enemy.trail_time = float(enemy.get("trail_time", 0.0)) + dt
		if float(enemy.trail_time) >= TRAIL_FREEZE_AFTER and float(s.elapsed) >= float(enemy.get("trail_ready_at", 0.0)):
			Freeze.freeze(s, enemy, TRAIL_FREEZE)
			enemy.trail_time = 0.0
			enemy.trail_ready_at = float(s.elapsed) + TRAIL_FREEZE + TRAIL_REFREEZE

## Whether `at` (a body of `radius`) touches the cold trail.
static func in_trail(s: RefCounted, at: Vector2, radius: float = 0.0) -> bool:
	if s.cold_trail.is_empty() or not Rect2(s.cold_trail_box).grow(radius).has_point(at): return false
	var reach := TRAIL_RADIUS + radius
	var reach_sq := reach * reach
	for point: Dictionary in s.cold_trail:
		if at.distance_squared_to(point.pos) < reach_sq: return true
	return false


# --- 얼음 광선 --------------------------------------------------------------------------------------------
static func ice_beam(s: RefCounted) -> bool:
	return s.stat("perk_ice_beam") > 0.0

## Each enemy the ice beam (or its afterglow) touches.
static func beam_touch(s: RefCounted, enemy: Dictionary) -> void:
	if s.Hack.is_hacked(enemy): return # an ally the beam passes through is not slowed
	enemy.chill_until = maxf(float(enemy.get("chill_until", -1.0)), float(s.elapsed) + ICE_BEAM_CHILL)

# --- 순간 동결 --------------------------------------------------------------------------------------------
## RunState.hurt at a fatal hit: true when the ice took it.
static func stasis_save(s: RefCounted) -> bool:
	if s.stat("perk_ice_revive") <= 0.0 or float(s.elapsed) < float(s.ice_revive_ready_at): return false
	s.ice_revive_ready_at = float(s.elapsed) + STASIS_RECHARGE
	s.hp = maxf(1.0, float(s.max_hp) * 0.5)
	s.ice_stasis = STASIS_TIME
	s.invincible = maxf(float(s.invincible), STASIS_TIME + 0.05)
	s.dash_time = 0.0
	s.destination = Vector2.INF
	s.velocity = Vector2.ZERO
	s.player_knock = Vector2.ZERO
	s.effect.emit("ice_stasis", s.player, Vector2.ZERO, 46.0)
	s.event.emit("ice_stasis")
	s.shake.emit(6.0, 0.3)
	return true

static func _stasis_over(s: RefCounted) -> void:
	s._revived() # the push, the second of invulnerability and the burst of light (every revive pushes, MASTER_PLAN_V2 P1-04) ...
	Freeze.freeze_around(s, s.player, NOVA_RADIUS, NOVA_FREEZE) # ... then the nova freezes what is near (they fly on when it thaws)
	s.effect.emit("ice_nova", s.player, Vector2.ZERO, NOVA_RADIUS)
	s.event.emit("ice_shatter")

## Seconds until 순간 동결 is ready again (0 = ready); the HUD reads it.
static func stasis_wait(s: RefCounted) -> float:
	return maxf(0.0, float(s.ice_revive_ready_at) - float(s.elapsed))

## The cast of the ultimate, this ship's own look over world.gd's common flash (P3-01: moved from world._draw_ult_cast unchanged).
func draw_ult_cast(canvas: Node2D, _glows: Array, cast: float, at: Vector2, reach: float, _col: Color, view: Rect2) -> void:
	var fade: float = 1.0 - cast
	var quick: float = clampf(cast * 2.2, 0.0, 1.0)
	canvas.draw_rect(view, Color(0.5, 0.85, 1.0, 0.16 * fade))
	for i in 24:
		var d := Vector2.from_angle(float(i) * TAU / 24.0 + 0.1)
		var tip: Vector2 = at + d * reach * (0.2 + 0.9 * quick) * (1.0 if i % 2 == 0 else 0.7)
		var base: Vector2 = at + d * reach * (0.05 + 0.5 * quick)
		canvas.draw_colored_polygon(PackedVector2Array([base + d.orthogonal() * 7.0 * fade, tip, base - d.orthogonal() * 7.0 * fade]), Color(0.88, 0.98, 1.0, 0.85 * fade))
