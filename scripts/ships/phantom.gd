extends "res://scripts/ships/ship_module.gd"
## 팬텀 (blink, 전기 attribute, a gem ship -- 105-110% of the others; docs/ai/MOBILE_PLAN.md, user changes 2026-12-11; the user's
## favourite: keep its character). The gun (2026-12-13 user, "따다다당"): a volley of DAGGERS daggers thrown THROW_GAP s apart, then
## COOLDOWN s before the next volley; attack speed shortens both. Each dagger (reach 300) bounces from the enemy it hits to the nearest
## enemy it has not hit yet, BOUNCES times, BOUNCE_SHARE of its damage each time (it steers after that enemy). The dash is a blink:
## the ship is at once BLINK px further (대시 거리 +40% with the tier 1 perk that replaces 섬광 대쉬), everything on the line takes
## BLINK_DAMAGE, and the ship is untouchable for BLINK_GUARD s. 4 dash cells (special_dash in ships.gd), 5 with 연속 섬광.
##   Trait 잔상: every blink leaves an afterimage where the ship was, for IMAGE_TIME s: it draws enemy fire (shots aimed at the ship
##     turn toward it, shots that touch it are gone) and bursts at the end (IMAGE_BURST in IMAGE_RADIUS).
##   Start upgrades: (1) 연속 섬광: +1 dash cell, a blink that kills gives its cell back (once a blink); (2) 암살: the first attack
##     within ASSASSIN_TIME s after a blink is a sure crit with +100% damage; (3) 번개 잔상: afterimages zap the nearest enemy every
##     ZAP_EVERY s, and moving without blinking leaves one every WALK_IMAGE s.
##   Ultimate 천 개의 섬광 ULT_TIME s: untouchable; ULT_BLINKS blinks on their own, one every ULT_TIME / ULT_BLINKS s (0.075 s,
##     2026-12-13 user; was 12 blinks of 300%: the same 3600% in all), each through an enemy for ULT_DAMAGE (a boss is struck at most
##     ULT_BOSS times: 900% as before).
##   Perks: 대시 거리 +40% / 궁극 가속 (tier 1), 그림자 분신 (for SHADOW_TIME s an afterimage fires with the ship), 번개 발자국 (the
##     blink line stays charged TRAIL_TIME s), 영혼 분리 (a blink leaves a soul that draws all fire for SOUL_TIME s while the ship is
##     unseen -- shots pass it; every SOUL_RECHARGE s), 유령화 (a fatal hit: GHOST_TIME s as a ghost, untouchable, then back at
##     half health; every 120 s).

const BLINK := 160.0
const BLINK_REACH_UP := 1.4
const CHAIN_REACH_BONUS := 1.30 # SU1 연속 섬광: blink distance +30%
const CHAIN_DMG_BONUS := 1.40 # SU1 연속 섬광: blink slash damage +40%
const BLINK_DAMAGE := 2.5
const BLINK_WIDTH := 16.0
const BLINK_GUARD := 0.4

const IMAGE_TIME := 1.5
const IMAGE_RADIUS := 16.0 # its body: shots that touch it are gone
const IMAGE_BURST := 1.0
const IMAGE_BURST_RADIUS := 80.0
const LURE_CONE := 0.9 # cos: a new shot heading within ~25 degrees of the ship is aimed at an afterimage instead
const LURE_NEAR_RADIUS := 360.0 # SU4: only shots/enemies closer to the afterimage (and within 360px) are lured
const MAX_IMAGES := 6

const ASSASSIN_TIME := 1.0
const ZAP_EVERY := 0.5
const ZAP_REACH := 180.0
const ZAP_DAMAGE := 0.4
const WALK_IMAGE := 1.5

