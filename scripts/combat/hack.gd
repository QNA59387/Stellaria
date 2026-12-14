extends RefCounted
## 해킹 (2026-10-28, user design in docs/ai/CLAUDE_FULL_HANDOFF_PROMPT_20261028.md sections 10 and 12): its own attribute group,
## drawn at a fixed 5% (taken from 무속성). The legendary entry card makes every HACK_EVERY-th basic attack also fire one dark purple
## hack shot; a meteor it hits (never a boss) fights for the player for HACK_LENGTH basic attacks: it shoots the nearest unhacked enemy
## with purple shots that never hurt the player, worth its own shot plus a share of the player's attack. The clocks count basic
## attacks (trigger pulls), not seconds and not follow-up shots. Upgrade numbers are start values (user go-ahead 2026-10-28).

## Hidden: when the nearest target of an automatic attack is hacked and an unhacked enemy is this close to it, the attack takes the
## unhacked one. About two average meteor bodies (radius ~25-40) apart -- near enough that a seeker or a homing shot does not swing
## wide for it. Never drawn or shown anywhere.
const HACKED_ALLY_AVOID_RADIUS := 90.0
const HACK_EVERY := 5
const HACK_LENGTH := 5
const POWER := [0.0, 0.30, 0.60] # the extra damage share by 출력 탈취 cards held: none without it, +30% a card (user 2026-10-29)
const SHOT_SPEED := 620.0
const BOUNCES := 3
const HIT_SHARE := 0.25
const BOUNCE_REACH := 420.0
const BLAST_RADIUS := 160.0
const ALLY_ATTACK_PERIOD := 1.2
const ALLY_ATTACK_SPEED := 300.0
const ALLY_BASE_DAMAGE := 8.0
## What a hacked meteor's attacks are worth (2026-12-11 user): ALLY_ATTACK_SHARE of the ship's attack for every second between its
## shots, times 출력 탈취. A meteor's own shot damage hardly grows while meteor health reaches thousands, so the ship's attack carries
## it into the late game; weighting by the shot interval keeps a slow one-shot meteor's single hit as heavy as a rapid one's stream.
const ALLY_ATTACK_SHARE := 0.6
const BOSS_KINDS := [13, 14, 24, 26] # bosses, the treasure meteor and the cutters

const CARDS := [
	{"id": "hack_core", "name": "해킹 회로", "tier": 4, "effect": "hack", "value": 1.0, "cap": 1,
		"description": "공격 5회마다 해킹탄 발사\n맞은 운석이 공격 5회 동안 아군이 됨", "note": "보스 제외 · 동시 1마리"},
	{"id": "hack_time", "name": "장기 점거", "tier": 4, "effect": "hack_time", "value": 2.0, "cap": 2, "description": "해킹 지속 공격 +2회"},
	{"id": "hack_need", "name": "고속 침투", "tier": 4, "effect": "hack_need", "value": 1.0, "cap": 3, "description": "해킹탄에 필요한 공격 -1회", "note": "최소 2회"},
	{"id": "hack_power", "name": "출력 탈취", "tier": 4, "effect": "hack_power", "value": 1.0, "cap": 2,
		"description": "해킹 추가 피해 +30%"},
	{"id": "hack_max", "name": "다중 접속", "tier": 5, "effect": "hack_max", "value": 1.0, "cap": 1, "description": "동시 해킹 +1마리"},
	{"id": "hack_bounce", "name": "연쇄 침투", "tier": 6, "effect": "hack_bounce", "value": 1.0, "cap": 1,
		"description": "해킹탄이 최대 3번 튕기며\n맞은 적을 모두 해킹"},
	{"id": "hack_blast", "name": "논리 폭탄", "tier": 6, "effect": "hack_blast", "value": 1.0, "cap": 1,
		"description": "해킹탄이 터지며\n주위 적을 모두 해킹"},
]

## The upgrades that work for a ship that hacks by itself (스펙터, hack_ship) without the entry card: the rest change the hack shot,
## which only the entry card fires.
const SHIP_HACK_EFFECTS := ["hack_time", "hack_power", "hack_max"]

static func allowed(stats: Dictionary, card: Dictionary) -> bool:
	if not String(card.get("id", "")).begins_with("hack_"): return true
	if String(card.effect) == "hack": return float(stats.get("hack", 0.0)) <= 0.0
	if float(stats.get("hack", 0.0)) > 0.0: return true
	return float(stats.get("hack_ship", 0.0)) > 0.0 and String(card.effect) in SHIP_HACK_EFFECTS

static func is_hacked(enemy: Dictionary) -> bool:
	return int(enemy.get("hacked_left", 0)) > 0

## Infected meteors cannot be hacked (2026-10-30 user).
static func hackable(enemy: Dictionary) -> bool:
	return enemy.hp > 0 and int(enemy.kind) not in BOSS_KINDS and not bool(enemy.get("heal_crystal", false)) and not bool(enemy.get("untargetable", false)) \
		and not bool(enemy.get("infected", false))

static func need(s: RefCounted) -> int:
	return maxi(2, HACK_EVERY - int(s.stat("hack_need")))

static func limit(s: RefCounted) -> int:
	return 1 + int(s.stat("hack_max")) + (int(s.ship_module.hack_slots()) if s.ship_module != null else 0)

static func length(s: RefCounted) -> int:
	var factor: float = float(s.ship_module.hack_length_factor()) if s.ship_module != null else 1.0
	return maxi(1, int(round(float(HACK_LENGTH + int(s.stat("hack_time"))) * factor)))

static func power(s: RefCounted) -> float:
	return POWER[clampi(int(s.stat("hack_power")), 0, POWER.size() - 1)]

## How much faster hacked meteors' attack clocks run (스펙터's 루트 권한); each clock runs on the meteor's own time, so freezes and
## stuns hold it as usual.
static func attack_rate(s: RefCounted) -> float:
	return float(s.ship_module.hack_attack_rate()) if s.ship_module != null else 1.0

static func hacked_count(s: RefCounted) -> int:
	var n := 0
	for enemy: Dictionary in s.enemies:
		if enemy.hp > 0 and is_hacked(enemy): n += 1
	return n

## One basic attack (a trigger pull; follow-up shots and extra pellets do not count). Hacks run down first, then the hack shot
## charges: at the limit it waits charged and fires nothing.
static func on_attack(s: RefCounted, target: Dictionary) -> void:
	for enemy: Dictionary in s.enemies:
		if not is_hacked(enemy): continue
		enemy.hacked_left = int(enemy.hacked_left) - 1
		if int(enemy.hacked_left) <= 0: release(s, enemy)
	if s.stat("hack") <= 0.0: return
	s.hack_charge = mini(need(s), int(s.hack_charge) + 1)
	if int(s.hack_charge) < need(s) or hacked_count(s) >= limit(s): return
	if target.is_empty() or int(target.get("kind", -1)) < 0: return
	s.hack_charge = 0
	var from: Vector2 = s.player
	s.hack_shots.append({"pos": from, "velocity": from.direction_to(target.pos) * SHOT_SPEED, "target": int(target.id), "age": 0.0,
		"bounces": BOUNCES if s.stat("hack_bounce") > 0 else 0, "hit": {}})
	s.event.emit("hack_fire")

