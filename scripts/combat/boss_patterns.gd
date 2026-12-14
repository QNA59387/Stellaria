extends RefCounted
## Boss pattern library and selection engine (docs/ai/BOSS_DESIGN.md v2, W1). Data and rules only:
## which pattern comes next, and how a pattern grows stronger in later phases. BossFlow wires the
## patterns in from W3 on.
##
## Selection (design section 1): within the boss's current phase, the first pattern is fixed; after
## that the next pattern is random by weight from the run RNG — never the same pattern twice in a
## row, never heavy after heavy, a light pattern 70% of the time after a heavy one, and the follow
## ups of a link pair weighted x2.5. A light pattern (the weak point) is a reward and is only
## picked after a heavy one; the pattern after it follows the links of the heavy pattern before it.
##
## Phase-up scaling (design section 2): every value comes from the pattern's base row times the
## phase multipliers here, so pattern code holds no phase branches. Phase `n` counts from 1.

enum Weight { LIGHT, MEDIUM, HEAVY }

## id: [name, weight, telegraph s, radius px, count, shake px]. Base values for phase 1.
const PATTERNS := {
	1: ["조준 레이저", Weight.MEDIUM, 1.0, 14.0, 3, 4.0],
	2: ["돌진", Weight.HEAVY, 1.2, 60.0, 1, 10.0],
	3: ["정지·전환 링", Weight.MEDIUM, 1.0, 0.0, 16, 3.0],
	4: ["나선", Weight.MEDIUM, 1.0, 0.0, 2, 2.0],
	5: ["표시 폭발", Weight.MEDIUM, 1.0, 70.0, 5, 6.0],
	6: ["AoE 연속", Weight.HEAVY, 1.2, 160.0, 1, 8.0],
	7: ["안전한 원", Weight.HEAVY, 1.4, 120.0, 1, 6.0],
	8: ["소환체 연결", Weight.MEDIUM, 1.0, 0.0, 3, 3.0],
	9: ["약점 노출", Weight.LIGHT, 0.7, 0.0, 1, 0.0],
	10: ["예측 조준 부채꼴", Weight.MEDIUM, 0.9, 0.0, 9, 3.0],
	11: ["도형 탄막", Weight.MEDIUM, 1.0, 90.0, 3, 3.0],
	12: ["추적 분열구", Weight.MEDIUM, 0.9, 30.0, 8, 4.0],
	13: ["시계 레이저", Weight.HEAVY, 1.3, 18.0, 1, 5.0],
	14: ["레이저 격자", Weight.MEDIUM, 1.0, 10.0, 6, 4.0],
	15: ["따라오는 장판", Weight.MEDIUM, 0.9, 80.0, 1, 2.0],
	16: ["중력 우물", Weight.HEAVY, 1.3, 260.0, 12, 6.0],
	17: ["지형 붕괴", Weight.HEAVY, 1.4, 0.0, 2, 8.0],
	18: ["모서리 쓸기", Weight.HEAVY, 1.4, 330.0, 2, 12.0],
	19: ["방패 사격", Weight.MEDIUM, 1.0, 12.0, 2, 4.0],
	20: ["분신", Weight.HEAVY, 1.4, 0.0, 3, 6.0],
	# Final boss only (user request 2026-10-20: the two bosses should share almost nothing).
	21: ["유성 낙하", Weight.HEAVY, 1.3, 64.0, 5, 9.0],
	22: ["탄막 커튼", Weight.MEDIUM, 1.0, 0.0, 22, 3.0],
	# The cutter comes in and slices the field lane by lane, then leaves (user request 2026-10-21).
	23: ["구역 절단", Weight.HEAVY, 1.3, 115.0, 5, 10.0], # wider cut (user request 2026-10-22: harder to dodge)
	# Dash gimmicks (user request 2026-10-22: patterns you must dash through, not only bullets). A dash passes through them unharmed.
	24: ["돌파 파도", Weight.HEAVY, 1.2, 150.0, 1, 7.0],
	25: ["수렴 고리", Weight.MEDIUM, 1.0, 26.0, 1, 4.0],
}