const ULT_TIME := 3.0
const ULT_BLINKS := 40 # one every 0.075 s
const ULT_DAMAGE := 0.9
const ULT_BOSS := 10
const ULT_SOUND_GAP := 0.15 # the blink sound at most this often during the ultimate
const ULT_MARK_COUNT := 10 # 10 lightning marks left along Zephyr's ultimate path
const ULT_PATH_LINGER := 1.8 # path lines & marks linger after ult ends
const ULT_PATH_WIDTH := 22.0
const ULT_PATH_TICK := 0.30
const ULT_PATH_CRIT_DMG := 0.55 # guaranteed crit damage per tick for enemies on/inside the path lines

const DAGGERS := 4
const THROW_GAP := 0.07 # s between the daggers of a volley, before attack speed
const COOLDOWN := 0.5 # s from a volley's last dagger to the next volley, before attack speed
const BOUNCES := 3
const BOUNCE_SHARE := 0.75 # x the dagger's damage on each enemy it bounces to
const BOUNCE_REACH := 260.0
const BOUNCE_TURN := 10.0 # how hard a bounced dagger steers after its enemy

const CROSS_DAMAGE := 2.40
const CROSS_WIDTH := 18.0
const DANCE_DAGGERS := 6
const DANCE_WINDOW := 2.0
const DANCE_RANGE := 1.35
const DANCE_BOUNCE_STEP := 0.25
const DANCE_BOUNCE_MAX := 2.0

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
var ult_origin := Vector2.ZERO
var ult_boss_hits := {}
var ult_struck := {} # enemy id -> blinks aimed at it this ultimate (the next goes for the least struck)
var ult_marks: Array[Dictionary] = [] # up to 10 glowing marks left on ult positions: {pos, life, max_life}
var ult_path_lines: Array[Dictionary] = [] # glowing path segments: {a, b, life, max_life}
var _ult_hull := PackedVector2Array() # convex polygon enclosed by ult path marks/lines
var _ult_path_tick := 0.0
var _ult_blinks_done := 0
var _shadow_copy := false
var pending_dir := Vector2.ZERO # a blink asked for between ticks (input while the world stands still): done on the next tick
var ult_boss_struck := {} # boss id -> its hits from the ultimate's blinks (at most ULT_BOSS)
var throws: Array = [] # the volley's daggers still to throw: their damage shares (연속 사격 adds a second round at its share)
var throw_clock := 0.0 # s to the next dagger of the volley
var cooldown := 0.0 # s to the next volley
var volley_target := 0
var _volley_spot := Vector2.INF # manual fire at nothing: where the volley goes
var _assassin_volley := false
var _bounce_copy := false
var _ult_sound_at := -100.0
var _image_spots := PackedVector2Array() # this tick's afterimages, for the shot checks
var _image_box := Rect2()

func _upgrade(id: String) -> bool:
	return s.StartUpgrades.active(s, id)

func _perk(id: String) -> bool:
	return s.stat(id) > 0.0

func bonus_cells() -> int:
	return 1 if _upgrade("su_phantom_chain") else 0

func own_gun() -> bool:
	return true

## Attack speed: the cards and the ship's rate, as RunState's gun reads them. It shortens the gap and the cooldown alike.
func attack_speed() -> float:
	return maxf(0.05, float(s.rate_scale()) * float(s.Synergy.crisis_rate(s)) * float(s.Synergy.focus_rate_factor(s)) * float(s.ShipKits.rate_factor(s)))

# --- the daggers ------------------------------------------------------------------------------------------------------
func fire(target: Dictionary, _dt: float) -> void:
	if not throws.is_empty() or cooldown > 0.0: return
	throws = []
	var base_daggers := DAGGERS + int(s.meta_trait("mech_1")) # Lv.15 오연 섬광: 4연발 -> 5연발!
	var d_count := (DANCE_DAGGERS + int(s.meta_trait("mech_1"))) if (_upgrade("su_phantom_dance") and float(s.elapsed) - blink_at <= DANCE_WINDOW) else base_daggers
	for k in d_count: throws.append(1.0)
	var tap: float = float(s.double_tap_damage_factor())
	for n in int(s.stat("double_tap")):
		for k in d_count: throws.append(tap)
	volley_target = int(target.get("id", 0))
	_volley_spot = Vector2(target.pos)
	throw_clock = 0.0
	# 암살 (SU2): ALL attacks within ASSASSIN_TIME (1.0s) after a blink get sure crit + +100% damage.
	_assassin_volley = _upgrade("su_phantom_assassin") and float(s.elapsed) - blink_at <= ASSASSIN_TIME
	s.Hack.on_attack(s, target) # one attack a volley
	_throw_due()