static func apply(s: RefCounted, enemy: Dictionary) -> bool:
	if not hackable(enemy): return false
	var fresh := not is_hacked(enemy)
	enemy.hacked_left = length(s)
	enemy.hack_since = s.elapsed
	if fresh:
		enemy.attack = minf(float(enemy.get("attack", 0.0)), 0.6) # it turns on its own side at once
		s.effect.emit("hack_on", enemy.pos, Vector2.ZERO, float(enemy.radius))
	return true

static func release(s: RefCounted, enemy: Dictionary) -> void:
	enemy.hacked_left = 0
	s.effect.emit("hack_off", enemy.pos, Vector2.ZERO, float(enemy.radius))
	# Whatever it still owes lands at once, with its own burst.
	var owed := 0.0
	for part: Array in enemy.get("hack_debt", []): owed += float(part[0]) * float(part[1])
	enemy.hack_debt = []
	if owed > 0.0 and enemy.hp > 0:
		var burst: float = owed * BURST_SHARE * (float(s.ship_module.hack_burst_factor()) if s.ship_module != null else 1.0)
		s.effect.emit("hack_burst", enemy.pos, Vector2.ZERO, float(enemy.radius))
		s.Effects.hit(s, String(s.dmg_source), enemy, burst, false, true, "hack_burst")
		if s.ship_module != null: s.ship_module.on_hack_release(enemy, burst)

static func outstanding_debt(enemy: Dictionary) -> float:
	var owed := 0.0
	for part: Array in enemy.get("hack_debt", []): owed += float(part[0]) * float(part[1])
	return owed

## A target that is already guaranteed to die when its hack ends should not absorb more automatic attacks.
## It remains selectable when it is the only valid enemy, so attacks never stall unnecessarily.
static func doomed_by_debt(enemy: Dictionary) -> bool:
	return is_hacked(enemy) and enemy.hp > 0.0 and outstanding_debt(enemy) >= float(enemy.hp)

## Hits on a hacked meteor wait (2026-10-30 user): each is paid DEBT_SHARE of it every DEBT_STEP s for as long as the hack lasts (up
## to DEBT_TICKS ticks); what is still owed when the hack ends bursts at BURST_SHARE of it.
const DEBT_STEP := 0.25
const DEBT_TICKS := 10
const DEBT_SHARE := 0.10
const BURST_SHARE := 1.5
static func defer(enemy: Dictionary, amount: float) -> void:
	var debt: Array = enemy.get("hack_debt", [])
	debt.append([amount * DEBT_SHARE, DEBT_TICKS])
	enemy.hack_debt = debt

static func step_debts(s: RefCounted, dt: float) -> void:
	for enemy: Dictionary in s.enemies:
		var debt: Array = enemy.get("hack_debt", [])
		if debt.is_empty() or enemy.hp <= 0: continue
		if not is_hacked(enemy):
			release(s, enemy)
			continue
		enemy.hack_debt_t = float(enemy.get("hack_debt_t", DEBT_STEP)) - dt
		while float(enemy.hack_debt_t) <= 0.0 and not debt.is_empty():
			enemy.hack_debt_t = float(enemy.hack_debt_t) + DEBT_STEP
			var pay := 0.0
			for part: Array in debt:
				pay += float(part[0])
				part[1] = int(part[1]) - 1
			enemy.hack_debt = debt.filter(func(part: Array) -> bool: return int(part[1]) > 0)
			debt = enemy.hack_debt
			if pay > 0.0: s.Effects.hit(s, "hack", enemy, pay, false, true, "hack_drip")
			if enemy.hp <= 0: break

## Moves the hack shots: the first enemy touched is hacked (a boss only stops it); 연쇄 침투 bounces on to the nearest unhit
## unhacked enemy within reach, 논리 폭탄 hacks everything around each hit. Finite: each enemy is hit once per shot.
static func step(s: RefCounted, dt: float) -> void:
	step_debts(s, dt)
	step_amplify(s)
	for shot: Dictionary in s.hack_shots.duplicate():
		shot.age = float(shot.age) + dt
		for enemy: Dictionary in s.enemies:
			if int(enemy.id) == int(shot.target) and enemy.hp > 0:
				shot.velocity = Vector2(shot.velocity).lerp(Vector2(shot.pos).direction_to(enemy.pos) * SHOT_SPEED, minf(1.0, dt * 8.0))
		shot.pos = Vector2(shot.pos) + Vector2(shot.velocity) * dt
		if float(shot.age) > 3.0 or not s.field.grow(60.0).has_point(shot.pos):
			s.hack_shots.erase(shot)
			continue
		var struck: Dictionary = {}
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or shot.hit.has(int(enemy.id)): continue
			if Vector2(shot.pos).distance_to(enemy.pos) < float(enemy.radius) + 6.0:
				struck = enemy
				break
		if struck.is_empty(): continue
		shot.hit[int(struck.id)] = true
		# The shot's own hit (2026-10-28 user): 25% of the attack on what it hacks, the full attack on a boss it cannot hack.
		s.Effects.hit(s, "hack", struck, s.attack_damage() * (1.0 if int(struck.kind) in BOSS_KINDS else HIT_SHARE), true, true, "")
		if int(struck.kind) in BOSS_KINDS:
			s.hack_shots.erase(shot)
			s.effect.emit("hack_fizzle", struck.pos, Vector2.ZERO, 30.0)
			continue
		apply(s, struck)
		if s.stat("hack_blast") > 0:
			for other: Dictionary in s.enemies:
				if other != struck and Vector2(other.pos).distance_to(struck.pos) < BLAST_RADIUS + float(other.radius) * 0.5: apply(s, other)
			s.effect.emit("hack_blast", struck.pos, Vector2.ZERO, BLAST_RADIUS)
		var next: Dictionary = {}
		if int(shot.bounces) > 0:
			var best := BOUNCE_REACH
			for other: Dictionary in s.enemies:
				if not hackable(other) or is_hacked(other) or shot.hit.has(int(other.id)): continue
				var d: float = Vector2(other.pos).distance_to(struck.pos)
				if d < best: best = d; next = other
		if next.is_empty():
			s.hack_shots.erase(shot)
			continue
		shot.bounces = int(shot.bounces) - 1
		shot.target = int(next.id)
		shot.pos = struck.pos
		shot.velocity = Vector2(struck.pos).direction_to(next.pos) * SHOT_SPEED

