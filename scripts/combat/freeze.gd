extends RefCounted
## 빙결 (2026-12-11 user). An enemy frozen by 스위프트's 절대영도, by a shot its 빙결 반사탄 parry sent back, or by its other ice
## perks stands still and takes FROZEN_DAMAGE from the ship's hits (+100%; every frozen or chilled enemy used to take +30%). The ice
## breaks on the BREAK_HITS-th hit (the breaking hit still lands frozen): the shattering ice deals SHATTER_DAMAGE x the ship's attack
## at once ("빙결이 풀리면 그 적은 150%의 피해를 받아") and the enemy moves THAW_SLOW slower for THAW_TIME s ("3초간 이속 40% 감소").
## The ice shows how many hits it has taken: world.gd draws a look for 0, 1 and 2 hits. A freeze that runs out by itself just ends
## (no shatter, no slow). The cold zones of 빙결탄 / 냉기 궤적 only chill: CHILL_DAMAGE.
##
## Enemy keys: `freeze_time` (s left, 0 = not frozen), `freeze_hits` (0..BREAK_HITS-1), `thaw_until` (s.elapsed the thaw ends),
## `chill_until` (s.elapsed a 40% slow from 얼음 광선 ends), `ult_cast` (the 절대영도 cast that already froze it), `freeze_ult` (the
## ice is 절대영도's: it melts when the ultimate ends, whatever time it had), `shatter_due` (the burst waits until the breaking hit
## has landed: after_hit), `ice_velocity` (its velocity when the ice came: given back when the ice goes, so a 차원 추격자 frozen
## mid-dash finishes its dash and a treasure meteor flies on), `on_trail` (on 냉기 궤적 this tick: SwiftKit sets it).

const FROZEN_DAMAGE := 2.0
const BREAK_HITS := 3
const SHATTER_DAMAGE := 1.5
const THAW_SLOW := 0.4
const THAW_TIME := 3.0
const CHILL_DAMAGE := 1.3 # 스위프트's trait on chilled enemies (cold zones, 냉기 궤적), as before
const CHILL_SLOW := 0.4 # 얼음 광선's hit slow
const VIRUS_SLOW := 0.3 # 스펙터's virus (2026-12-13 user: moves and attacks 30% slower, for good; not while it is hacked)

static func frozen(enemy: Dictionary) -> bool:
	return float(enemy.get("freeze_time", 0.0)) > 0.0

static func thawing(s: RefCounted, enemy: Dictionary) -> bool:
	return float(enemy.get("thaw_until", -1.0)) > float(s.elapsed)

## The ice look: -1 not frozen, else the hits taken so far (0, 1 or 2).
static func stage(enemy: Dictionary) -> int:
	return int(enemy.get("freeze_hits", 0)) if frozen(enemy) else -1

## Freezes `enemy` for `seconds`. An enemy that is frozen already keeps its cracks and only keeps the longer of the two times; a
## thawing one freezes again with fresh ice. `quiet`: no flash of its own (절대영도 freezes everything under one big effect).
static func freeze(s: RefCounted, enemy: Dictionary, seconds: float, ult: bool = false, quiet: bool = false) -> void:
	if enemy.hp <= 0 or seconds <= 0.0 or bool(enemy.get("untargetable", false)): return
	if not frozen(enemy):
		enemy.freeze_hits = 0
		enemy.thaw_until = -1.0
		enemy.freeze_ult = ult
		enemy.ice_velocity = Vector2(enemy.get("velocity", Vector2.ZERO))
		if not quiet: s.effect.emit("ice_lock", enemy.pos, Vector2.ZERO, float(enemy.radius))
	elif not ult and seconds > float(enemy.freeze_time):
		enemy.freeze_ult = false # ice of its own that outlasts the ultimate's
	enemy.freeze_time = maxf(float(enemy.get("freeze_time", 0.0)), seconds)

## The ice is gone (melted, broken or the ultimate over): the enemy gets back the velocity it had when the ice came.
static func _release(enemy: Dictionary) -> void:
	enemy.freeze_time = 0.0
	enemy.freeze_hits = 0
	if enemy.has("ice_velocity"):
		enemy.velocity = Vector2(enemy.ice_velocity)
		enemy.erase("ice_velocity")

## Called for every enemy at the top of the enemy loop: true while it is frozen (it then neither moves nor acts this tick).
## `dt` is the plain tick: the ice melts in real game time, whatever slows the enemy.
static func held(s: RefCounted, enemy: Dictionary, dt: float) -> bool:
	if float(s.ult_freeze) > 0.0:
		# A body that cannot be hit (a killed 지뢰 on its fuse, a mini 차원 추격자) takes no ice but still stands still under
		# 절대영도, as before the ice became per enemy.
		if bool(enemy.get("untargetable", false)): return true
		# 절대영도 catches every enemy once per cast, the ones that arrive during it too (a broken one is not caught again).
		if int(enemy.get("ult_cast", -1)) != int(s.ult_freeze_cast):
			enemy.ult_cast = int(s.ult_freeze_cast)
			freeze(s, enemy, float(s.ult_freeze), true, true)
	var left := float(enemy.get("freeze_time", 0.0))
	if left <= 0.0: return false
	if bool(enemy.get("freeze_ult", false)) and float(s.ult_freeze) <= 0.0:
		_release(enemy)
		return false
	enemy.freeze_time = maxf(0.0, left - dt)
	if float(enemy.freeze_time) <= 0.0:
		_release(enemy) # melted away: back to normal, no thaw state
		return false
	return true

