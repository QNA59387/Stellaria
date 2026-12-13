extends RefCounted
## 방해 카드 (sabotage cards), versus only (MASTER_PLAN_V2 P11-03 [MP-VS-SABOTAGE]). At a level-up in versus one sabotage card
## (no grade) sits above the ordinary cards; taking it uses up that level-up instead of a card and sends the effect to the
## opponents (VersusMatch picks who). The list, effects and times are Claude defaults (D7 not approved, 2026-12-13).
##
## Static helpers over a RunState `s`, which keeps `sabotage` (active effects: {id, until, from}) and `sabotage_sent`.

const Rifts = preload("res://scripts/combat/rifts.gd")

const CARDS := {
	"swarm": {"name": "운석 폭주", "line": "상대 운석이 15초 동안 더 자주 나와요", "time": 15.0},
	"haste": {"name": "가속 교란", "line": "상대 운석이 12초 동안 30% 빨라져요", "time": 12.0},
	"thruster": {"name": "추진기 고장", "line": "상대 이동 속도가 8초 동안 30% 줄어요", "time": 8.0},
	"jam": {"name": "사격 방해", "line": "상대 공격 속도가 10초 동안 25% 줄어요", "time": 10.0},
	"elite": {"name": "정예 투하", "line": "상대 필드에 정예 운석 2마리가 나와요", "time": 0.0},
}
const ORDER := ["swarm", "haste", "thruster", "jam", "elite"]

const SWARM_GAP := 0.6 # x the spawn gap
const HASTE_TIME := 1.3 # x the meteors' own time
const THRUSTER_SPEED := 0.7 # x the ship's move speed
const JAM_RATE := 0.75 # x the ship's attack speed
const ELITE_COUNT := 2
const ELITE_AFFIXES := ["haste", "shield"]
## At most this many different effects on one ship; a new one pushes out the one closest to running out.
const MAX_ACTIVE := 3

## The sabotage card this level-up offers: varies with the level and the player, the same for a given run.
static func offer(s: RefCounted) -> String:
	var salt := int(s.get("sabotage_salt")) if s.get("sabotage_salt") != null else 0
	return String(ORDER[posmod(int(s.level) * 7 + salt * 3, ORDER.size())])

static func card_name(id: String) -> String:
	return String(CARDS.get(id, {}).get("name", id))

static func card_line(id: String) -> String:
	return String(CARDS.get(id, {}).get("line", ""))

## Lands sabotage `id` from player `from` on this run.
static func apply(s: RefCounted, id: String, from: int) -> void:
	if not CARDS.has(id) or s.over: return
	if id == "elite":
		_drop_elites(s)
		return
	var until := float(s.elapsed) + float(CARDS[id].time)
	for effect: Dictionary in s.sabotage:
		if String(effect.id) == id:
			# The same card again refreshes its time (no stacking).
			effect.until = maxf(float(effect.until), until)
			effect.from = from
			return
	s.sabotage.append({"id": id, "until": until, "from": from})
	while s.sabotage.size() > MAX_ACTIVE:
		var soonest := 0
		for i in s.sabotage.size():
			if float(s.sabotage[i].until) < float(s.sabotage[soonest].until): soonest = i
		s.sabotage.remove_at(soonest)
	s.event.emit("sabotage_hit")

static func _drop_elites(s: RefCounted) -> void:
	for i in ELITE_COUNT:
		if not s.has_spawn_slot(): break
		var enemy: Dictionary = s.spawn_enemy(Vector2.INF, -1, false)
		if enemy.is_empty(): break
		Rifts.make_elite(s, enemy, String(ELITE_AFFIXES[i % ELITE_AFFIXES.size()]))
	s.event.emit("sabotage_hit")

## Drops the effects that ran out (RunState calls this once a tick).
static func step(s: RefCounted) -> void:
	if s.sabotage.is_empty(): return
	var now := float(s.elapsed)
	for i in range(s.sabotage.size() - 1, -1, -1):
		if float(s.sabotage[i].until) <= now: s.sabotage.remove_at(i)

static func active(s: RefCounted, id: String) -> bool:
	for effect: Dictionary in s.sabotage:
		if String(effect.id) == id and float(effect.until) > float(s.elapsed): return true
	return false

static func time_left(s: RefCounted, id: String) -> float:
	for effect: Dictionary in s.sabotage:
		if String(effect.id) == id: return maxf(0.0, float(effect.until) - float(s.elapsed))
	return 0.0

static func spawn_gap_scale(s: RefCounted) -> float:
	return SWARM_GAP if not s.sabotage.is_empty() and active(s, "swarm") else 1.0

## x an enemy's own time (bosses are left alone, like the 시간 가속 rift).
static func time_scale(s: RefCounted, enemy: Dictionary) -> float:
	if s.sabotage.is_empty() or not active(s, "haste"): return 1.0
	if int(enemy.kind) in s.BossFlow.KINDS: return 1.0
	return HASTE_TIME

static func speed_factor(s: RefCounted) -> float:
	return THRUSTER_SPEED if not s.sabotage.is_empty() and active(s, "thruster") else 1.0

static func rate_factor(s: RefCounted) -> float:
	return JAM_RATE if not s.sabotage.is_empty() and active(s, "jam") else 1.0