## What a hacked meteor attacks: the nearest unhacked enemy; while the ship lets them fight each other (스펙터's 시스템 장악) and none
## is left, the nearest other enemy.
static func ally_target(s: RefCounted, from: Vector2, exclude: int = -1) -> Dictionary:
	var target := nearest_unhacked(s, from, exclude)
	if not target.is_empty() or s.ship_module == null or not s.ship_module.hack_infighting(): return target
	var best := INF
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or int(enemy.id) == exclude or bool(enemy.get("untargetable", false)) or int(enemy.kind) == 24 or not s.field.has_point(enemy.pos): continue
		var d: float = from.distance_to(enemy.pos)
		if d < best: best = d; target = enemy
	return target

## The nearest unhacked, living, targetable enemy on the field to `from` (not `exclude`), or {}.
static func nearest_unhacked(s: RefCounted, from: Vector2, exclude: int = -1, reach: float = INF) -> Dictionary:
	var best := reach
	var found: Dictionary = {}
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or is_hacked(enemy) or int(enemy.id) == exclude or bool(enemy.get("untargetable", false)) or int(enemy.kind) == 24: continue
		if not s.field.has_point(enemy.pos): continue
		var d: float = from.distance_to(enemy.pos)
		if d < best: best = d; found = enemy
	return found

static func nearest_not_doomed(s: RefCounted, from: Vector2, exclude: int = -1) -> Dictionary:
	var best := INF
	var found: Dictionary = {}
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or int(enemy.id) == exclude or doomed_by_debt(enemy) or bool(enemy.get("untargetable", false)) or int(enemy.kind) == 24: continue
		if not s.field.has_point(enemy.pos): continue
		var d: float = from.distance_to(enemy.pos)
		if d < best: best = d; found = enemy
	return found

## Section 10.1: an automatic attack whose nearest choice is hacked takes an unhacked enemy within the hidden radius of it instead.
static func prefer(s: RefCounted, chosen: Dictionary) -> Dictionary:
	if chosen.is_empty(): return chosen
	if doomed_by_debt(chosen):
		var viable := nearest_not_doomed(s, chosen.pos, int(chosen.id))
		if not viable.is_empty(): return viable
	if not is_hacked(chosen): return chosen
	var other := nearest_unhacked(s, chosen.pos, int(chosen.id), HACKED_ALLY_AVOID_RADIUS)
	return chosen if other.is_empty() else other

## A hacked shooter's shot: aimed at the nearest unhacked enemy; none on the field means it waits (section 10.3). Returns the angle,
## or NAN to hold fire.
static func ally_angle(s: RefCounted, e: Dictionary) -> float:
	var target := ally_target(s, e.pos, int(e.id))
	if target.is_empty(): return NAN
	return Vector2(e.pos).angle_to_point(target.pos)

## Turns a freshly made hostile shot of a hacked enemy into a purple ally shot (it never hits the player and keeps its side after
## the hack ends): its own damage as it would hit the ship, plus the player's attack times 해킹 출력.
static func make_ally(s: RefCounted, e: Dictionary, bullet: Dictionary, hostile_scale: float, interval: float = 1.0) -> void:
	s.hostile.erase(bullet)
	bullet.damage = float(bullet.damage) * hostile_scale + ally_hit(s, interval, e)
	bullet.owner = int(e.id)
	s.ally_shots.append(bullet)

## --- Hacked meteors as the player's tools (2026-10-30 user) ---------------------------------------------------------------------
## They no longer face or follow the ship: shooters keep a distance from the nearest unhacked enemy and face it; 돌진 / 연속 돌진 /
## 혜성 stop dead; 증폭 flies to the ship and amplifies it once (AMP_TIME s: attack +30%, max health +30%, speed +15%); 지뢰 flies at
## an enemy and blows up among them; 소환 hatches hacked small meteors that ram enemies. Returns true: the run skips the meteor's own
## movement and attacks.
const AMP_TIME := 10.0
const AMP_ATTACK := 0.30
const AMP_HEALTH := 0.30
const AMP_SPEED := 0.15
const KEEP_RANGE := 220.0
const DASH_KINDS := [4, 5, 20] # 돌진, 연속 돌진, 혜성: they charge the enemies (2026-12-11 user; they stood still before)
const TOOL_KINDS := [4, 5, 9, 10, 15, 16, 17, 18, 19, 20, 21, 22, 23, 25] # their own ally shot is replaced by what they do
const ALLY_DASH_PERIOD := 2.6
const ALLY_DASH_AIM := 0.45
## 연속 돌진 hops on and on like its own chain (2026-12-12 audit: one short hop every 2.6 s never reached a target 400 away): after
## each hop it rests ALLY_CHAIN_REST s, aims ALLY_DASH_AIM s (its own chain warning) and hops again (Claude value).
const ALLY_CHAIN_REST := 0.2
const ALLY_LASER_PERIOD := 2.4
const ALLY_LASER_CHARGE := 0.5
const HATCH_PERIOD := 1.6
## 소형 / 중형 / 대형 (2026-12-12 user: "소중대 운석은 몸통 박치기"): no shot any more; each flies into the nearest unhacked enemy, hits
## it with its body, bounces off and comes again. One ram is worth the plain shot's share of the time between rams (the ally rule
## above), so the small one rams often and lightly, the large one seldom and hard (RAM_PERIOD, Claude values).
const RAM_KINDS := [0, 1, 2]
const RAM_PERIOD := {1: 1.0, 0: 1.4, 2: 2.0}
const RAM_SPEED := 2.4 # times its own speed (at least RAM_MIN_SPEED) on the way in
const RAM_MIN_SPEED := 110.0
const RAM_BACK := 0.7 # share of the way-in speed it bounces back with
const RAM_KNOCK := 140.0 # the push the enemy takes, divided by its mass (MeteorShove.MASSES); its own drift brakes it

static func _move(e: Dictionary, desired: Vector2, dt: float, response: float = 3.0) -> void:
	var decay := exp(-response * dt)
	e.pos += desired * dt + (Vector2(e.velocity) - desired) * (1.0 - decay) / response
	e.velocity = desired + (Vector2(e.velocity) - desired) * decay

## The ship's attack worth of `seconds` of a hacked meteor's fighting, times how strong that meteor is (attack_ratio).
static func ally_hit(s: RefCounted, seconds: float, e: Dictionary = {}) -> float:
	return float(s.attack_damage()) * ALLY_ATTACK_SHARE * (1.0 + power(s)) * seconds * attack_ratio(e)