## P4-05 Impossible Final Boss signature patterns (separate from base 1..25 table so Normal/Hard stay untouched).
const IMP_PATTERNS := {
	26: ["차원 추격자 소환", Weight.HEAVY, 1.2, 85.0, 2, 10.0],
	27: ["공허 무적 결계", Weight.HEAVY, 1.0, 16.0, 3, 8.0],
	28: ["공허 소멸", Weight.HEAVY, 3.2, 115.0, 1, 14.0],
}

## Link pairs (design section 1): after the key, these follow-ups are weighted LINK_WEIGHT.
const LINKS := {2: [3, 5], 7: [1, 5], 6: [3], 5: [1], 13: [14], 12: [10], 16: [15, 21], 18: [11], 20: [22], 21: [4], 23: [10]}
const LINK_WEIGHT := 2.5
## After the weak point, a medium pattern is favoured (a breather, design section 1).
const AFTER_LIGHT_MEDIUM_WEIGHT := 2.5
const LIGHT_AFTER_HEAVY := 0.7

const MID_BOSS := 13
const FINAL_BOSS := 14

## Patterns per boss and phase (design sections 4 and 5). The two bosses share only the weak point
## (#9); the mid boss keeps the charge, lasers, rings, marks, AoE, safe circle and summons, the final
## boss everything else (user request 2026-10-20).
const PHASE_PATTERNS := {
	MID_BOSS: {
		1: [1, 2, 3, 5, 9],
		2: [1, 2, 3, 5, 9, 6, 7, 8], # #24 돌파 파도 removed (user request 2026-10-23)
	},
	FINAL_BOSS: {
		1: [4, 10, 19, 12, 9],
		2: [4, 10, 19, 12, 9, 13, 14, 15], # #25 수렴 고리 removed (user request 2026-10-23: it practically needed a dash)
		# The evolved form (2026-10-21): one phase with the best of the former phases 3 and 4 and the
		# cutter's slicing (#23).
		3: [11, 16, 18, 21, 22, 4, 10, 17, 20, 13, 15, 23],
	},
}
const IMP_PHASE_PATTERNS := {
	MID_BOSS: {3: [1, 2, 3, 5, 6, 7, 8, 9]},
	FINAL_BOSS: {4: [11, 16, 17, 18, 20, 21, 22, 23, 26, 27, 28]},
}
## First pattern of each phase: a readable one. Design gives mid 1 = #1 and final 1 = #4; the others
## are this build's choice (a medium pattern new in that phase), open for the user to change.
const FIRST := {
	MID_BOSS: {1: 1, 2: 8},
	FINAL_BOSS: {1: 4, 2: 14, 3: 23},
}
const IMP_FIRST := {
	MID_BOSS: {3: 6},
	FINAL_BOSS: {4: 26},
}

## Phase-up limits (design section 2).
const TELEGRAPH_STEP := 0.88
const TELEGRAPH_FLOOR := {MID_BOSS: 0.9, FINAL_BOSS: 0.7}
const RADIUS_STEP := 0.15
const RADIUS_CAP := 1.45
const COUNT_STEP := 0.20
const SHAKE_STEP := 0.35
const SHAKE_CAP := 2.0
const SHAKE_TIME_STEP := 0.10
## Colour ramp by phase: orange, red-vermilion, magenta, white-hot.
const COLOUR_RAMP := [Color(1.0, 0.56, 0.22), Color(1.0, 0.28, 0.20), Color(1.0, 0.24, 0.72), Color(1.0, 0.93, 0.86)]

static func _row(id: int) -> Array:
	return PATTERNS[id] if PATTERNS.has(id) else IMP_PATTERNS[id]

static func _has_pattern(id: int) -> bool:
	return PATTERNS.has(id) or IMP_PATTERNS.has(id)

static func name_of(id: int) -> String:
	return str(_row(id)[0])

static func weight_of(id: int) -> int:
	return int(_row(id)[1])

static func patterns_for(boss: int, phase: int, impossible: bool = false) -> Array:
	if PHASE_PATTERNS[boss].has(phase):
		var base: Array = PHASE_PATTERNS[boss][phase]
		if impossible and boss == FINAL_BOSS and phase == 3:
			return base + [26, 27, 28]
		return base
	return IMP_PHASE_PATTERNS.get(boss, {}).get(phase, [])

