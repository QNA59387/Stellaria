extends RefCounted
## 균열 (rifts) and 구역 (zones), MASTER_PLAN_V2 P6-02..05 [RIFT-SYSTEM, RIFT-*, ZONE-TRANSITION].
## The numbers are the D4 packet (docs/ai/RIFTS_ZONES_D4_20261213.md, Claude 2026-12-13; all playtest candidates).
## Static helpers over a RunState `s`. One rift at a time, from 30 s after the mid boss falls, one every 60-90 s while no boss
## fights; the zones cycle every 4 minutes. RunState keeps the state (rift, rift_next, rift_log, rift_rewards, rift_rocks,
## zone_index, zone_next, zone_changed_at) and calls step() once a tick, before the spawning.

const FIRST_DELAY := 30.0
const GAP_MIN := 60.0
const GAP_MAX := 90.0

## The rift table. `line` is the banner's second line.
const TABLE := {
	"infected_surge": {"name": "감염 급증", "time": 25.0, "colour": Color(0.72, 0.30, 1.0), "line": "감염 운석이 더 자주 나타납니다"},
	"rush": {"name": "운석 러쉬", "time": 20.0, "colour": Color(1.0, 0.55, 0.25), "line": "운석이 더 많이, 더 빠르게 몰려옵니다"},
	"time_accel": {"name": "시간 가속", "time": 20.0, "colour": Color(0.35, 0.90, 1.0), "line": "운석이 빨라지는 대신 경험치·점수 2배"},
	"shower": {"name": "유성우", "time": 18.0, "colour": Color(1.0, 0.72, 0.35), "line": "경고 원 안에 돌이 떨어집니다"},
	"collapse": {"name": "차원 붕괴", "time": 20.0, "colour": Color(0.95, 0.30, 0.55), "line": "전장이 좁아집니다 · 바깥은 피해 지대"},
	"elite": {"name": "엘리트 침공", "time": 45.0, "colour": Color(1.0, 0.82, 0.30), "line": "정예 운석을 모두 처치하면 엘리트 상자"},
	"bounty": {"name": "현상금", "time": 20.0, "colour": Color(1.0, 0.88, 0.42), "line": "표시된 운석을 처치하면 코인 보너스"},
}
const ORDER := ["infected_surge", "rush", "time_accel", "shower", "collapse", "elite", "bounty"]
## In the plan's earlier drafts, never in the table (RIFT-DROPPED; tests/rift_test.gd fixes it).
const DROPPED := ["dark_zone", "gravity_storm"]

# 감염 급증
const SURGE_CHANCE := 0.12 # per ordinary spawn; x2 once the final boss is down
# 운석 러쉬
const RUSH_GAP := 0.55
const RUSH_EXTRA_CAP := 5
const RUSH_SPEED := 1.25
# 시간 가속
const ACCEL_TIME := 1.3
const ACCEL_REWARD := 2.0
# 유성우
const SHOWER_EVERY := 0.6
const SHOWER_WARN := 1.2
const SHOWER_RADIUS := 70.0
const SHOWER_NEAR_SHIP := 0.3
const SHOWER_NEAR_RANGE := 120.0
const SHOWER_SHIP := 0.08 # of the ship's max health
const SHOWER_METEOR := 0.15 # of the meteor's max health
const SHOWER_BOOM := 0.35 # how long the impact ring stays drawn
# 차원 붕괴
const COLLAPSE_SHRINK := 0.4 # the sides lose 40%
const COLLAPSE_EASE := 2.0
const COLLAPSE_EVERY := 0.5
const COLLAPSE_HURT := 0.04 # of the ship's max health, every COLLAPSE_EVERY outside
# 엘리트 침공
const ELITE_COUNT := {"easy": 3, "normal": 3, "hard": 4, "nightmare": 5, "impossible": 6}
const ELITE_HEALTH := 4.0
const ELITE_SIZE := 1.3
const ELITE_AFFIXES := ["shield", "haste", "leech"]
const ELITE_NAMES := {"shield": "보호막", "haste": "가속", "leech": "흡혈"}
const ELITE_PLATES := 3
const ELITE_PLATE_EVERY := 2.0
const ELITE_HASTE_SPEED := 1.5
const ELITE_HASTE_TIME := 1.25
const ELITE_LEECH := 0.15 # of its max health, on a body hit on the ship
# 현상금
const BOUNTY_COINS := 150.0 # x Difficulty "reward"