## 3-2 #22 default (Claude, 2026-12-13, the user's "원래 운석의 공격력에 곱해서"): the meteor's attack against its own kind's
## base attack -- its damage_scale (difficulty, infection), so a stronger meteor hits harder for the ship. The shot-interval
## weighting above keeps rapid and one-shot kinds fair. No meteor given (previews): 1.
static func attack_ratio(e: Dictionary) -> float:
	return maxf(0.0, float(e.get("damage_scale", 1.0)))

## One second's worth plus a hacked meteor's own small base (the mines and rammers scale it).
static func ally_damage(s: RefCounted, e: Dictionary = {}) -> float:
	return ALLY_BASE_DAMAGE * float(s.threat(0.12)) + ally_hit(s, 1.0, e)

static func steer_hacked(s: RefCounted, e: Dictionary, dt: float) -> bool:
	if not is_hacked(e): return false
	var kind := int(e.kind)
	e.warning = 0.0
	e.dash = 0.0
	e.laser = 0.0
	# The shooting kinds' own clock (EnemyCombat.advance runs it by dt after this): the faster share on top.
	if kind in [6, 7, 8] and e.has("attack"): e.attack = float(e.attack) - dt * (attack_rate(s) - 1.0)
	if kind in DASH_KINDS:
		_ally_dash(s, e, dt)
		return true
	var speed: float = maxf(60.0, float(e.get("speed", 60.0)))
	if kind == 10:
		var to_ship: Vector2 = s.player - Vector2(e.pos)
		e.hack_look = s.player
		if not bool(e.get("hack_amp_done", false)):
			_move(e, to_ship.normalized() * speed * 2.2, dt)
			if to_ship.length() < float(e.radius) + 70.0:
				e.hack_amp_done = true
				amplify(s)
				s.effect.emit("enemy_buff", s.player, Vector2.ZERO, 60.0) # the 증폭 flash, on the ship
		else:
			_move(e, (to_ship - to_ship.normalized() * 140.0) * 1.5 if to_ship.length() > 1.0 else Vector2.ZERO, dt)
		return true
	var target := ally_target(s, e.pos, int(e.id))
	if target.is_empty():
		_move(e, Vector2.ZERO, dt)
		return true
	var to: Vector2 = Vector2(target.pos) - Vector2(e.pos)
	var d: float = to.length()
	e.hack_look = target.pos
	if kind in RAM_KINDS and not bool(e.get("hack_rammer", false)):
		_ally_ram(s, e, target, dt)
		return true
	if kind == 16 or bool(e.get("hack_rammer", false)):
		# 지뢰 and the hatched rammers fly at it and spend themselves there.
		_move(e, to.normalized() * speed * (2.4 if kind == 16 else 2.0), dt, 5.0)
		if d < float(target.radius) + float(e.radius) + 6.0:
			if kind == 16:
				var reach: float = s.SpecialEnemies.mine_blast_radius(e)
				var blast := volley(ally_damage(s, e) * 4.0)
				for other: Dictionary in foes_near(s, e, e.pos, reach, 0.5):
					strike(s, blast, other)
				s.effect.emit("hack_blast", e.pos, Vector2.ZERO, reach)
			else:
				s.Effects.hit(s, "hack", target, ally_damage(s, e) * 1.5, true, true, "")
				if target.hp <= 0: target.killed_by_hack = true
				s.effect.emit("hack_burst", e.pos, Vector2.ZERO, float(e.radius))
			s.enemies.erase(e)
		return true
	if kind == 21:
		e.hack_hatch = float(e.get("hack_hatch", 0.4)) - dt * attack_rate(s)
		if float(e.hack_hatch) <= 0.0 and s.has_minion_slot() and not s.BossFlow.fighting(s):
			e.hack_hatch = HATCH_PERIOD
			var child: Dictionary = s.spawn_enemy(Vector2(e.pos) + to.normalized() * float(e.radius), 1)
			if not child.is_empty():
				child.hatchling = true
				child.hack_rammer = true
				child.hacked_left = int(e.hacked_left)
				child.hack_since = s.elapsed
	if kind == 9: _ally_laser(s, e, target, dt)
	match kind:
		15: _ally_lens(s, e, dt)
		17: _ally_prism(s, e, dt)
		18: _ally_pulse(s, e, dt)
		19: _ally_warp(s, e, target, dt)
		22: _ally_snipe(s, e, target, dt)
		23: _ally_plate(s, e, target, dt)
		25: _ally_wave(s, e, dt)
	# Shooters and the rest keep their distance from it, circling a little, and face it.
	var away := -to.normalized() if d > 1.0 else Vector2.UP
	var desired := Vector2.ZERO
	var keep := keep_range(kind)
	if d > keep + 40.0: desired = to.normalized() * speed * 0.8
	elif d < keep - 40.0: desired = away * speed * 0.8
	else: desired = away.orthogonal() * speed * 0.35
	_move(e, desired, dt)
	return true

## A hacked 돌진 / 연속 돌진 / 혜성 (2026-12-11 user): it picks the nearest enemy, faces it for ALLY_DASH_AIM s and charges through it
## at its own dash speed, hitting and throwing every enemy on the way once; then it rests until the next charge (연속 돌진: a short
## rest, then the next hop of its chain).
static func _ally_dash(s: RefCounted, e: Dictionary, dt: float) -> void:
	var stage := String(e.get("hack_dash", ""))
	if stage == "dash":
		e.dash = 1.0
		var old: Vector2 = e.pos
		e.pos = Vector2(e.pos) + Vector2(e.velocity) * dt
		var charge: Dictionary = e.hack_dash_volley
		var struck: Array = []
		for other: Dictionary in s.enemies:
			if other == e or other.hp <= 0 or is_hacked(other) or charge.ids.has(int(other.id)) or bool(other.get("untargetable", false)): continue
			if Geometry2D.get_closest_point_to_segment(other.pos, old, e.pos).distance_to(other.pos) < float(other.radius) + float(e.radius): struck.append(other)
		struck.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return old.distance_squared_to(a.pos) < old.distance_squared_to(b.pos))
		for other: Dictionary in struck: strike(s, charge, other)
		# Only what it touches is thrown: a wider push threw the target out ahead of a short 연속 돌진 hop before it was hit.
		s.SpecialEnemies.MeteorShove.shove(s, e.pos, float(e.radius) + 4.0, 900.0, e, false)
		e.hack_dash_left = float(e.hack_dash_left) - dt
		if float(e.hack_dash_left) <= 0.0 or not s.field.grow(-float(e.radius)).has_point(e.pos):
			e.pos = Vector2(e.pos).clamp(s.field.position + Vector2(e.radius, e.radius), s.field.end - Vector2(e.radius, e.radius))
			e.hack_dash = ""
			e.hack_dash_t = ALLY_CHAIN_REST if int(e.kind) == 5 else ALLY_DASH_PERIOD
			e.velocity = Vector2.ZERO
			e.dash = 0.0
		return
	_move(e, Vector2.ZERO, dt, 6.0)
	if stage == "aim":
		e.hack_look = e.hack_dash_at
		e.hack_dash_t = float(e.hack_dash_t) - dt
		if float(e.hack_dash_t) <= 0.0:
			var speed: float = s.SpecialEnemies.dash_speed(e) if int(e.kind) in [4, 5] else 1100.0
			var time: float = s.SpecialEnemies.dash_duration(e) if int(e.kind) in [4, 5] else 0.55
			e.velocity = Vector2(e.pos).direction_to(e.hack_dash_at) * speed
			e.hack_dash_left = time * 1.4 # a little further than its own dash, so it goes through the target
			var rest: float = ALLY_CHAIN_REST + ALLY_DASH_AIM if int(e.kind) == 5 else ALLY_DASH_PERIOD
			e.hack_dash_volley = volley(ally_hit(s, rest, e) * 1.5)
			e.hack_dash = "dash"
			s.event.emit("enemy_dash")
		return
	e.hack_dash_t = float(e.get("hack_dash_t", 0.6)) - dt * attack_rate(s)
	var target := ally_target(s, e.pos, int(e.id))
	if target.is_empty(): return
	e.hack_look = target.pos
	if float(e.hack_dash_t) <= 0.0:
		e.hack_dash = "aim"
		e.hack_dash_at = Vector2(target.pos)
		e.hack_dash_t = ALLY_DASH_AIM

