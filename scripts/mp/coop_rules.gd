extends RefCounted
## 협동 rules (MASTER_PLAN_V2 P12-02, plan 3-2 #50). The plan's co-op is host-authoritative: one RunState with several pilots.
## That multi-pilot RunState (P12-01) is not built yet, so this file holds the rules the co-op game will follow, each one plain and
## tested on its own, for P12-01 to wire in. Values are Claude defaults (2026-12-13) from the plan's proposals; the user's check is
## listed in docs/ai/VERSUS_COOP_D7_20261213.md.
##
## What the user decided (MOBILE_PLAN 2026-12-11): game level and perk level shared by the team; level-up cards differ per player
## and the game goes on once everyone has chosen; the perk window pauses only when everyone has it open; special cards are the
## team's, chosen by vote; more players = harder; a contribution report at the end; co-op with bots.

## Per extra pilot: enemy health +60%, spawns +25% (3-2 #50 proposal).
const HP_PER_EXTRA := 0.6
const SPAWN_PER_EXTRA := 0.25
const MAX_PILOTS := 4
## Downed co-op pilot auto-revives after this many seconds as long as at least one teammate is alive.
const AUTO_REVIVE_TIME := 12.0

## Bot-only / single-human co-op pauses immediately on ESC; multi-human co-op pauses only when ALL humans open pause.
static func can_pause(human_pause_flags: Array, bot_only: bool = false) -> bool:
	if bot_only or human_pause_flags.size() <= 1: return true
	return human_pause_flags.all(func(p: bool) -> bool: return p)

## Host migration rule: when host leaves co-op, match continues under the next remaining human (-1 only if none remain).
static func migrate_host(connected_human_ids: Array, leaving_host_id: int) -> int:
	for id_v: Variant in connected_human_ids:
		var pid := int(id_v)
		if pid != leaving_host_id: return pid
	return -1

static func pilots(n: int) -> int:
	return clampi(n, 1, MAX_PILOTS)

## Enemy health multiplier for `n` pilots (1 pilot = 1.0, the single-player game unchanged).
static func hp_scale(n: int) -> float:
	return 1.0 + HP_PER_EXTRA * float(pilots(n) - 1)

## Spawn-gap multiplier for `n` pilots: 25% more spawns per extra pilot = the gap divided by 1.25, 1.5, 1.75.
static func spawn_gap_scale(n: int) -> float:
	return 1.0 / (1.0 + SPAWN_PER_EXTRA * float(pilots(n) - 1))

## --- level-up cards: each pilot their own three, the game goes on when all have chosen -------------------------------------
## A draft is {offers: Array (one card list per pilot), picks: Array (-1 = not yet)}.
static func new_draft(offers: Array) -> Dictionary:
	var picks: Array = []
	for i in offers.size(): picks.append(-1)
	return {"offers": offers.duplicate(true), "picks": picks}

static func pick(draft: Dictionary, pilot: int, index: int) -> bool:
	if pilot < 0 or pilot >= draft.picks.size() or int(draft.picks[pilot]) >= 0: return false
	if index < 0 or index >= (draft.offers[pilot] as Array).size(): return false
	draft.picks[pilot] = index
	return true

static func draft_done(draft: Dictionary) -> bool:
	return draft.picks.all(func(p: int) -> bool: return p >= 0)

## Who the draft still waits for (the board shows "기다리는 중: …").
static func waiting(draft: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for i in draft.picks.size():
		if int(draft.picks[i]) < 0: out.append(i)
	return out

## --- the perk window: the game pauses only while every pilot has it open ---------------------------------------------------
static func perk_pause(open: Array) -> bool:
	return not open.is_empty() and open.all(func(o: bool) -> bool: return o)

## --- special cards: the team's, by vote ------------------------------------------------------------------------------------
## One vote per pilot (an index into the offer, -1 = no vote). Most votes wins; a tie, or no vote at all, is settled at random
## among the tied (3-2 #50). A special draw keeps its three picks (one vote each).
const SPECIAL_PICKS := 3

static func vote(option_count: int, ballots: Array, rng: RandomNumberGenerator) -> int:
	if option_count <= 0: return -1
	var counts: Array[int] = []
	for i in option_count: counts.append(0)
	for b: int in ballots:
		if b >= 0 and b < option_count: counts[b] += 1
	var best: int = counts.max()
	var tied: Array[int] = []
	for i in option_count:
		if counts[i] == best: tied.append(i)
	return tied[rng.randi_range(0, tied.size() - 1)]

## --- scores: each pilot their own -----------------------------------------------------------------------------------------
## A kill scores for the pilot who made it; a 점수 배율 special raises only its owner's score (3-2 #50).
static func kill_score(base: int, owner_score_multiplier: float) -> int:
	return roundi(float(base) * (owner_score_multiplier if owner_score_multiplier > 0.0 else 1.0))

## --- contribution report --------------------------------------------------------------------------------------------------
## tally: one Dictionary per pilot {damage, kills, boss_damage, revives, hits_taken}; the report ranks by damage and gives each
## pilot's share of the team's damage.
static func new_tally(n: int) -> Array:
	var out: Array = []
	for i in pilots(n): out.append({"damage": 0.0, "kills": 0, "boss_damage": 0.0, "revives": 0, "hits_taken": 0})
	return out

static func add(tally: Array, pilot: int, key: String, amount: float) -> void:
	if pilot < 0 or pilot >= tally.size() or not tally[pilot].has(key): return
	if tally[pilot][key] is int: tally[pilot][key] = int(tally[pilot][key]) + roundi(amount)
	else: tally[pilot][key] = float(tally[pilot][key]) + amount

static func report(tally: Array) -> Array:
	var total := 0.0
	for row: Dictionary in tally: total += float(row.damage)
	var rows: Array = []
	for i in tally.size():
		var row: Dictionary = tally[i].duplicate()
		row.pilot = i
		row.share = float(row.damage) / total if total > 0.0 else 1.0 / float(tally.size())
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.damage) > float(b.damage) or (is_equal_approx(float(a.damage), float(b.damage)) and int(a.pilot) < int(b.pilot)))
	return rows
