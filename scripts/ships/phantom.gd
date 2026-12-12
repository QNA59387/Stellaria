extends "res://scripts/ships/ship_module.gd"
## 팬텀 (blink, 전기 attribute, a gem ship -- 105-110% of the others; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11; the user's
## favourite: keep its character). RunState's gun fires two short blades (reach 300, each pierces one enemy). The dash is a blink:
## the ship is at once BLINK px further (대시 거리 +40% with the tier 1 perk that replaces 섬광 대쉬), everything on the line takes
## BLINK_DAMAGE, and the ship is untouchable for BLINK_GUARD s. 4 dash cells (special_dash in ships.gd), 5 with 연속 섬광.
##   Trait 잔상: every blink leaves an afterimage where the ship was, for IMAGE_TIME s: it draws enemy fire (shots aimed at the ship
##     turn toward it, shots that touch it are gone) and bursts at the end (IMAGE_BURST in IMAGE_RADIUS).
##   Start upgrades: (1) 연속 섬광: +1 dash cell, a blink that kills gives its cell back (once a blink); (2) 암살: the first attack
##     within ASSASSIN_TIME s after a blink is a sure crit with +100% damage; (3) 번개 잔상: afterimages zap the nearest enemy every
##     ZAP_EVERY s, and moving without blinking leaves one every WALK_IMAGE s.
##   Ultimate 천 개의 섬광 ULT_TIME s: untouchable; ULT_BLINKS blinks on their own, one every ULT_TIME / ULT_BLINKS s, each through
##     an enemy for ULT_DAMAGE (a boss is the target of at most ULT_BOSS of them).
##   Perks: 대시 거리 +40% / 궁극 가속 (tier 1), 그림자 분신 (for SHADOW_TIME s an afterimage fires with the ship), 번개 발자국 (the
##     blink line stays charged TRAIL_TIME s), 영혼 분리 (a blink leaves a soul that draws all fire for SOUL_TIME s while the ship is
##     unseen -- shots pass it; every SOUL_RECHARGE s), 유령화 (a fatal hit: GHOST_TIME s as a ghost, untouchable, then back at
##     half health; every 120 s).

const BLINK := 160.0
const BLINK_REACH_UP := 1.4
const BLINK_DAMAGE := 2.5
const BLINK_WIDTH := 16.0
const BLINK_GUARD := 0.4

const IMAGE_TIME := 1.5
const IMAGE_RADIUS := 16.0 # its body: shots that touch it are gone
const IMAGE_BURST := 1.0
const IMAGE_BURST_RADIUS := 80.0
const LURE_CONE := 0.9 # cos: a new shot heading within ~25 degrees of the ship is aimed at an afterimage instead
const MAX_IMAGES := 6

const ASSASSIN_TIME := 1.0
const ZAP_EVERY := 0.5
const ZAP_REACH := 180.0
const ZAP_DAMAGE := 0.4
const WALK_IMAGE := 1.5

const ULT_TIME := 3.0
const ULT_BLINKS := 12
const ULT_DAMAGE := 3.0
const ULT_BOSS := 3

const SHADOW_TIME := 1.0
const TRAIL_TIME := 1.0
const TRAIL_TICK := 0.25
const TRAIL_DAMAGE := 0.4
const SOUL_TIME := 3.0
const SOUL_RECHARGE := 12.0
const GHOST_TIME := 2.0
const GHOST_RECHARGE := 120.0
const GHOST_HEALTH := 0.5

const PASS_TIME := 0.6 # a shot that passed the ship goes on passing this long, then counts again

const TONE := Color(0.55, 0.75, 1.0)
const BOLT := Color(0.8, 0.95, 1.0)

var images: Array = [] # {pos, time, zap, soul}
var trails: Array = [] # 번개 발자국: {a, b, time, tick}
var flashes: Array = [] # drawn blink lines: {a, b, time}
var blink_at := -100.0
var assassin_used := true
var refund_used := true
var walk_clock := 0.0
var soul_ready_at := 0.0
var unseen := 0.0
var ghost_time := 0.0
var ghost_ready_at := 0.0
var ult_time := 0.0
var ult_clock := 0.0
var ult_left_blinks := 0
var ult_boss_hits := {}
var ult_struck := {} # enemy id -> blinks aimed at it this ultimate (the next goes for the least struck)
var _assassin_tick := -1.0
var _shadow_copy := false
var pending_dir := Vector2.ZERO # a blink asked for between ticks (input while the world stands still): done on the next tick
var ult_boss_struck := {} # boss id -> its hits from the ultimate's blinks (at most ULT_BOSS)
var _image_spots := PackedVector2Array() # this tick's afterimages, for the shot checks
var _image_box := Rect2()

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func bonus_cells() -> int:
	return 1 if _upgrade("su_phantom_chain") else 0