## What one ram of a hacked rock is worth: the plain shot's base and share, for the time between its rams.
static func ram_damage(s: RefCounted, e: Dictionary) -> float:
	var period: float = float(RAM_PERIOD.get(int(e.kind), 1.4))
	return ALLY_BASE_DAMAGE * float(s.threat(0.12)) * period / ALLY_ATTACK_PERIOD + ally_hit(s, period, e)

## A hacked 소형 / 중형 / 대형: it charges the target with its body; on contact it hits it once (ram_damage), throws it a little
## (not a boss, the treasure or a cutter; a small push its own drift brakes, so it is not thrown out of reach) and bounces back,
## then rests until its next ram.
static func _ally_ram(s: RefCounted, e: Dictionary, target: Dictionary, dt: float) -> void:
	var to: Vector2 = Vector2(target.pos) - Vector2(e.pos)
	var d: float = to.length()
	var heading: Vector2 = to / d if d > 0.5 else Vector2.UP
	var speed: float = maxf(RAM_MIN_SPEED, float(e.get("speed", 60.0))) * RAM_SPEED
	e.hack_look = target.pos
	e.hack_ram_t = float(e.get("hack_ram_t", 0.3)) - dt * attack_rate(s)
	if float(e.hack_ram_t) > 0.0:
		# Resting after a ram: it drifts back out to a short distance and waits there.
		var rest := Vector2.ZERO
		if d < float(target.radius) + float(e.radius) + 70.0: rest = -heading * speed * 0.25
		_move(e, rest, dt, 2.0)
		return
	_move(e, heading * speed, dt, 5.0)
	if d > float(target.radius) + float(e.radius) + 6.0: return
	s.Effects.hit(s, "hack", target, ram_damage(s, e), true, true, "")
	if target.hp <= 0: target.killed_by_hack = true
	s.effect.emit("hack_burst", Vector2(e.pos) + heading * float(e.radius), Vector2.ZERO, float(e.radius) * 0.8)
	if int(target.kind) not in BOSS_KINDS and not bool(target.get("boss_summoned", false)):
		var mass: float = float(s.SpecialEnemies.MeteorShove.MASSES.get(int(target.kind), 1.2))
		var own: float = float(s.SpecialEnemies.MeteorShove.MASSES.get(int(e.kind), 1.0))
		target.velocity = Vector2(target.get("velocity", Vector2.ZERO)) + heading * RAM_KNOCK * clampf(own / mass, 0.5, 1.5)
	e.velocity = -heading * speed * RAM_BACK
	e.hack_ram_t = float(RAM_PERIOD.get(int(e.kind), 1.4))
	e.hack_rams = int(e.get("hack_rams", 0)) + 1

## A hacked 레이저 (2026-12-11 user): it charges ALLY_LASER_CHARGE s at the nearest enemy (a thin violet line), then fires a violet
## beam to the edge of the field that hits every enemy on it once.
static func _ally_laser(s: RefCounted, e: Dictionary, target: Dictionary, dt: float) -> void:
	e.hack_laser_t = float(e.get("hack_laser_t", 1.0)) - dt * attack_rate(s)
	if e.has("hack_laser_aim"):
		e.hack_look = e.hack_laser_aim
		if float(e.hack_laser_t) > 0.0: return
		var from: Vector2 = e.pos
		var direction: Vector2 = from.direction_to(e.hack_laser_aim)
		var length: float = float(s.Synergy.ray_exit(Rect2(s.field), from, direction)[0])
		var to: Vector2 = from + direction * length
		var beam := volley(ally_hit(s, ALLY_LASER_PERIOD, e))
		var struck: Array = []
		for other: Dictionary in s.enemies:
			if other == e or other.hp <= 0 or is_hacked(other) or bool(other.get("untargetable", false)): continue
			if Geometry2D.get_closest_point_to_segment(other.pos, from, to).distance_to(other.pos) < float(other.radius) + 10.0: struck.append(other)
		struck.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a.pos) < from.distance_squared_to(b.pos))
		for other: Dictionary in struck: strike(s, beam, other)
		s.beams.append({"from": from, "to": to, "life": 0.25, "max": 0.25, "colour": Color(0.70, 0.35, 1.0), "plain": true})
		e.erase("hack_laser_aim")
		e.hack_laser_t = ALLY_LASER_PERIOD - ALLY_LASER_CHARGE
		s.event.emit("enemy_laser")
		return
	if float(e.hack_laser_t) <= 0.0 and not target.is_empty():
		e.hack_laser_aim = Vector2(target.pos)
		e.hack_laser_t = ALLY_LASER_CHARGE