## Zones (P6-05): every ZONE_TIME seconds (counted while no boss fights) the next one; `weights` multiply EnemyCombat.roll_kind's
## weights for kinds already unlocked at that time; `tint` washes the background.
const ZONE_TIME := 240.0
const ZONE_FADE := 3.0
const ZONES := [
	{"id": "nebula", "name": "성운", "tint": Color(0.45, 0.25, 0.75, 0.0), "colour": Color(0.75, 0.55, 1.0), "weights": {18: 1.5}},
	{"id": "black_hole", "name": "블랙홀 지대", "tint": Color(0.30, 0.04, 0.12, 0.22), "colour": Color(1.0, 0.45, 0.55),
		"weights": {15: 2.5, 16: 1.5, 2: 1.5, 18: 0.6}},
	{"id": "rift_edge", "name": "차원 경계", "tint": Color(0.05, 0.30, 0.38, 0.18), "colour": Color(0.40, 0.95, 1.0),
		"weights": {19: 2.5, 21: 1.5, 25: 1.5, 22: 1.5}},
]

## Rifts this difficulty can roll (감염 급증 only where infected meteors exist: not on 쉬움).
static func table_for(s: RefCounted) -> Array:
	var ids: Array = []
	for id: String in ORDER:
		if id == "infected_surge" and not bool(s.Difficulty.value(s, "infected")): continue
		ids.append(id)
	return ids

static func active(s: RefCounted) -> String:
	return String(s.rift.get("id", ""))

static func is_on(s: RefCounted, id: String) -> bool:
	return not s.rift.is_empty() and String(s.rift.id) == id

static func time_left(s: RefCounted) -> float:
	if s.rift.is_empty(): return 0.0
	return maxf(0.0, float(s.rift.end) - float(s.elapsed))

static func display_name(id: String) -> String:
	return String(TABLE[id].name) if TABLE.has(id) else id

static func zone(s: RefCounted) -> Dictionary:
	return ZONES[int(s.zone_index) % ZONES.size()]

static func _boss_on(s: RefCounted) -> bool:
	return s.BossFlow.fighting(s) or int(s.boss_waiting) > 0

## Once a tick from RunState.tick, before the spawning.
static func step(s: RefCounted, dt: float) -> void:
	_step_rocks(s, dt)
	_step_elites(s, dt)
	if not s.spawning:
		if not s.rift.is_empty(): end(s, "stopped")
		return
	var boss_on := _boss_on(s)
	_step_zone(s, dt, boss_on)
	if not s.rift.is_empty():
		if boss_on: end(s, "boss")
		else: _step_active(s, dt)
	if not s.rift.is_empty(): return
	if is_inf(float(s.rift_next)):
		if float(s.mid_boss_defeated_at) >= 0.0: s.rift_next = float(s.mid_boss_defeated_at) + FIRST_DELAY
		return
	if boss_on:
		s.rift_next = float(s.rift_next) + dt # the countdown waits out boss fights
		return
	if float(s.elapsed) >= float(s.rift_next): start(s, pick(s))

static func pick(s: RefCounted) -> String:
	var ids := table_for(s)
	var last := String(s.rift_log.back().id) if not s.rift_log.is_empty() else ""
	if ids.size() > 1: ids.erase(last)
	return String(ids[s.rng.randi_range(0, ids.size() - 1)])

static func start(s: RefCounted, id: String) -> void:
	if not TABLE.has(id): return
	if not s.rift.is_empty(): end(s, "replaced")
	s.rift = {"id": id, "start": float(s.elapsed), "end": float(s.elapsed) + float(TABLE[id].time), "clock": 0.0}
	s.rift_log.append({"id": id, "at": float(s.elapsed), "result": ""})
	match id:
		"shower": s.rift.clock = 0.3
		"collapse": s.rift.clock = COLLAPSE_EVERY
		"elite": _spawn_elites(s)
		"bounty":
			s.rift.target = -1
			_mark_bounty(s)
	s.event.emit("rift_start")

## Ends the running rift: "done" (its time ran out), "cleared" (elites), "claimed" (bounty), "failed", "boss", "stopped".
static func end(s: RefCounted, result: String) -> void:
	if s.rift.is_empty(): return
	if is_on(s, "bounty"):
		for enemy: Dictionary in s.enemies: enemy.erase("bounty")
	if not s.rift_log.is_empty(): s.rift_log.back().result = result
	s.rift = {}
	s.rift_next = float(s.elapsed) + s.rng.randf_range(GAP_MIN, GAP_MAX)
	s.event.emit("rift_end")