## The ship screen: a blink through the target every PREVIEW_BLINK s (a cell comes back in about that while moving).
const PREVIEW_BLINK := 3.0
func preview_dps(dps: float) -> float:
	var crit: float = 1.0 + minf(1.0, 0.05 + s.stat("crit"))
	return dps + float(s.attack_damage()) * BLINK_DAMAGE / PREVIEW_BLINK * crit

func blink_reach() -> float:
	return BLINK * (BLINK_REACH_UP if _perk("perk_phantom_reach") else 1.0)

# --- the blink --------------------------------------------------------------------------------------------------------
func on_dash(direction: Vector2) -> void:
	# The blink happens on the next tick (RunState keeps dash_time until then, so no second dash comes in between): input that
	# arrives while the world stands still (the boss intro, a phase change) waits for it like any dash.
	pending_dir = direction
	s.invincible = maxf(float(s.invincible), BLINK_GUARD)

func _do_blink() -> void:
	var direction := pending_dir
	pending_dir = Vector2.ZERO
	var start := Vector2(s.player)
	blink_at = float(s.elapsed)
	assassin_used = false
	refund_used = false # before the blink: a kill on its line gives the cell back
	_blink(start, direction, blink_reach(), BLINK_DAMAGE, false)
	s.dash_time = 0.0 # the blink is the move
	s.invincible = maxf(float(s.invincible), BLINK_GUARD)
	_add_image(start, false)
	# 영혼 분리: the place it left keeps a soul that draws all fire, and the ship is unseen for a while.
	if _perk("perk_phantom_split") and float(s.elapsed) >= soul_ready_at:
		soul_ready_at = float(s.elapsed) + SOUL_RECHARGE
		_add_image(start, true)
		unseen = SOUL_TIME

## The ship jumps `reach` px along `direction` (inside the field) and everything on the line takes `share` of the attack.
func _blink(start: Vector2, direction: Vector2, reach: float, share: float, ultimate: bool) -> Vector2:
	var bounds: Rect2 = s.player_bounds()
	var end: Vector2 = (start + direction.normalized() * reach).clamp(bounds.position, bounds.end)
	s.player = end
	s.velocity = Vector2.ZERO
	s.destination = Vector2.INF
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var reach_line := BLINK_WIDTH + float(enemy.radius)
		if Geometry2D.get_closest_point_to_segment(enemy.pos, start, end).distance_squared_to(enemy.pos) > reach_line * reach_line: continue
		if ultimate and int(enemy.kind) in [13, 14]:
			# The ultimate hits a boss at most ULT_BOSS times, aimed at it or not.
			if int(ult_boss_struck.get(int(enemy.id), 0)) >= ULT_BOSS: continue
			ult_boss_struck[int(enemy.id)] = int(ult_boss_struck.get(int(enemy.id), 0)) + 1
		_strike(enemy, share, "ult" if ultimate else "main")
	flashes.append({"a": start, "b": end, "time": 0.25})
	if _perk("perk_phantom_trail") and not ultimate: trails.append({"a": start, "b": end, "time": TRAIL_TIME, "tick": 0.0})
	s.event.emit("teleport")
	return end

func _strike(enemy: Dictionary, share: float, source: String) -> void:
	var amount: float = float(s.attack_damage()) * share
	var crit: bool = s.rng.randf() < minf(1.0, 0.05 + s.stat("crit"))
	if crit: amount *= 2.0 + 0.01 * s.stat("crit_dmg")
	if int(enemy.id) < 0:
		s.BossSpecial.hit_core(s, enemy, amount)
		return
	var alive_before: bool = enemy.hp > 0
	s.Effects.hit(s, source, enemy, amount, true, true, "crit" if crit else "shock")
	s.Synergy.shock_hit(s, enemy)
	# 연속 섬광: a blink that kills gives its cell back (once a blink).
	if alive_before and enemy.hp <= 0 and _upgrade("su_phantom_chain") and not refund_used and source == "main":
		refund_used = true
		s.stamina = minf(float(s.max_stamina()), float(s.stamina) + float(s.DASH_COST))