## --- Their own attacks while hacked (P1-10, MASTER_PLAN_V2 HACK-OWN-ATTACK) ------------------------------------------------------
## The last seven kinds no longer fire the plain purple shot: each turns its own attack on the unhacked enemies and never on the
## ship. What one attack is worth follows the rule above (ally_hit of the time between its attacks). An attack that reaches many
## enemies at once (a beam, a ring, a pulse, a charge, a volley) is one VOLLEY: the first enemy it hits takes the whole share, every
## further enemy AREA_EXTRA of it, each enemy once (Claude value, P1-10: an area attack gains, but not as many times as it reaches).
const AREA_EXTRA := 0.25
const LENS_PULSE := 1.0 # 블랙홀: pulls the enemies round it in and crushes them once a second
const LENS_PULL := 120.0
const LENS_PULL_CORE := 180.0
const PRISM_PERIOD := 4.0 # 프리즘: two violet hexagon rings that cut every unhacked enemy they pass
const PRISM_TIERS := 2
const PULSE_PERIOD := 3.4 # 성운 포격: its pulse and a ring of 12 shots, one volley
const PULSE_SHOTS := 12
const WARP_PERIOD := 3.0 # 차원 이동: leaps beside the nearest enemy and fires a ring of 10 there
const WARP_SHOTS := 10
const WARP_SHOT_SPEED := 300.0
const SNIPE_PERIOD := 2.52 # 저격: aims at the nearest enemy, locks, then one fast shot (its own 2.52 s cycle)
const SNIPE_AIM := 0.805
const SNIPE_LOCK := 0.10
const PLATE_PERIOD := 2.0 # 방패: throws one of its plates at the nearest enemy every 2 s; it shields its own side only
const PLATE_SPEED := 420.0
const WAVE_PERIOD := 4.0 # 충격파: a violet ring out to 275 that hits every unhacked enemy it passes once

static func volley(budget: float) -> Dictionary:
	return {"budget": budget, "hits": 0, "ids": {}}

## The share of `v` the next enemy it reaches takes (0 when that enemy was already hit by it).
static func volley_hit(v: Dictionary, enemy: Dictionary) -> float:
	if v.ids.has(int(enemy.id)): return 0.0
	v.ids[int(enemy.id)] = true
	var amount: float = float(v.budget) * (1.0 if int(v.hits) == 0 else AREA_EXTRA)
	v.hits = int(v.hits) + 1
	return amount

static func strike(s: RefCounted, v: Dictionary, enemy: Dictionary) -> void:
	var amount := volley_hit(v, enemy)
	if amount > 0.0:
		s.Effects.hit(s, "hack", enemy, amount, true, true, "")
		if enemy.hp <= 0: enemy.killed_by_hack = true

## Living, unhacked, targetable enemies (not `e`) whose body comes within `reach` of `at` (body counted by `body_share` of its
## radius), nearest first.
static func foes_near(s: RefCounted, e: Dictionary, at: Vector2, reach: float, body_share: float = 1.0) -> Array:
	var found: Array = []
	for other: Dictionary in s.enemies:
		if other == e or other.hp <= 0 or is_hacked(other) or bool(other.get("untargetable", false)): continue
		if at.distance_to(other.pos) < reach + float(other.radius) * body_share: found.append(other)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return at.distance_squared_to(a.pos) < at.distance_squared_to(b.pos))
	return found

## How far a hacked meteor stays from its target (P1-10): the area kinds close in to where their attack reaches, the 저격 hangs back.
static func keep_range(kind: int) -> float:
	match kind:
		15: return 110.0 # 블랙홀: pull reach 200
		17: return 90.0 # 프리즘: the rings spread ~130-200
		18: return 110.0 # 성운 포격: pulse 190
		25: return 160.0 # 충격파: ring 275
		22: return 380.0 # 저격
	return KEEP_RANGE

static func _clock(s: RefCounted, e: Dictionary, key: String, first: float, dt: float) -> float:
	e[key] = float(e.get(key, first)) - dt * attack_rate(s)
	return float(e[key])

static func _ally_ring(s: RefCounted, e: Dictionary, count: int, speed: float, v: Dictionary, style: String, turn: float = NAN) -> void:
	if is_nan(turn): turn = float(e.get("rotation", 0.0))
	for i in count:
		if s.ally_shots.size() >= 240: break
		var heading := Vector2.from_angle(turn + float(i) * TAU / float(count))
		s.ally_shots.append({"pos": Vector2(e.pos) + heading * float(e.radius), "velocity": heading * speed, "damage": 0.0, "volley": v,
			"radius": 6.0, "source": int(e.kind), "owner": int(e.id), "age": 0.0, "style": style})

## 블랙홀: the enemies within its reach drift in (faster near the middle; not bosses, the treasure or the cutters) and once a second
## all of them take one volley. It no longer pulls the ship or swallows experience while hacked (SpecialEnemies.step_support).
static func _ally_lens(s: RefCounted, e: Dictionary, dt: float) -> void:
	var reach: float = s.SpecialEnemies.LENS_RADIUS * float(e.radius) / maxf(1.0, float(e.get("lens_base_radius", e.radius)))
	var near := foes_near(s, e, e.pos, reach, 0.0)
	for other: Dictionary in near:
		if int(other.kind) in s.BossFlow.KINDS or int(other.kind) in [24, 26]: continue
		var offset: Vector2 = Vector2(e.pos) - Vector2(other.pos)
		var gap: float = offset.length()
		if gap <= float(e.radius) + float(other.radius): continue
		other.pos = Vector2(other.pos) + offset / gap * (LENS_PULL + LENS_PULL_CORE * (1.0 - gap / reach)) * dt
	e.feeding = minf(1.0, float(e.get("feeding", 0.0)) + dt * 1.2) if not near.is_empty() else maxf(0.0, float(e.get("feeding", 0.0)) - dt * 0.6)
	if _clock(s, e, "hack_lens_t", LENS_PULSE, dt) > 0.0: return
	e.hack_lens_t = LENS_PULSE
	if near.is_empty(): return
	var crush := volley(ally_hit(s, LENS_PULSE, e))
	for other: Dictionary in near: strike(s, crush, other)
	s.event.emit("gravity_pull")

## 프리즘: PRISM_TIERS violet rings (SpecialEnemies.emit_prism with ally edges) every PRISM_PERIOD s, one volley per cast.
static func _ally_prism(s: RefCounted, e: Dictionary, dt: float) -> void:
	e.prism_age = float(e.get("prism_age", 0.0)) + dt # the rings turn with it
	if _clock(s, e, "hack_prism_t", 0.5, dt) > 0.0: return
	e.hack_prism_t = PRISM_PERIOD
	s.SpecialEnemies.emit_prism(s, e, volley(ally_hit(s, PRISM_PERIOD, e)))

## 성운 포격: its pulse (PULSE_RADIUS) and a ring of PULSE_SHOTS shots, all one volley.
static func _ally_pulse(s: RefCounted, e: Dictionary, dt: float) -> void:
	e.rotation = float(e.get("rotation", 0.0)) + dt * 0.45
	if _clock(s, e, "hack_pulse_t", 1.0, dt) > 0.0: return
	e.hack_pulse_t = PULSE_PERIOD
	var burst := volley(ally_hit(s, PULSE_PERIOD, e))
	for other: Dictionary in foes_near(s, e, e.pos, s.SpecialEnemies.PULSE_RADIUS): strike(s, burst, other)
	s.effect.emit("hack_blast", e.pos, Vector2.ZERO, s.SpecialEnemies.PULSE_RADIUS)
	_ally_ring(s, e, PULSE_SHOTS, ALLY_ATTACK_SPEED, burst, "pulse")
	s.event.emit("enemy_shoot")

