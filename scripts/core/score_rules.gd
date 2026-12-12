extends RefCounted
## P5-01 처치 점수 [SCORE-KILL-STRENGTH, SCORE-KILL-INFECTED, SCORE-COMBO] (MASTER_PLAN_V2 5단계, Claude 값 2026-12-12).
##
## A kill is worth: the meteor's base score (data/source_catalog.json) × how strong it really was × the infected multiplier ×
## the combo multiplier (RunState.combo_multiplier, unchanged). The 점수 배율 special still multiplies the total in add_score.
##
## "How strong it really was" is the geometric mean of its health and its attack, each measured against the same meteor at the
## start of a 보통 run (= 1.0):
##   health = its spawn health ÷ the catalog health. That carries its size (0.8-1.2), the time growth (threat 0.18: 1 → 2 by
##            3:30, then +3% a second after the final boss), the difficulty (enemy_hp 1 / 1.3 / 1.6, boss_hp, cutter_hp,
##            infected_hp) and, at death, the 증폭 buff (+30% health) when it got one.
##   attack = the time growth of enemy attacks when it dies (threat 0.12: 1 → 1.35, then +3% a second) × the difficulty's
##            attack multiplier (enemy_damage 1 / 1.3 / 1.5; a 지뢰 the infected 지뢰 lays counts its own ×2).
## Infected meteors leave their own ×10 health and ×2 attack out of the strength: INFECTED_MULTIPLIER pays for the infection
## instead, so one rule covers both and the infected bonus stays one readable number.
##
## Rough sizes (보통, 1.2-size wobble aside): a meteor at 0:00 ×1.0, at 3:30 ×1.64; 어려움 at 3:30 ×2.13; 불가능 ×2.55;
## a minute after the final boss on 보통 ×4.6, five minutes after ×16. STRENGTH_MAX only stops a runaway endless run.

## Off = the old rule (base score × combo), for probes that compare the two.
static var enabled := true

## Infected kills are worth ×3 (their experience is ×2): higher than an ordinary kill, as the plan asks. Claude 값.
const INFECTED_MULTIPLIER := 3.0
## Strength never drops a kill below half its base score (a small rock in the first seconds is ×0.89 at the least anyway).
const STRENGTH_MIN := 0.5
## Nor lifts one above ×40 (about 12 minutes after the final boss on 보통).
const STRENGTH_MAX := 40.0
## The 증폭 buff's health share (SpecialEnemies.BUFF_HP), read when a buffed meteor dies.
const BUFF_HEALTH := 0.30

## Called by spawn_enemy once the meteor's health is set: `health_ratio` is its health against the catalog value
## (bosses and the 차원 추격자 against their fixed health). Infected spawns add the difficulty's infected_hp.
static func note_spawn(s: RefCounted, e: Dictionary, health_ratio: float) -> void:
	var ratio := maxf(0.0, health_ratio)
	if bool(e.get("infected", false)): ratio *= float(s.Difficulty.value(s, "infected_hp"))
	e.score_health = ratio

## Its health against a 보통 start (see the top of the file).
static func health_strength(s: RefCounted, e: Dictionary) -> float:
	var ratio := float(e.get("score_health", -1.0))
	if ratio < 0.0: ratio = float(s.threat(0.18)) # made without spawn_enemy (tests, tools)
	if int(e.get("buff_stacks", 0)) > 0: ratio *= 1.0 + BUFF_HEALTH
	return ratio

## Its attack against a 보통 start: the time growth now × its own attack multiplier without the infection's ×2.
static func attack_strength(s: RefCounted, e: Dictionary) -> float:
	var scale := float(e.get("damage_scale", 1.0))
	if bool(e.get("infected", false)): scale /= float(s.INFECTED_DAMAGE)
	return float(s.threat(0.12)) * maxf(scale, 0.0)

static func strength(s: RefCounted, e: Dictionary) -> float:
	return clampf(sqrt(health_strength(s, e) * attack_strength(s, e)), STRENGTH_MIN, STRENGTH_MAX)

static func infected_multiplier(e: Dictionary) -> float:
	return INFECTED_MULTIPLIER if bool(e.get("infected", false)) else 1.0

## The kill's score before the 점수 배율 special (add_score applies that). `combo` is the combo count including this kill.
static func kill_score(s: RefCounted, e: Dictionary, base: float, combo: int) -> int:
	var combo_mult := float(s.combo_multiplier(combo))
	if not enabled: return int(base * combo_mult)
	return int(base * strength(s, e) * infected_multiplier(e) * combo_mult)
