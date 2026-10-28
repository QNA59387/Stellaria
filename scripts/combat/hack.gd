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
const POWER := [0.30, 0.50, 0.75] # the extra damage share by 해킹 출력 stage (final values, not added up)
const SHOT_SPEED := 620.0
const BOUNCES := 3
const HIT_SHARE := 0.25
const BOUNCE_REACH := 420.0
const BLAST_RADIUS := 160.0
const BOSS_KINDS := [13, 14, 24, 26] # bosses, the treasure meteor and the cutters

const CARDS := [
	{"id": "hack_core", "name": "해킹 회로", "tier": 4, "effect": "hack", "value": 1.0, "cap": 1,
		"description": "공격 5회마다 해킹탄 발사\n맞은 운석이 공격 5회 동안 아군이 됨", "note": "보스 제외 · 동시 1명"},
	{"id": "hack_time", "name": "장기 점거", "tier": 4, "effect": "hack_time", "value": 2.0, "cap": 2, "description": "해킹 지속 공격 +2회"},
	{"id": "hack_need", "name": "고속 침투", "tier": 4, "effect": "hack_need", "value": 1.0, "cap": 3, "description": "해킹탄에 필요한 공격 -1회", "note": "최소 2회"},
	{"id": "hack_power", "name": "출력 탈취", "tier": 4, "effect": "hack_power", "value": 1.0, "cap": 2,
		"description": "해킹된 적의 추가 피해 강화\n공격력의 30% → 50% → 75%"},
	{"id": "hack_max", "name": "다중 접속", "tier": 5, "effect": "hack_max", "value": 1.0, "cap": 1, "description": "동시 해킹 +1명"},
	{"id": "hack_bounce", "name": "연쇄 침투", "tier": 6, "effect": "hack_bounce", "value": 1.0, "cap": 1,
		"description": "해킹탄이 최대 3번 튕기며\n맞은 적을 모두 해킹", "note": "동시 해킹 한도를 넘을 수 있음"},
	{"id": "hack_blast", "name": "논리 폭탄", "tier": 6, "effect": "hack_blast", "value": 1.0, "cap": 1,
		"description": "해킹탄이 터지며\n주위 적을 모두 해킹", "note": "동시 해킹 한도를 넘을 수 있음"},
]

static func allowed(stats: Dictionary, card: Dictionary) -> bool:
	if not String(card.get("id", "")).begins_with("hack_"): return true
	if String(card.effect) == "hack": return float(stats.get("hack", 0.0)) <= 0.0
	return float(stats.get("hack", 0.0)) > 0.0

static func is_hacked(enemy: Dictionary) -> bool:
	return int(enemy.get("hacked_left", 0)) > 0

static func hackable(enemy: Dictionary) -> bool:
	return enemy.hp > 0 and int(enemy.kind) not in BOSS_KINDS and not bool(enemy.get("heal_crystal", false)) and not bool(enemy.get("untargetable", false))

static func need(s: RefCounted) -> int:
	return maxi(2, HACK_EVERY - int(s.stat("hack_need")))

static func limit(s: RefCounted) -> int:
	return 1 + int(s.stat("hack_max"))

static func length(s: RefCounted) -> int:
	return HACK_LENGTH + int(s.stat("hack_time"))

static func power(s: RefCounted) -> float:
	return POWER[clampi(int(s.stat("hack_power")), 0, POWER.size() - 1)]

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

## Moves the hack shots: the first enemy touched is hacked (a boss only stops it); 연쇄 침투 bounces on to the nearest unhit
## unhacked enemy within reach, 논리 폭탄 hacks everything around each hit. Finite: each enemy is hit once per shot.
static func step(s: RefCounted, dt: float) -> void:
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

## Section 10.1: an automatic attack whose nearest choice is hacked takes an unhacked enemy within the hidden radius of it instead.
static func prefer(s: RefCounted, chosen: Dictionary) -> Dictionary:
	if chosen.is_empty() or not is_hacked(chosen): return chosen
	var other := nearest_unhacked(s, chosen.pos, int(chosen.id), HACKED_ALLY_AVOID_RADIUS)
	return chosen if other.is_empty() else other

## A hacked shooter's shot: aimed at the nearest unhacked enemy; none on the field means it waits (section 10.3). Returns the angle,
## or NAN to hold fire.
static func ally_angle(s: RefCounted, e: Dictionary) -> float:
	var target := nearest_unhacked(s, e.pos, int(e.id))
	if target.is_empty(): return NAN
	return Vector2(e.pos).angle_to_point(target.pos)

## Turns a freshly made hostile shot of a hacked enemy into a purple ally shot (it never hits the player and keeps its side after
## the hack ends): its own damage as it would hit the ship, plus the player's attack times 해킹 출력.
static func make_ally(s: RefCounted, e: Dictionary, bullet: Dictionary, hostile_scale: float) -> void:
	s.hostile.erase(bullet)
	bullet.damage = float(bullet.damage) * hostile_scale + s.attack_damage() * power(s)
	bullet.owner = int(e.id)
	s.ally_shots.append(bullet)

## Ally shots fly on and hit any enemy they touch (a hacked one too: friendly fire is real, section 10.2), never the player.
static func step_ally_shots(s: RefCounted, dt: float) -> void:
	for bullet: Dictionary in s.ally_shots.duplicate():
		bullet.pos = Vector2(bullet.pos) + Vector2(bullet.velocity) * dt
		bullet.age = float(bullet.get("age", 0.0)) + dt
		if float(bullet.age) > 6.0 or not s.field.grow(40.0).has_point(bullet.pos):
			s.ally_shots.erase(bullet)
			continue
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0 or (int(enemy.id) == int(bullet.get("owner", -1)) and float(bullet.age) < 1.0): continue
			if Vector2(bullet.pos).distance_to(enemy.pos) < float(enemy.radius) + float(bullet.get("radius", 5.0)):
				s.Effects.hit(s, "hack", enemy, float(bullet.damage), true, true, "")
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