static func _step_active(s: RefCounted, dt: float) -> void:
	var id := active(s)
	match id:
		"shower":
			s.rift.clock = float(s.rift.clock) - dt
			while float(s.rift.clock) <= 0.0:
				s.rift.clock = float(s.rift.clock) + SHOWER_EVERY
				if float(s.elapsed) < float(s.rift.end) - SHOWER_WARN * 0.5: _drop_rock(s)
		"collapse":
			s.rift.clock = float(s.rift.clock) - dt
			if collapse_amount(s) > 0.0 and not collapse_rect(s).has_point(s.hit_center()):
				if float(s.rift.clock) <= 0.0:
					s.rift.clock = COLLAPSE_EVERY
					s.hurt(float(s.max_hp) * COLLAPSE_HURT)
					s.event.emit("rift_zone_hurt")
			else: s.rift.clock = minf(float(s.rift.clock), 0.0) # stepping out hurts at once, as a hazard does
		"elite":
			var ids: Array = s.rift.get("elites", [])
			var alive := 0
			for enemy: Dictionary in s.enemies:
				if int(enemy.id) in ids: alive += 1
			if int(s.rift.get("killed", 0)) >= ids.size() and not ids.is_empty():
				s.rift_rewards.append({"kind": "elite_chest"})
				s.event.emit("rift_reward")
				end(s, "cleared")
				return
			if alive == 0:
				end(s, "failed")
				return
		"bounty":
			var target := int(s.rift.get("target", -1))
			if target < 0: _mark_bounty(s)
			else:
				var present := false
				for enemy: Dictionary in s.enemies:
					if int(enemy.id) == target: present = true
				if not present:
					end(s, "failed") # it left the field (or blew itself up) without a kill
					return
	if s.over or s.rift.is_empty(): return
	if float(s.elapsed) >= float(s.rift.end): end(s, "failed" if id in ["elite", "bounty"] else "done")

# --- hooks RunState calls ---------------------------------------------------------------------------------------------------

## x the ordinary spawn gap.
static func spawn_gap_scale(s: RefCounted) -> float:
	return RUSH_GAP if is_on(s, "rush") else 1.0

## More ordinary meteors allowed on the field.
static func extra_cap(s: RefCounted) -> int:
	return RUSH_EXTRA_CAP if is_on(s, "rush") else 0

## 감염 급증: an extra infected roll for an ordinary spawn (still under the infected cap).
static func surge_roll(s: RefCounted) -> bool:
	if not is_on(s, "infected_surge"): return false
	if s.infected_count() >= s.INFECTED_CAP: return false
	var chance := SURGE_CHANCE * (2.0 if float(s.final_boss_defeated_at) >= 0.0 else 1.0)
	return s.rng.randf() < chance

## A meteor was just made by spawn_enemy (before it joins the field).
static func on_spawn(s: RefCounted, enemy: Dictionary) -> void:
	if is_on(s, "rush") and int(enemy.kind) not in s.BossFlow.KINDS and int(enemy.kind) not in [24, 26]:
		enemy.speed = float(enemy.speed) * RUSH_SPEED

## x an enemy's own time (movement and attack clocks).
static func time_scale(s: RefCounted, enemy: Dictionary) -> float:
	var scale := 1.0
	if not s.rift.is_empty() and String(s.rift.id) == "time_accel" and int(enemy.kind) not in s.BossFlow.KINDS and int(enemy.kind) != 26:
		scale *= ACCEL_TIME
	if String(enemy.get("elite", "")) == "haste": scale *= ELITE_HASTE_TIME
	return scale

## x experience picked up and kill score (시간 가속).
static func reward_scale(s: RefCounted) -> float:
	return ACCEL_REWARD if is_on(s, "time_accel") else 1.0

## A kill from the death loop (after the kill is recorded).
static func on_kill(s: RefCounted, enemy: Dictionary) -> void:
	if s.rift.is_empty() or bool(enemy.get("exploded", false)): return
	if is_on(s, "bounty") and bool(enemy.get("bounty", false)) and int(enemy.id) == int(s.rift.get("target", -1)):
		var coins := roundi(BOUNTY_COINS * float(s.Difficulty.value(s, "reward")))
		s.rift_rewards.append({"kind": "bounty_coins", "amount": coins})
		s.event.emit("rift_reward")
		end(s, "claimed")
	elif is_on(s, "elite") and int(enemy.id) in s.rift.get("elites", []):
		s.rift.killed = int(s.rift.get("killed", 0)) + 1