# --- the shots: 암살, 그림자 분신 -------------------------------------------------------------------------------------------
func shaped(bullet: Dictionary) -> void:
	if _shadow_copy: return
	# 암살: the first attack after a blink (all its shots) is a sure crit at +100%.
	if _upgrade("su_phantom_assassin") and float(s.elapsed) - blink_at <= ASSASSIN_TIME and (not assassin_used or _assassin_tick == float(s.elapsed)):
		assassin_used = true
		_assassin_tick = float(s.elapsed)
		if not bool(bullet.get("crit", false)):
			bullet.damage = float(bullet.damage) * (2.0 + 0.01 * s.stat("crit_dmg"))
			bullet.crit = true
		bullet.damage = float(bullet.damage) * 2.0
	# 그림자 분신: a young afterimage fires the same shot from where it stands (each blade from its own side).
	if _perk("perk_phantom_shadow") and not images.is_empty():
		var target_id := int(bullet.get("aim_id", s.target_id))
		var target := _enemy(target_id)
		var offset: Vector2 = Vector2(bullet.pos) - Vector2(s.player)
		var amount: float = float(bullet.damage) / (1.0 + 0.35 * s.stat("plasma"))
		for image: Dictionary in images:
			if bool(image.soul) or IMAGE_TIME - float(image.time) > SHADOW_TIME: continue
			var from: Vector2 = Vector2(image.pos) + offset
			var heading: Vector2 = from.direction_to(target.pos) if not target.is_empty() else Vector2(bullet.velocity).normalized()
			if heading == Vector2.ZERO: continue
			_shadow_copy = true
			s.fire_bullet(from, heading, amount, target_id, false, bool(bullet.get("crit", false)))
			_shadow_copy = false

# --- afterimages ------------------------------------------------------------------------------------------------------
func _add_image(at: Vector2, soul: bool) -> void:
	images.append({"pos": at, "time": SOUL_TIME if soul else IMAGE_TIME, "zap": ZAP_EVERY, "soul": soul})
	while images.size() > MAX_IMAGES:
		var oldest := 0
		for k in images.size():
			if not bool(images[k].soul) and float(images[k].time) < float(images[oldest].time): oldest = k
		images.remove_at(oldest)

func step(dt: float) -> void:
	if s.over: return
	if pending_dir != Vector2.ZERO:
		if s.dying: pending_dir = Vector2.ZERO
		else: _do_blink()
	unseen = maxf(0.0, unseen - dt)
	# 번개 잔상: moving without blinking leaves an afterimage every WALK_IMAGE s.
	if _upgrade("su_phantom_storm") and Vector2(s.velocity).length() > 40.0 and not s.dying:
		walk_clock += dt
		if walk_clock >= WALK_IMAGE:
			walk_clock = 0.0
			_add_image(Vector2(s.player), false)
	for k in range(images.size() - 1, -1, -1):
		var image: Dictionary = images[k]
		image.time = float(image.time) - dt
		if _upgrade("su_phantom_storm") and not bool(image.soul):
			image.zap = float(image.zap) - dt
			if float(image.zap) <= 0.0:
				image.zap = ZAP_EVERY
				_zap(Vector2(image.pos))
		if float(image.time) > 0.0: continue
		images.remove_at(k)
		if not bool(image.soul): _burst(Vector2(image.pos))
	_cache_images()
	_step_trails(dt)
	for k in range(flashes.size() - 1, -1, -1):
		flashes[k].time = float(flashes[k].time) - dt
		if float(flashes[k].time) <= 0.0: flashes.remove_at(k)
	if ghost_time > 0.0:
		ghost_time = maxf(0.0, ghost_time - dt)
		if ghost_time <= 0.0 and not s.dying and not s.over:
			s.hp = maxf(float(s.hp), float(s.max_hp) * GHOST_HEALTH) # health healed meanwhile stays
			s._revived()

func _zap(at: Vector2) -> void:
	var best: Dictionary = {}
	var best_d := ZAP_REACH * ZAP_REACH
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var d: float = at.distance_squared_to(enemy.pos)
		if d < best_d:
			best_d = d
			best = enemy
	if best.is_empty(): return
	s.Effects.hit(s, "su_phantom_storm", best, float(s.attack_damage()) * ZAP_DAMAGE, true, true, "shock")
	s.effect.emit("chain", at, Vector2(best.pos), 0.0)

func _burst(at: Vector2) -> void:
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		if at.distance_to(enemy.pos) > IMAGE_BURST_RADIUS + float(enemy.radius): continue
		s.Effects.hit(s, "main", enemy, float(s.attack_damage()) * IMAGE_BURST, true, true, "shock")
	s.effect.emit("blast", at, Vector2.ZERO, IMAGE_BURST_RADIUS)