## Throws the daggers that are due (several in one tick at high attack speed); the last one starts the cooldown.
func _throw_due() -> void:
	while not throws.is_empty() and throw_clock <= 0.0:
		var target := _enemy(volley_target) if volley_target != 0 else {}
		if target.is_empty() and volley_target != 0: target = _enemy(int(s.target_id)) # its enemy died: the rest go for the next
		if target.is_empty():
			if volley_target != 0 or _volley_spot == Vector2.INF or s.dying:
				throws.clear()
				_end_volley()
				return
			target = {"id": 0, "pos": _volley_spot, "radius": 0.0, "hp": 1.0, "kind": -1}
		var share: float = float(throws.pop_front())
		var heading: Vector2 = Vector2(s.player).direction_to(target.pos)
		if heading != Vector2.ZERO: s.aim = heading
		s._volley(target, share)
		throw_clock += THROW_GAP / attack_speed()
	if throws.is_empty(): _end_volley()

func _end_volley() -> void:
	if cooldown <= 0.0: cooldown = COOLDOWN / attack_speed()
	_assassin_volley = false

## The nearest living enemy within BOUNCE_REACH of `from` that this dagger has not hit yet.
func _bounce_target(from: Vector2, hit: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_d := BOUNCE_REACH * BOUNCE_REACH
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or hit.has(enemy.id) or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		var d: float = from.distance_squared_to(enemy.pos)
		if d < best_d:
			best_d = d
			best = enemy
	return best

## A dagger that stopped in `enemy` flies on to the next one.
func _bounce(bullet: Dictionary, enemy: Dictionary) -> void:
	var hit: Dictionary = (bullet.hit as Dictionary).duplicate()
	var next := _bounce_target(Vector2(enemy.pos), hit)
	if next.is_empty(): return
	var from := Vector2(enemy.pos)
	var count_before: int = s.bullets.size()
	_bounce_copy = true
	s.fire_bullet(from, from.direction_to(next.pos), 1.0, int(next.id), false, bool(bullet.get("crit", false)))
	_bounce_copy = false
	if s.bullets.size() <= count_before: return
	var copy: Dictionary = s.bullets[s.bullets.size() - 1]
	var base_dagger := float(bullet.get("dagger_damage", bullet.damage))
	if _upgrade("su_phantom_dance"):
		var bnum := int(bullet.get("bounce_num", 0)) + 1
		copy.bounce_num = bnum
		copy.damage = base_dagger * minf(DANCE_BOUNCE_MAX, 1.0 + DANCE_BOUNCE_STEP * float(bnum))
	else:
		copy.damage = base_dagger * (BOUNCE_SHARE + float(s.meta_trait("mech_bounce_dmg")))
	copy.dagger_damage = base_dagger
	copy.bounces = int(bullet.bounces) - 1
	copy.dagger_pierce = int(bullet.get("dagger_pierce", 0))
	copy.hit = hit
	copy.pierce = int(copy.dagger_pierce) + hit.size() # it still passes through as many new enemies as the thrown one
	copy.seek_id = int(next.id)
	copy.life_max = BOUNCE_REACH * 1.3 / maxf(1.0, Vector2(copy.velocity).length())
	copy.boomerang = false
	copy.bounce_left = 0
	copy.bounced = true

func on_hit(bullet: Dictionary, enemy: Dictionary) -> void:
	if bool(bullet.get("drone", false)) or String(bullet.get("src", "main")) != "main": return
	if int(bullet.get("bounces", 0)) <= 0: return
	if (bullet.hit as Dictionary).size() <= int(bullet.get("pierce", 0)): return # it flies on through this one
	_bounce(bullet, enemy)

## The ship screen: a blink through the target every PREVIEW_BLINK s (a cell comes back in about that while moving).
const PREVIEW_BLINK := 3.0
func preview_dps(dps: float) -> float:
	var crit: float = 1.0 + minf(1.0, 0.05 + s.stat("crit"))
	return dps + float(s.attack_damage()) * BLINK_DAMAGE / PREVIEW_BLINK * crit

func blink_reach() -> float:
	var mult := BLINK_REACH_UP if _perk("perk_phantom_reach") else 1.0
	if _upgrade("su_phantom_chain"): mult *= CHAIN_REACH_BONUS
	return BLINK * mult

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
	var b_dmg := BLINK_DAMAGE * (CHAIN_DMG_BONUS if _upgrade("su_phantom_chain") else 1.0)
	var end := _blink(start, direction, blink_reach(), b_dmg, false)
	s.dash_time = 0.0 # the blink is the move
	s.invincible = maxf(float(s.invincible), BLINK_GUARD)
	if _upgrade("su_phantom_cross") and not images.is_empty():
		for image: Dictionary in images:
			if bool(image.soul): continue
			var img_pos := Vector2(image.pos)
			for enemy: Dictionary in s.enemies + s.boss_cores:
				if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
				var reach_line := CROSS_WIDTH + float(enemy.radius)
				if Geometry2D.get_closest_point_to_segment(enemy.pos, img_pos, end).distance_squared_to(enemy.pos) <= reach_line * reach_line:
					_strike(enemy, CROSS_DAMAGE, "su_phantom_cross")
			image.time = IMAGE_TIME
			flashes.append({"a": img_pos, "b": end, "time": 0.30})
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
	flashes.append({"a": start, "b": end, "time": 0.25 if not ultimate else 0.15})
	if _perk("perk_phantom_trail") and not ultimate: trails.append({"a": start, "b": end, "time": TRAIL_TIME, "tick": 0.0})
	if not ultimate or float(s.elapsed) - _ult_sound_at >= ULT_SOUND_GAP:
		if ultimate: _ult_sound_at = float(s.elapsed)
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
	if _bounce_copy: return # a bounce: _bounce sets it up
	bullet.bounces = BOUNCES + int(s.meta_trait("mech_bounce_add"))
	bullet.dagger_pierce = int(bullet.get("pierce", 0))
	if _upgrade("su_phantom_dance") and float(s.elapsed) - blink_at <= DANCE_WINDOW and bullet.has("life_max"):
		bullet.life_max = float(bullet.life_max) * DANCE_RANGE
	if _shadow_copy:
		bullet.dagger_damage = float(bullet.damage)
		return
	# 암살 (SU2): ALL attacks fired within 1.0s after a blink are sure crits at +100% damage.
	var ass_active := _assassin_volley or (_upgrade("su_phantom_assassin") and float(s.elapsed) - blink_at <= ASSASSIN_TIME)
	if ass_active:
		if not bool(bullet.get("crit", false)):
			bullet.damage = float(bullet.damage) * (2.0 + 0.01 * s.stat("crit_dmg"))
			bullet.crit = true
		bullet.damage = float(bullet.damage) * 2.0
	bullet.dagger_damage = float(bullet.damage)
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
	if not throws.is_empty():
		throw_clock -= dt
		_throw_due()
	elif cooldown > 0.0: cooldown = maxf(0.0, cooldown - dt)
	# Bounced daggers steer after the enemy they bounced to.
	for bullet: Dictionary in s.bullets:
		var id := int(bullet.get("seek_id", 0))
		if id == 0: continue
		var goal := _enemy(id)
		if goal.is_empty():
			bullet.seek_id = 0
			continue
		var speed: float = Vector2(bullet.velocity).length()
		bullet.velocity = Vector2(bullet.velocity).lerp(Vector2(bullet.pos).direction_to(goal.pos) * speed, minf(1.0, dt * BOUNCE_TURN))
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
	_step_ult_path(dt)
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

## Enemy shots and the afterimages:
## - Soul (영혼 분리 perk) always lures every shot and absorbs hits.
## - Normal afterimage decoy lure is unlocked via SU4 (`su_phantom_cross`) and ONLY lures shots/enemies
##   that are closer to the afterimage than to the ship (within LURE_NEAR_RADIUS), absorbing shots that hit it.
func catch_shot(shot: Dictionary, previous: Vector2) -> bool:
	if images.is_empty(): return false
	var soul_out := images.any(func(image: Dictionary) -> bool: return bool(image.soul))
	var lure_enabled := soul_out or _upgrade("su_phantom_cross")
	if not lure_enabled: return false
	if not bool(shot.get("lure_seen", false)):
		shot.lure_seen = true
		var shot_pos := Vector2(shot.pos)
		var heading := Vector2(shot.velocity).normalized()
		var to_ship := shot_pos.direction_to(s.player)
		if soul_out or heading.dot(to_ship) > LURE_CONE:
			var ship_d2 := shot_pos.distance_squared_to(Vector2(s.player))
			var nearest: Dictionary = {}
			var best := INF
			for image: Dictionary in images:
				if soul_out and not bool(image.soul): continue
				var d: float = shot_pos.distance_squared_to(image.pos)
				if not soul_out:
					# SU4: only enemies/shots closer to the afterimage than to the ship (and nearby) are deceived!
					if d >= ship_d2 or d > LURE_NEAR_RADIUS * LURE_NEAR_RADIUS: continue
				if d < best:
					best = d
					nearest = image
			if not nearest.is_empty():
				shot.velocity = shot_pos.direction_to(nearest.pos) * Vector2(shot.velocity).length()
	var at := Vector2(shot.pos)
	if _image_spots.is_empty() or not _image_box.has_point(at): return false
	var reach := IMAGE_RADIUS + float(shot.get("radius", 5.0))
	for image: Dictionary in images:
		if not soul_out and not _upgrade("su_phantom_cross"): continue
		var spot := Vector2(image.pos)
		if absf(at.x - spot.x) > reach + 30.0 or absf(at.y - spot.y) > reach + 30.0: continue
		if Geometry2D.get_closest_point_to_segment(spot, previous, at).distance_squared_to(spot) <= reach * reach: return true
	return false

## Unseen (영혼 분리), a ghost (유령화), or Zephyr's ultimate (천 개의 섬광): shots pass the ship.
func shot_misses(shot: Dictionary) -> bool:
	if ult_time > 0.0: return true
	if float(shot.get("passed_until", -1.0)) > float(s.elapsed): return true
	if unseen > 0.0 or ghost_time > 0.0:
		shot.passed_until = float(s.elapsed) + PASS_TIME
		return true
	return false

func on_damage_taken_scale() -> float:
	return 0.0 if ult_time > 0.0 else 1.0

func absorb_hit(_amount: float) -> bool:
	return ult_time > 0.0

func on_laser(_serial: int, _enemy: Dictionary) -> bool:
	return ult_time > 0.0

# --- 천 개의 섬광 -------------------------------------------------------------------------------------------------------
func has_ultimate() -> bool:
	return true

func ultimate() -> void:
	ult_time = ULT_TIME
	ult_clock = 0.0
	ult_left_blinks = ULT_BLINKS + (12 if s.meta_trait("mech_3") > 0.0 else 0) # Lv.30 만 개의 섬광: 40회 -> 52회!
	ult_boss_hits = {}
	ult_struck = {}
	ult_boss_struck = {}
	ult_marks.clear()
	ult_path_lines.clear()
	_ult_hull = PackedVector2Array()
	_ult_path_tick = 0.0
	_ult_blinks_done = 0
	ult_origin = Vector2(s.player)
	# Leave the 1st mark right where Zephyr casts the ultimate & refill stamina to full
	_add_ult_mark(ult_origin)
	s.stamina = float(s.max_stamina())
	s.invincible = maxf(float(s.invincible), ULT_TIME + 0.1)

func _add_ult_mark(at: Vector2) -> void:
	if ult_marks.size() >= ULT_MARK_COUNT: return
	var dur := ult_time + ULT_PATH_LINGER
	ult_marks.append({"pos": at, "life": dur, "max_life": dur})
	_rebuild_ult_hull()

func _rebuild_ult_hull() -> void:
	var pts := PackedVector2Array()
	for mk: Dictionary in ult_marks:
		pts.append(Vector2(mk.pos))
	for seg: Dictionary in ult_path_lines:
		pts.append(Vector2(seg.a))
		pts.append(Vector2(seg.b))
	_ult_hull = Geometry2D.convex_hull(pts) if pts.size() >= 3 else PackedVector2Array()

func _enemy_in_ult_path(enemy: Dictionary) -> bool:
	var epos := Vector2(enemy.pos)
	if _ult_hull.size() >= 3 and Geometry2D.is_point_in_polygon(epos, _ult_hull):
		return true
	var r := ULT_PATH_WIDTH + float(enemy.radius)
	var r2 := r * r
	for seg: Dictionary in ult_path_lines:
		if Geometry2D.get_closest_point_to_segment(epos, Vector2(seg.a), Vector2(seg.b)).distance_squared_to(epos) <= r2:
			return true
	return false

func _step_ult_path(dt: float) -> void:
	var changed := false
	for i in range(ult_marks.size() - 1, -1, -1):
		ult_marks[i].life = float(ult_marks[i].life) - dt
		if float(ult_marks[i].life) <= 0.0:
			ult_marks.remove_at(i)
			changed = true
	for i in range(ult_path_lines.size() - 1, -1, -1):
		ult_path_lines[i].life = float(ult_path_lines[i].life) - dt
		if float(ult_path_lines[i].life) <= 0.0:
			ult_path_lines.remove_at(i)
			changed = true
	if changed: _rebuild_ult_hull()
	if ult_path_lines.is_empty(): return
	_ult_path_tick -= dt
	if _ult_path_tick > 0.0: return
	_ult_path_tick = ULT_PATH_TICK
	var crit_mult := 2.0 + 0.01 * float(s.stat("crit_dmg"))
	var dmg := float(s.attack_damage()) * ULT_PATH_CRIT_DMG * (1.0 + float(s.meta_trait("ult_power"))) * crit_mult
	for enemy: Dictionary in (s.enemies + s.boss_cores).duplicate():
		if float(enemy.hp) <= 0.0 or bool(enemy.get("untargetable", false)) or s.Hack.is_hacked(enemy): continue
		if not _enemy_in_ult_path(enemy): continue
		if int(enemy.id) < 0:
			s.BossSpecial.hit_core(s, enemy, dmg)
		else:
			s.Effects.hit(s, "ult", enemy, dmg, true, true, "crit")
			s.Synergy.shock_hit(s, enemy)

func step_ultimate(dt: float) -> void:
	if ult_time <= 0.0: return
	if s.dying or s.over: # the wreck does not blink on
		ult_time = 0.0
		ult_left_blinks = 0
		return
	ult_time = maxf(0.0, ult_time - dt)
	if ult_time > 0.0: s.invincible = maxf(float(s.invincible), 0.25)
	ult_clock -= dt
	var total_blinks := ULT_BLINKS + (12 if s.meta_trait("mech_3") > 0.0 else 0)
	var mark_step := maxi(1, int(total_blinks / ULT_MARK_COUNT))
	var u_dmg: float = ULT_DAMAGE * (1.0 + float(s.meta_trait("ult_power")))
	while ult_clock <= 0.0 and ult_left_blinks > 0:
		ult_clock += ULT_TIME / float(total_blinks)
		ult_left_blinks -= 1
		var target := _ult_target()
		if target.is_empty(): continue
		var start := Vector2(s.player)
		var through: Vector2 = Vector2(target.pos) + start.direction_to(target.pos) * (float(target.radius) + 40.0)
		_add_image(start, false)
		var end_pos := _blink(start, start.direction_to(through), start.distance_to(through), u_dmg, true)
		_ult_blinks_done += 1
		var seg_life := ult_time + ULT_PATH_LINGER
		ult_path_lines.append({"a": start, "b": end_pos, "life": seg_life, "max_life": seg_life})
		if _ult_blinks_done % mark_step == 0 and ult_marks.size() < ULT_MARK_COUNT:
			_add_ult_mark(end_pos)
		else:
			_rebuild_ult_hull()
		ult_struck[int(target.id)] = int(ult_struck.get(int(target.id), 0)) + 1
		if int(target.kind) in [13, 14]: ult_boss_hits[int(target.id)] = int(ult_boss_hits.get(int(target.id), 0)) + 1
	if ult_time <= 0.0:
		# Return Zephyr to the exact cast origin with a closing path line and brief arrival grace
		var prev_pos := Vector2(s.player)
		var bounds: Rect2 = s.player_bounds()
		var back_pos := ult_origin.clamp(bounds.position, bounds.end)
		s.player = back_pos
		s.velocity = Vector2.ZERO
		s.destination = Vector2.INF
		s.invincible = maxf(float(s.invincible), 0.4)
		if prev_pos.distance_squared_to(back_pos) > 4.0:
			ult_path_lines.append({"a": prev_pos, "b": back_pos, "life": ULT_PATH_LINGER, "max_life": ULT_PATH_LINGER})
			flashes.append({"a": prev_pos, "b": back_pos, "time": 0.25})
			_rebuild_ult_hull()
		s.event.emit("teleport")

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

func cancel_ultimate() -> bool:
	if ult_time <= 0.0: return false
	ult_left_blinks = 0
	step_ultimate(ult_time + 0.05)
	return true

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
	# Zephyr ultimate enclosed crit zone + glowing dash path lines + 10 star marks
	if _ult_hull.size() >= 3 and not ult_path_lines.is_empty():
		var h_alpha := clampf(float(ult_path_lines[ult_path_lines.size() - 1].life) / ULT_PATH_LINGER, 0.0, 1.0)
		canvas.draw_colored_polygon(_ult_hull, Color(0.45, 0.78, 1.0, 0.11 * h_alpha))
		var hull_ring := PackedVector2Array(_ult_hull)
		hull_ring.append(_ult_hull[0])
		canvas.draw_polyline(hull_ring, Color(0.70, 0.92, 1.0, 0.45 * h_alpha), 2.2, true)
	for seg: Dictionary in ult_path_lines:
		var u := clampf(float(seg.life) / maxf(0.01, float(seg.max_life)), 0.0, 1.0)
		canvas.draw_line(Vector2(seg.a), Vector2(seg.b), Color(TONE, 0.32 * u), 7.5 * u + 1.5, true)
		canvas.draw_line(Vector2(seg.a), Vector2(seg.b), Color(0.92, 0.98, 1.0, 0.85 * u), 2.0 * u + 0.8, true)
	for mk: Dictionary in ult_marks:
		var mp := Vector2(mk.pos)
		var u := clampf(float(mk.life) / maxf(0.01, float(mk.max_life)), 0.0, 1.0)
		var spin := time * 2.8
		var r := 12.0 + 2.5 * sin(time * 6.0)
		var star := PackedVector2Array()
		for k in 8:
			var ang := spin + float(k) * PI * 0.25
			var rad := r if k % 2 == 0 else r * 0.38
			star.append(mp + Vector2.from_angle(ang) * rad)
		canvas.draw_colored_polygon(star, Color(1.0, 0.90, 0.48, 0.85 * u))
		canvas.draw_arc(mp, r * 1.15, 0.0, TAU, 24, Color(BOLT, 0.65 * u), 1.6, true)
		glows.append([mp, 28.0, Color(0.65, 0.88, 1.0, 0.35 * u)])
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