## The ship took a body hit from `enemy` (흡혈 elites heal).
static func on_ship_hit(s: RefCounted, enemy: Dictionary) -> void:
	if String(enemy.get("elite", "")) != "leech" or float(enemy.hp) <= 0.0: return
	enemy.hp = minf(float(enemy.max_hp), float(enemy.hp) + float(enemy.max_hp) * ELITE_LEECH)
	s.effect.emit("enemy_buff", enemy.pos, Vector2.ZERO, float(enemy.radius) + 10.0)

## The zone's multipliers over roll_kind's weights for `kinds`.
static func zoned(s: RefCounted, kinds: Array, weights: Dictionary) -> Dictionary:
	var multipliers: Dictionary = zone(s).weights
	if multipliers.is_empty(): return weights
	var out := weights.duplicate()
	for kind: int in kinds:
		if multipliers.has(kind): out[kind] = float(weights.get(kind, 1.0)) * float(multipliers[kind])
	return out

## The waiting rewards in one line for the result report ("" when none).
static func rewards_text(s: RefCounted) -> String:
	var coins := 0
	var chests := 0
	for reward: Dictionary in s.rift_rewards:
		if String(reward.kind) == "bounty_coins": coins += int(reward.amount)
		elif String(reward.kind) == "elite_chest": chests += 1
	var parts: Array[String] = []
	if coins > 0: parts.append("코인 %d" % coins)
	if chests > 0: parts.append("엘리트 상자 %d" % chests)
	return " · ".join(parts)

# --- 유성우 -----------------------------------------------------------------------------------------------------------------

static func _drop_rock(s: RefCounted) -> void:
	var area: Rect2 = s.player_bounds()
	var at: Vector2
	if s.rng.randf() < SHOWER_NEAR_SHIP:
		at = Vector2(s.player) + Vector2.from_angle(s.rng.randf() * TAU) * s.rng.randf_range(0.0, SHOWER_NEAR_RANGE)
	else:
		at = Vector2(s.rng.randf_range(area.position.x + 40.0, area.end.x - 40.0), s.rng.randf_range(area.position.y + 60.0, area.end.y - 40.0))
	at = at.clamp(area.position, area.end)
	s.rift_rocks.append({"pos": at, "left": SHOWER_WARN, "total": SHOWER_WARN, "radius": SHOWER_RADIUS, "boom": 0.0})

static func _step_rocks(s: RefCounted, dt: float) -> void:
	if s.rift_rocks.is_empty(): return
	for rock: Dictionary in s.rift_rocks.duplicate():
		if float(rock.left) > 0.0:
			rock.left = float(rock.left) - dt
			if float(rock.left) <= 0.0:
				rock.boom = SHOWER_BOOM
				_impact(s, rock)
				if s.over: return
		else:
			rock.boom = float(rock.boom) - dt
			if float(rock.boom) <= 0.0: s.rift_rocks.erase(rock)

static func _impact(s: RefCounted, rock: Dictionary) -> void:
	var at: Vector2 = rock.pos
	var reach := float(rock.radius)
	s.effect.emit("star_impact", at, Vector2.ZERO, reach)
	s.shake.emit(2.5, 0.12)
	s.event.emit("rift_rock")
	if s.hit_center().distance_to(at) < reach + s.hit_radius(): s.hurt(float(s.max_hp) * SHOWER_SHIP)
	for enemy: Dictionary in s.enemies.duplicate():
		if enemy.hp <= 0 or int(enemy.kind) in s.BossFlow.KINDS or int(enemy.kind) in [24, 26]: continue
		if bool(enemy.get("heal_crystal", false)) or bool(enemy.get("untargetable", false)): continue
		if Vector2(enemy.pos).distance_to(at) < reach + float(enemy.radius):
			s.Effects.hit(s, "rift_shower", enemy, float(enemy.max_hp) * SHOWER_METEOR, false, false)

# --- 차원 붕괴 -------------------------------------------------------------------------------------------------------------

## 0 (the whole field) .. 1 (fully shrunk), eased in and out.
static func collapse_amount(s: RefCounted) -> float:
	if not is_on(s, "collapse"): return 0.0
	var t := minf(float(s.elapsed) - float(s.rift.start), float(s.rift.end) - float(s.elapsed)) / COLLAPSE_EASE
	return smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))

## The safe rectangle: the ship's bounds with each side shrunk by COLLAPSE_SHRINK x collapse_amount, round the same centre.
static func collapse_rect(s: RefCounted) -> Rect2:
	var area: Rect2 = s.player_bounds()
	var size: Vector2 = area.size * (1.0 - COLLAPSE_SHRINK * collapse_amount(s))
	return Rect2(area.get_center() - size * 0.5, size)