## 차원 이동: leaps to a spot 150 from the nearest enemy and fires a ring of WARP_SHOTS there, one shot straight at it, one volley.
## (Its hostile leap throws the meteors round it aside; the hacked one does not, or it would throw its targets out of its ring.)
static func _ally_warp(s: RefCounted, e: Dictionary, target: Dictionary, dt: float) -> void:
	if _clock(s, e, "hack_warp_t", 1.0, dt) > 0.0 or target.is_empty(): return
	e.hack_warp_t = WARP_PERIOD
	var age := float(e.get("age", 0.0))
	var field: Rect2 = s.field
	var land: Vector2 = (Vector2(target.pos) + Vector2(cos(age), -sin(age)) * 150.0).clamp(field.position + Vector2(35, 35), field.end - Vector2(35, 35))
	s.effect.emit("temporal_depart", e.pos, land, 45)
	e.pos = land
	e.velocity = Vector2.ZERO
	s.effect.emit("temporal_arrive", e.pos, Vector2.ZERO, 75)
	e.hack_look = Vector2(target.pos)
	_ally_ring(s, e, WARP_SHOTS, WARP_SHOT_SPEED, volley(ally_hit(s, WARP_PERIOD, e)), "warp", Vector2(e.pos).angle_to_point(target.pos))
	s.event.emit("teleport")

## 저격: follows the nearest enemy with its aim, locks SNIPE_LOCK s before the shot, then one fast shot (single target).
static func _ally_snipe(s: RefCounted, e: Dictionary, target: Dictionary, dt: float) -> void:
	var left := _clock(s, e, "hack_snipe_t", SNIPE_PERIOD, dt)
	if left > SNIPE_AIM: return
	if left > SNIPE_LOCK and not target.is_empty(): e.hack_snipe_aim = Vector2(target.pos)
	if e.has("hack_snipe_aim"): e.hack_look = e.hack_snipe_aim
	if left > 0.0: return
	e.hack_snipe_t = SNIPE_PERIOD
	if not e.has("hack_snipe_aim"): return
	var aim: Vector2 = e.hack_snipe_aim
	e.erase("hack_snipe_aim")
	var speed: float = s.SpecialEnemies.SNIPER_BASE_SPEED * (1.0 + minf(1.0, float(s.elapsed) / 600.0)) * 0.30
	var from: Vector2 = s.SpecialEnemies.Muzzle.origin(22, e.pos, float(e.radius), aim)
	s.ally_shots.append({"pos": from, "velocity": from.direction_to(aim) * speed, "damage": ally_hit(s, SNIPE_PERIOD, e), "radius": 4.0,
		"source": 22, "owner": int(e.id), "age": 0.0, "style": "snipe"})
	s.event.emit("sniper")

## 방패: throws one plate at the nearest enemy every PLATE_PERIOD s (single target); its shield goes to its own side
## (SpecialEnemies.step_support).
static func _ally_plate(s: RefCounted, e: Dictionary, target: Dictionary, dt: float) -> void:
	if _clock(s, e, "hack_plate_t", 0.6, dt) > 0.0 or target.is_empty(): return
	e.hack_plate_t = PLATE_PERIOD
	var heading: Vector2 = Vector2(e.pos).direction_to(target.pos)
	s.ally_shots.append({"pos": Vector2(e.pos) + heading * float(e.radius), "velocity": heading * PLATE_SPEED, "damage": ally_hit(s, PLATE_PERIOD, e),
		"radius": 9.0, "source": 23, "owner": int(e.id), "age": 0.0, "style": "plate"})
	s.event.emit("enemy_single_shot")

## 충격파: a violet ring out to WAVE_RADIUS every WAVE_PERIOD s; each unhacked enemy it passes is hit once (SpecialEnemies.step_waves).
static func _ally_wave(s: RefCounted, e: Dictionary, dt: float) -> void:
	if _clock(s, e, "hack_wave_t", 1.0, dt) > 0.0: return
	e.hack_wave_t = WAVE_PERIOD
	if s.waves.size() >= 24: return
	s.waves.append({"pos": Vector2(e.pos), "radius": float(e.radius), "limit": s.SpecialEnemies.WAVE_RADIUS, "hit": false, "damage": 0.0,
		"ally": true, "volley": volley(ally_hit(s, WAVE_PERIOD, e)), "owner": int(e.id)})
	s.event.emit("wave")

## 스펙터's 백도어 (P1-11, using P1-10): a hacked meteor that dies fires its own attack once more, at once (no aim or charge time).
## Returns false for a kind with no own attack here (the caller fires its plain shots instead). Rings that live with their owner
## (프리즘) and its pull (블랙홀) cannot outlast it, so those two give their last cast as one volley on the enemies in reach.
static func final_attack(s: RefCounted, e: Dictionary) -> bool:
	var kind := int(e.kind)
	var target := ally_target(s, e.pos, int(e.id))
	match kind:
		15:
			var reach: float = s.SpecialEnemies.LENS_RADIUS * float(e.radius) / maxf(1.0, float(e.get("lens_base_radius", e.radius)))
			var crush := volley(ally_hit(s, LENS_PULSE, e))
			for other: Dictionary in foes_near(s, e, e.pos, reach, 0.0): strike(s, crush, other)
			s.effect.emit("hack_blast", e.pos, Vector2.ZERO, reach)
		17:
			var cut := volley(ally_hit(s, PRISM_PERIOD, e))
			for other: Dictionary in foes_near(s, e, e.pos, s.SpecialEnemies.PRISM_RANGE * 0.4): strike(s, cut, other)
			s.effect.emit("hack_blast", e.pos, Vector2.ZERO, s.SpecialEnemies.PRISM_RANGE * 0.4)
		18:
			var burst := volley(ally_hit(s, PULSE_PERIOD, e))
			for other: Dictionary in foes_near(s, e, e.pos, s.SpecialEnemies.PULSE_RADIUS): strike(s, burst, other)
			s.effect.emit("hack_blast", e.pos, Vector2.ZERO, s.SpecialEnemies.PULSE_RADIUS)
			_ally_ring(s, e, PULSE_SHOTS, ALLY_ATTACK_SPEED, burst, "pulse")
		19:
			var turn: float = Vector2(e.pos).angle_to_point(target.pos) if not target.is_empty() else NAN
			_ally_ring(s, e, WARP_SHOTS, WARP_SHOT_SPEED, volley(ally_hit(s, WARP_PERIOD, e)), "warp", turn)
		22:
			if target.is_empty(): return true
			var speed: float = s.SpecialEnemies.SNIPER_BASE_SPEED * (1.0 + minf(1.0, float(s.elapsed) / 600.0)) * 0.30
			s.ally_shots.append({"pos": Vector2(e.pos), "velocity": Vector2(e.pos).direction_to(target.pos) * speed, "damage": ally_hit(s, SNIPE_PERIOD, e),
				"radius": 4.0, "source": 22, "owner": int(e.id), "age": 1.0, "style": "snipe"})
		23:
			if target.is_empty(): return true
			var heading: Vector2 = Vector2(e.pos).direction_to(target.pos)
			s.ally_shots.append({"pos": Vector2(e.pos), "velocity": heading * PLATE_SPEED, "damage": ally_hit(s, PLATE_PERIOD, e), "radius": 9.0,
				"source": 23, "owner": int(e.id), "age": 1.0, "style": "plate"})
		25:
			if s.waves.size() < 24:
				s.waves.append({"pos": Vector2(e.pos), "radius": float(e.radius), "limit": s.SpecialEnemies.WAVE_RADIUS, "hit": false, "damage": 0.0,
					"ally": true, "volley": volley(ally_hit(s, WAVE_PERIOD, e)), "owner": int(e.id)})
		9:
			if target.is_empty(): return true
			var from: Vector2 = e.pos
			var direction: Vector2 = from.direction_to(target.pos)
			var to: Vector2 = from + direction * float(s.Synergy.ray_exit(Rect2(s.field), from, direction)[0])
			var beam := volley(ally_hit(s, ALLY_LASER_PERIOD, e))
			var struck: Array = []
			for other: Dictionary in s.enemies:
				if other == e or other.hp <= 0 or is_hacked(other) or bool(other.get("untargetable", false)): continue
				if Geometry2D.get_closest_point_to_segment(other.pos, from, to).distance_to(other.pos) < float(other.radius) + 10.0: struck.append(other)
			struck.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a.pos) < from.distance_squared_to(b.pos))
			for other: Dictionary in struck: strike(s, beam, other)
			s.beams.append({"from": from, "to": to, "life": 0.25, "max": 0.25, "colour": Color(0.70, 0.35, 1.0), "plain": true})
		_:
			return false
	return true