func _step_trails(dt: float) -> void:
	for k in range(trails.size() - 1, -1, -1):
		var trail: Dictionary = trails[k]
		trail.time = float(trail.time) - dt
		trail.tick = float(trail.tick) - dt
		if float(trail.tick) <= 0.0:
			trail.tick = TRAIL_TICK
			for enemy: Dictionary in s.enemies:
				if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
				var reach := BLINK_WIDTH + float(enemy.radius)
				if Geometry2D.get_closest_point_to_segment(enemy.pos, trail.a, trail.b).distance_squared_to(enemy.pos) > reach * reach: continue
				s.Effects.hit(s, "perk_phantom_trail", enemy, float(s.attack_damage()) * TRAIL_DAMAGE, true, true, "shock")
		if float(trail.time) <= 0.0: trails.remove_at(k)

## The afterimages' places for this tick, and one box round them all (a shot outside it is skipped at once).
func _cache_images() -> void:
	_image_spots = PackedVector2Array()
	for image: Dictionary in images: _image_spots.append(Vector2(image.pos))
	if _image_spots.is_empty(): return
	_image_box = Rect2(_image_spots[0], Vector2.ZERO)
	for spot: Vector2 in _image_spots: _image_box = _image_box.expand(spot)
	_image_box = _image_box.grow(IMAGE_RADIUS + 40.0) # the shot's own radius and a tick's flight

## Enemy shots and the afterimages: a new shot aimed at the ship turns toward the nearest afterimage (a soul: every new shot), and a
## shot that touches one is gone.
func catch_shot(shot: Dictionary, previous: Vector2) -> bool:
	if images.is_empty(): return false
	if not bool(shot.get("lure_seen", false)):
		shot.lure_seen = true
		var heading := Vector2(shot.velocity).normalized()
		var to_ship := Vector2(shot.pos).direction_to(s.player)
		var soul_out := images.any(func(image: Dictionary) -> bool: return bool(image.soul))
		if soul_out or heading.dot(to_ship) > LURE_CONE:
			var nearest: Dictionary = {}
			var best := INF
			for image: Dictionary in images:
				if soul_out and not bool(image.soul): continue
				var d: float = Vector2(shot.pos).distance_squared_to(image.pos)
				if d < best:
					best = d
					nearest = image
			if not nearest.is_empty():
				shot.velocity = Vector2(shot.pos).direction_to(nearest.pos) * Vector2(shot.velocity).length()
	var at := Vector2(shot.pos)
	if _image_spots.is_empty() or not _image_box.has_point(at): return false
	var reach := IMAGE_RADIUS + float(shot.get("radius", 5.0))
	for spot: Vector2 in _image_spots:
		if absf(at.x - spot.x) > reach + 30.0 or absf(at.y - spot.y) > reach + 30.0: continue # a tick's flight at most
		if Geometry2D.get_closest_point_to_segment(spot, previous, at).distance_squared_to(spot) <= reach * reach: return true
	return false

## Unseen (영혼 분리) or a ghost (유령화): shots pass the ship.
func shot_misses(shot: Dictionary) -> bool:
	if float(shot.get("passed_until", -1.0)) > float(s.elapsed): return true
	if unseen > 0.0 or ghost_time > 0.0:
		shot.passed_until = float(s.elapsed) + PASS_TIME
		return true
	return false

# --- 천 개의 섬광 -------------------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	ult_time = ULT_TIME
	ult_clock = 0.0
	ult_left_blinks = ULT_BLINKS
	ult_boss_hits = {}
	ult_struck = {}
	ult_boss_struck = {}
	s.invincible = maxf(float(s.invincible), ULT_TIME + 0.1)

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	if s.dying or s.over: # the wreck does not blink on
		ult_time = 0.0
		ult_left_blinks = 0
		return
	ult_time = maxf(0.0, ult_time - dt)
	ult_clock -= dt
	while ult_clock <= 0.0 and ult_left_blinks > 0:
		ult_clock += ULT_TIME / float(ULT_BLINKS)
		ult_left_blinks -= 1
		var target := _ult_target()
		if target.is_empty(): continue
		var start := Vector2(s.player)
		var through: Vector2 = Vector2(target.pos) + start.direction_to(target.pos) * (float(target.radius) + 40.0)
		_add_image(start, false)
		_blink(start, start.direction_to(through), start.distance_to(through), ULT_DAMAGE, true)
		ult_struck[int(target.id)] = int(ult_struck.get(int(target.id), 0)) + 1
		if int(target.kind) in [13, 14]: ult_boss_hits[int(target.id)] = int(ult_boss_hits.get(int(target.id), 0)) + 1