# --- 엘리트 침공 ------------------------------------------------------------------------------------------------------------

static func _spawn_elites(s: RefCounted) -> void:
	var ids: Array = []
	var count := int(ELITE_COUNT.get(String(s.get("difficulty_id")) if s.get("difficulty_id") != null else "normal", 3))
	for i in count:
		var enemy: Dictionary = s.spawn_enemy(Vector2.INF, -1, false)
		make_elite(s, enemy, String(ELITE_AFFIXES[s.rng.randi_range(0, ELITE_AFFIXES.size() - 1)]))
		ids.append(int(enemy.id))
	s.rift.elites = ids
	s.rift.killed = 0

static func make_elite(s: RefCounted, enemy: Dictionary, affix: String) -> void:
	enemy.elite = affix
	enemy.max_hp = float(enemy.max_hp) * ELITE_HEALTH
	enemy.hp = enemy.max_hp
	enemy.radius = float(enemy.radius) * ELITE_SIZE
	# Its kill score follows its real health (ScoreRules reads score_health).
	enemy.score_health = float(enemy.get("score_health", 1.0)) * ELITE_HEALTH
	match affix:
		"haste": enemy.speed = float(enemy.speed) * ELITE_HASTE_SPEED
		"shield":
			var plates: Array = []
			for i in ELITE_PLATES: plates.append({"life": 1.0e9, "active": true, "elite": true})
			enemy.ally_shields = plates
			enemy.elite_plate_clock = ELITE_PLATE_EVERY

## 보호막 elites get a plate back every ELITE_PLATE_EVERY s (up to ELITE_PLATES), rift or not.
static func _step_elites(s: RefCounted, dt: float) -> void:
	for enemy: Dictionary in s.enemies:
		if String(enemy.get("elite", "")) != "shield" or enemy.hp <= 0: continue
		var plates: Array = enemy.get("ally_shields", [])
		if plates.size() >= ELITE_PLATES:
			enemy.elite_plate_clock = ELITE_PLATE_EVERY
			continue
		enemy.elite_plate_clock = float(enemy.get("elite_plate_clock", ELITE_PLATE_EVERY)) - dt
		if float(enemy.elite_plate_clock) <= 0.0:
			enemy.elite_plate_clock = ELITE_PLATE_EVERY
			plates.append({"life": 1.0e9, "active": true, "elite": true})
			enemy.ally_shields = plates

# --- 현상금 ----------------------------------------------------------------------------------------------------------------

static func _mark_bounty(s: RefCounted) -> void:
	var field: Rect2 = s.play_rect()
	var choices: Array[Dictionary] = []
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or not bool(enemy.get("entered", false)) or not field.has_point(enemy.pos): continue
		if int(enemy.kind) in s.BossFlow.KINDS or int(enemy.kind) in [24, 26]: continue
		if s.is_minion(enemy) or bool(enemy.get("boss_summoned", false)) or bool(enemy.get("heal_crystal", false)): continue
		if String(enemy.get("elite", "")) != "" or s.Hack.is_hacked(enemy) or bool(enemy.get("untargetable", false)): continue
		choices.append(enemy)
	if choices.is_empty(): return
	var target: Dictionary = choices[s.rng.randi_range(0, choices.size() - 1)]
	target.bounty = true
	s.rift.target = int(target.id)
	s.event.emit("rift_mark")

# --- 구역 ------------------------------------------------------------------------------------------------------------------

static func _step_zone(s: RefCounted, dt: float, boss_on: bool) -> void:
	if boss_on:
		s.zone_next = float(s.zone_next) + dt
		return
	if float(s.elapsed) < float(s.zone_next): return
	s.zone_index = (int(s.zone_index) + 1) % ZONES.size()
	s.zone_next = float(s.elapsed) + ZONE_TIME
	s.zone_changed_at = float(s.elapsed)
	s.event.emit("zone_change")

## The background wash now (its alpha fades from the last zone's to this one's over ZONE_FADE s).
static func zone_tint(s: RefCounted) -> Color:
	var now: Color = zone(s).tint
	var since := float(s.elapsed) - float(s.zone_changed_at)
	if since >= ZONE_FADE: return now
	var before: Color = ZONES[(int(s.zone_index) + ZONES.size() - 1) % ZONES.size()].tint
	return before.lerp(now, clampf(since / ZONE_FADE, 0.0, 1.0))