## 증폭 on the ship: the meteor's own boost (health +30%, speed +15%) plus attack +30%, for AMP_TIME s; a second one refreshes it.
static func amplify(s: RefCounted) -> void:
	if float(s.hack_amp_until) <= float(s.elapsed):
		s.hack_amp_health = float(s.max_hp) * AMP_HEALTH
		s.max_hp = float(s.max_hp) + float(s.hack_amp_health)
		s.hp = float(s.hp) + float(s.hack_amp_health)
	s.hack_amp_until = float(s.elapsed) + AMP_TIME

static func step_amplify(s: RefCounted) -> void:
	if float(s.hack_amp_health) <= 0.0 or float(s.hack_amp_until) > float(s.elapsed): return
	s.max_hp = maxf(1.0, float(s.max_hp) - float(s.hack_amp_health))
	s.hp = minf(float(s.hp), float(s.max_hp))
	s.hack_amp_health = 0.0

static func amp_on(s: RefCounted) -> bool:
	return float(s.hack_amp_until) > float(s.elapsed)

## The plain purple ally shot at the nearest unhacked enemy, for a hacked kind with no own attack (every kind in play has one now:
## the shooters fire their own shots, the rocks ram, the rest are TOOL_KINDS); kept as the fallback.
static func step_ally_attack(s: RefCounted, e: Dictionary, dt: float) -> void:
	if not is_hacked(e) or int(e.kind) in [6, 7, 8] or int(e.kind) in TOOL_KINDS or int(e.kind) in RAM_KINDS or bool(e.get("hack_rammer", false)) or dt <= 0.0: return
	e.hack_ally_attack = float(e.get("hack_ally_attack", 0.0)) - dt * attack_rate(s)
	if float(e.hack_ally_attack) > 0.0: return
	var target := ally_target(s, e.pos, int(e.id))
	if target.is_empty():
		e.hack_ally_attack = 0.2
		return
	var angle: float = Vector2(e.pos).angle_to_point(target.pos)
	var damage: float = ALLY_BASE_DAMAGE * float(s.threat(0.12)) + ally_hit(s, ALLY_ATTACK_PERIOD, e)
	s.ally_shots.append({"pos": Vector2(e.pos) + Vector2.from_angle(angle) * float(e.radius),
		"velocity": Vector2.from_angle(angle) * ALLY_ATTACK_SPEED, "damage": damage,
		"radius": 6.0, "source": int(e.kind), "owner": int(e.id), "age": 0.0})
	e.hack_ally_attack = ALLY_ATTACK_PERIOD
	s.event.emit("enemy_single_shot")

## Ally shots fly on and hit any enemy they touch (a hacked one too: friendly fire is real, section 10.2), never the player.
static func step_ally_shots(s: RefCounted, dt: float) -> void:
	for bullet: Dictionary in s.ally_shots.duplicate():
		var previous: Vector2 = bullet.pos
		bullet.pos = Vector2(bullet.pos) + Vector2(bullet.velocity) * dt
		bullet.age = float(bullet.get("age", 0.0)) + dt
		if float(bullet.age) > 6.0 or not s.field.grow(40.0).has_point(bullet.pos):
			s.ally_shots.erase(bullet)
			continue
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or (int(enemy.id) == int(bullet.get("owner", -1)) and float(bullet.age) < 1.0): continue
			# Swept (P1-10): a hacked 저격's shot crosses ~70 px a frame.
			if Geometry2D.get_closest_point_to_segment(enemy.pos, previous, bullet.pos).distance_to(enemy.pos) < float(enemy.radius) + float(bullet.get("radius", 5.0)):
				if bullet.has("volley"):
					# One shot of a hacked meteor's volley (P1-10): an enemy this volley already hit lets it fly on; like every ally shot it
					# hits a hacked meteor it touches too (section 10.2).
					if (bullet.volley as Dictionary).ids.has(int(enemy.id)): continue
					strike(s, bullet.volley, enemy)
				else:
					s.Effects.hit(s, "hack", enemy, float(bullet.damage), true, true, "")
					if enemy.hp <= 0: enemy.killed_by_hack = true
				s.ally_shots.erase(bullet)
				break

## 플레어 has no trigger pulls: its stream counts one basic attack every `period` seconds while it burns.
static func step_flame_clock(s: RefCounted, dt: float, period: float) -> void:
	if not s.flame_on: return
	s.hack_flame_clock = float(s.hack_flame_clock) + dt
	if float(s.hack_flame_clock) >= period:
		s.hack_flame_clock = 0.0
		var target: Dictionary = {}
		for enemy: Dictionary in s.enemies:
			if int(enemy.id) == int(s.target_id) and enemy.hp > 0: target = enemy
		on_attack(s, target)