## The next enemy for a blink: the least struck so far this ultimate, the nearest of those; a boss only while it has had fewer than
## ULT_BOSS.
func _ult_target() -> Dictionary:
	var best: Dictionary = {}
	var best_key := INF
	var field := Rect2(s.field)
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy) or not field.has_point(enemy.pos): continue
		if int(enemy.kind) in [13, 14] and int(ult_boss_struck.get(int(enemy.id), 0)) >= ULT_BOSS: continue
		var key: float = float(ult_struck.get(int(enemy.id), 0)) * 1.0e7 + Vector2(s.player).distance_squared_to(enemy.pos)
		if key < best_key:
			best_key = key
			best = enemy
	return best

func ult_left() -> float:
	return ult_time

func ult_total() -> float:
	return ULT_TIME

# --- 유령화 --------------------------------------------------------------------------------------------------------------
func save_from_death() -> bool:
	if not _perk("perk_phantom_ghost") or float(s.elapsed) < ghost_ready_at or ghost_time > 0.0: return false
	ghost_ready_at = float(s.elapsed) + GHOST_RECHARGE
	ghost_time = GHOST_TIME
	s.hp = 1.0
	s.invincible = maxf(float(s.invincible), GHOST_TIME + 0.05)
	s.effect.emit("revive_burst", s.player, Vector2.ZERO, 160.0)
	return true

# --- helpers ----------------------------------------------------------------------------------------------------------
func _enemy(id: int) -> Dictionary:
	if id == 0: return {}
	for enemy: Dictionary in s.enemies:
		if int(enemy.id) == id and enemy.hp > 0 and not bool(enemy.get("untargetable", false)): return enemy
	return {}

# --- drawing ----------------------------------------------------------------------------------------------------------
func draw(canvas: Node2D, glows: Array) -> void:
	var time := float(Time.get_ticks_msec()) * 0.001
	for image: Dictionary in images:
		var at := Vector2(image.pos)
		var life: float = clampf(float(image.time) / (SOUL_TIME if bool(image.soul) else IMAGE_TIME), 0.0, 1.0)
		var tone: Color = Color(0.85, 0.7, 1.0) if bool(image.soul) else TONE
		_ghost(canvas, at, Vector2(s.aim), tone, 0.25 + 0.45 * life)
		if _upgrade("su_phantom_storm") and not bool(image.soul):
			for k in 2:
				var a := time * 7.0 + float(k) * PI
				canvas.draw_line(at + Vector2.from_angle(a) * 10.0, at + Vector2.from_angle(a + 0.7) * 20.0, Color(BOLT, 0.8 * life), 1.6, true)
		glows.append([at, 26.0, Color(tone, 0.3 * life)])
	for trail: Dictionary in trails:
		var fade: float = clampf(float(trail.time) / TRAIL_TIME, 0.0, 1.0)
		canvas.draw_line(trail.a, trail.b, Color(BOLT, 0.25 * fade), 10.0, false)
		var jag := PackedVector2Array()
		var steps := 8
		for i in steps + 1:
			var t := float(i) / float(steps)
			var side := Vector2(trail.b - trail.a).normalized().orthogonal() * sin(time * 30.0 + float(i) * 2.1) * 6.0 * (0.0 if i == 0 or i == steps else 1.0)
			jag.append(Vector2(trail.a).lerp(trail.b, t) + side)
		canvas.draw_polyline(jag, Color(BOLT, 0.85 * fade), 2.0, true)
	for flash: Dictionary in flashes:
		var fade: float = clampf(float(flash.time) / 0.25, 0.0, 1.0)
		canvas.draw_line(flash.a, flash.b, Color(TONE, 0.35 * fade), 14.0 * fade + 2.0, false)
		canvas.draw_line(flash.a, flash.b, Color(1, 1, 1, 0.9 * fade), 2.5, false)
	if unseen > 0.0 or ghost_time > 0.0:
		canvas.draw_arc(s.player, 26.0, 0.0, TAU, 32, Color(0.85, 0.7, 1.0, 0.5), 2.0, true)

## A see-through copy of the ship's outline.
func _ghost(canvas: Node2D, at: Vector2, facing: Vector2, tone: Color, alpha: float) -> void:
	var f := facing.normalized() if facing.length_squared() > 0.01 else Vector2.UP
	var side := f.orthogonal()
	var shape := PackedVector2Array([at + f * 16.0, at + side * 11.0 - f * 8.0, at - f * 4.0, at - side * 11.0 - f * 8.0])
	canvas.draw_colored_polygon(shape, Color(tone, 0.35 * alpha))
	var closed := PackedVector2Array(shape)
	closed.append(shape[0])
	canvas.draw_polyline(closed, Color(tone, 0.9 * alpha), 1.6, true)