## The share of the tick an enemy gets while thawing or chilled by 얼음 광선 (the bigger slow counts, they do not stack).
static func time_scale(s: RefCounted, enemy: Dictionary) -> float:
	var slow := 0.0
	if thawing(s, enemy): slow = THAW_SLOW
	if float(enemy.get("chill_until", -1.0)) > float(s.elapsed): slow = maxf(slow, CHILL_SLOW)
	# A ship's own slow on one enemy (오라클 운명의 족쇄: 75% until its star lands): `slow_power` until `slow_until`.
	if float(enemy.get("slow_until", -1.0)) > float(s.elapsed): slow = maxf(slow, float(enemy.get("slow_power", 0.0)))
	if bool(enemy.get("virus", false)) and int(enemy.get("hacked_left", 0)) <= 0: slow = maxf(slow, VIRUS_SLOW)
	return 1.0 - slow

## One of the ship's hits lands on `enemy` for `amount`: returns the amount after the freeze rules. A hit on ice gets the bonus and,
## with `crack`, counts toward breaking it (false: a later segment of the same 얼음 광선 firing, "광선 한 번이 한 발"). Call after_hit
## once the hit has landed (the shatter burst follows it).
static func on_hit(s: RefCounted, enemy: Dictionary, amount: float, crack: bool = true) -> float:
	if frozen(enemy):
		if crack:
			var hits := int(enemy.get("freeze_hits", 0)) + 1
			if hits >= BREAK_HITS: shatter(s, enemy)
			else:
				enemy.freeze_hits = hits
				s.effect.emit("ice_crack", enemy.pos, Vector2.ZERO, float(enemy.radius))
		return amount * FROZEN_DAMAGE
	return amount * chill_factor(s, enemy)

## The ice breaks: the burst is due (after_hit) and THAW_TIME s of THAW_SLOW follow.
static func shatter(s: RefCounted, enemy: Dictionary) -> void:
	_release(enemy)
	enemy.thaw_until = float(s.elapsed) + THAW_TIME
	enemy.shatter_due = true
	s.effect.emit("ice_shatter", enemy.pos, Vector2.ZERO, float(enemy.radius))
	s.event.emit("ice_shatter")

## After a hit has landed: the ice it broke bursts for SHATTER_DAMAGE x the ship's attack. True when it did.
static func after_hit(s: RefCounted, enemy: Dictionary) -> bool:
	if not bool(enemy.get("shatter_due", false)): return false
	enemy.erase("shatter_due")
	var was_alive := float(enemy.hp) > 0.0
	var shatter_mult: float = SHATTER_DAMAGE * (1.0 + (s.ship_module.shatter_power_bonus() if s.ship_module != null else 0.0))
	if was_alive: s.Effects.hit(s, "ice_shatter", enemy, s.attack_damage() * shatter_mult, true, true, "frost")
	if s.ship_module != null:
		s.ship_module.on_shatter(enemy)
		if was_alive and float(enemy.hp) <= 0.0:
			s.ship_module.on_shatter_kill(enemy)
	return true

## 스위프트's trait: its hits on a chilled enemy (in a cold zone, or touching 냉기 궤적 with its body) do CHILL_DAMAGE.
static func chill_factor(s: RefCounted, enemy: Dictionary) -> float:
	if not bool(s.ShipKits.traits(s).get("chill_damage", false)): return 1.0
	if bool(enemy.get("on_trail", false)) or s.Synergy.in_frost(s, enemy.pos): return CHILL_DAMAGE
	return 1.0

## 절대영도 starts: every enemy on the field freezes for the whole cast (held() catches the ones that come later). One big effect
## shows it (Ultimates.activate), not one flash per enemy.
static func ultimate(s: RefCounted, seconds: float) -> void:
	s.ult_freeze = seconds
	s.ult_freeze_cast = int(s.ult_freeze_cast) + 1
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0: continue
		enemy.ult_cast = int(s.ult_freeze_cast)
		freeze(s, enemy, seconds, true, true)

## Freezes every living enemy within `radius` of `at` (순간 동결's nova); hacked meteors fight for the ship and are left out.
static func freeze_around(s: RefCounted, at: Vector2, radius: float, seconds: float) -> int:
	var count := 0
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or s.Hack.is_hacked(enemy) or Vector2(enemy.pos).distance_to(at) > radius + float(enemy.radius): continue
		freeze(s, enemy, seconds, false, true)
		count += 1
	return count

## A living boss stands frozen: its queued attacks, beams, marks and teleports wait (RunState.tick) as they do under 절대영도.
static func boss_frozen(s: RefCounted) -> bool:
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and int(enemy.kind) in [13, 14] and frozen(enemy): return true
	return false