## Picks the next pattern for boss `e` in `phase` and records it on `e` (`last_pattern`,
## `pattern_before`, `pattern_phase`). Uses only `rng` (the run RNG).
static func next(rng: RandomNumberGenerator, e: Dictionary, phase: int, impossible: bool = false) -> int:
	var boss := int(e.kind)
	var chosen: int
	if int(e.get("pattern_phase", 0)) != phase:
		if FIRST[boss].has(phase): chosen = int(FIRST[boss][phase])
		else: chosen = int(IMP_FIRST[boss][phase])
		e.pattern_phase = phase
	else:
		chosen = choose(rng, boss, phase, int(e.get("last_pattern", 0)), int(e.get("pattern_before", 0)), impossible)
	e.pattern_before = int(e.get("last_pattern", 0))
	e.last_pattern = chosen
	return chosen

## The selection rule itself, without touching any state. `last` is the previous pattern (0 for
## none), `before` the one before it.
static func choose(rng: RandomNumberGenerator, boss: int, phase: int, last: int, before: int, impossible: bool = false) -> int:
	var pool: Array = patterns_for(boss, phase, impossible).filter(func(id: int) -> bool: return id != last)
	var lights: Array = pool.filter(func(id: int) -> bool: return weight_of(id) == Weight.LIGHT)
	var others: Array = pool.filter(func(id: int) -> bool: return weight_of(id) != Weight.LIGHT)
	var last_weight := weight_of(last) if _has_pattern(last) else Weight.MEDIUM
	if last_weight == Weight.HEAVY:
		others = others.filter(func(id: int) -> bool: return weight_of(id) != Weight.HEAVY)
		if not lights.is_empty() and rng.randf() < LIGHT_AFTER_HEAVY:
			return int(lights[rng.randi_range(0, lights.size() - 1)])
	if others.is_empty(): others = lights
	# After the weak point, the links of the heavy pattern before it still apply.
	var source := before if last_weight == Weight.LIGHT else last
	var linked: Array = LINKS.get(source, [])
	var weights: Array = []
	var total := 0.0
	for id: int in others:
		var w := 1.0
		if linked.has(id): w *= LINK_WEIGHT
		if last_weight == Weight.LIGHT and weight_of(id) == Weight.MEDIUM: w *= AFTER_LIGHT_MEDIUM_WEIGHT
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	for i in others.size():
		roll -= float(weights[i])
		if roll < 0.0: return int(others[i])
	return int(others[others.size() - 1])

## --- Phase-up scaling (design section 2). `phase` counts from 1. ---

static func telegraph(id: int, boss: int, phase: int) -> float:
	var base := float(_row(id)[2])
	var scaled := base * pow(TELEGRAPH_STEP, phase - 1)
	return maxf(minf(base, float(TELEGRAPH_FLOOR[boss])), scaled)

static func radius(id: int, phase: int) -> float:
	return float(_row(id)[3]) * minf(RADIUS_CAP, 1.0 + RADIUS_STEP * float(phase - 1))

## Shot or object count; `room` is how many more hostile shots fit under the cap (-1: no limit).
static func count(id: int, phase: int, room: int = -1) -> int:
	var scaled := roundi(float(_row(id)[4]) * (1.0 + COUNT_STEP * float(phase - 1)))
	return scaled if room < 0 else mini(scaled, room)

static func shake(id: int, phase: int) -> float:
	return float(_row(id)[5]) * minf(SHAKE_CAP, 1.0 + SHAKE_STEP * float(phase - 1))

## Multiplier for the length of the shake.
static func shake_time(phase: int) -> float:
	return 1.0 + SHAKE_TIME_STEP * float(phase - 1)

static func colour(phase: int) -> Color:
	return COLOUR_RAMP[clampi(phase - 1, 0, COLOUR_RAMP.size() - 1)]

## Pitch shift of the pattern's sounds, in semitones (one lower per phase).
static func pitch(phase: int) -> float:
	return -float(phase - 1)
