extends RefCounted
## Difficulty (user design 2026-12-11, docs/ai/MOBILE_PLAN.md): 쉬움 / 보통 / 어려움 / 불가능. 보통 is the game as it was; the others
## scale it through the numbers below, read with `value(s, key)`. 쉬움 and 보통 are open from the start; 어려움 opens after the final
## boss falls on 보통, 불가능 once a run on 어려움 reaches 1,000,000 points (user 2026-12-11, `90d2f2d`; App keeps what is open).
##
##   special      how often the strong (skill) meteors are rolled, x
##   infected     infected meteors appear at all
##   infected_chance / infected_hp   x the infection roll / x infected health
##   infected_early infected meteors appear from the start (not only after the final boss)
##   boss_hp / cutter_hp / enemy_hp / enemy_damage   x health and damage
##   speed        x every meteor's movement speed
##   cooldown     x the time between meteor attacks (0.8 = attacks come 25% more often)
##   dash_speed / dash_reach   x 돌진 / 연속 돌진 charge speed and length
##   early        seconds the strong meteors arrive earlier
##   no_plain     소형 / 중형 / 대형 never appear, only skill meteors
##   cutters / cutter_gap   차원 추격자 at once / the least seconds between them
##   ai           how much sharper the meteors' decisions and aim are (1 = as now)
##   reward       x what a run pays (coins, ship experience; the meta systems read it)

const IDS := ["easy", "normal", "hard", "nightmare", "impossible"]
const NAMES := {"easy": "쉬움", "normal": "보통", "hard": "어려움", "nightmare": "악몽", "impossible": "불가능"}
const SUMMARY := {
	"easy": "입문 · 감염 없음 · 보스/추격자 약화 · 공격력 완화",
	"normal": "표준 도전 · 최종 보스 후 종말 가속(60초~)",
	"hard": "전 특수 운석 패턴 강화 · 추격자 10기(경고 1.05초)",
	"nightmare": "초반 감염 · 일반 운석 -70% · 보스 고속화 · 최소 피해 8%",
	"impossible": "일반 운석 0% · +1 페이즈 보스 · 공허 패턴 · 최소 피해 14%",
}
const UNLOCK_TEXT := {
	"hard": "보통에서 최종 보스를 처치하면 열립니다",
	"nightmare": "어려움에서 1,000,000점을 넘기면 열립니다",
	"impossible": "악몽에서 1,000,000점을 넘기면 열립니다",
}
## 불가능 opens with a score, not a boss (now gated on 4단계 악몽 1,000,000점).
const IMPOSSIBLE_SCORE := 1000000
const DEFAULT := "normal"

const TABLE := {
	"easy": {"special": 0.6, "infected": false, "infected_chance": 0.0, "infected_hp": 1.0, "infected_early": false,
		"boss_hp": 0.6, "cutter_hp": 0.5, "enemy_hp": 1.0, "enemy_damage": 0.85, "speed": 0.95, "cooldown": 1.12,
		"dash_speed": 1.0, "dash_reach": 1.0, "early": 0.0, "no_plain": false, "plain_weight": 1.0, "cutters": 5, "cutter_gap": 5.0,
		"ai": 1.0, "min_hit_pct": 0.0, "boss_telegraph": 1.12, "boss_rest": 1.15, "reward": 0.7},
	"normal": {"special": 1.0, "infected": true, "infected_chance": 1.0, "infected_hp": 1.0, "infected_early": false,
		"boss_hp": 1.0, "cutter_hp": 1.0, "enemy_hp": 1.0, "enemy_damage": 1.0, "speed": 1.0, "cooldown": 1.0,
		"dash_speed": 1.0, "dash_reach": 1.0, "early": 0.0, "no_plain": false, "plain_weight": 1.0, "cutters": 5, "cutter_gap": 5.0,
		"ai": 1.0, "min_hit_pct": 0.0, "boss_telegraph": 1.0, "boss_rest": 1.0, "reward": 1.0},
	"hard": {"special": 1.0, "infected": true, "infected_chance": 2.0, "infected_hp": 1.5, "infected_early": false,
		"boss_hp": 1.5, "cutter_hp": 1.0, "enemy_hp": 1.3, "enemy_damage": 1.3, "speed": 1.15, "cooldown": 0.8,
		"dash_speed": 1.25, "dash_reach": 1.3, "early": 60.0, "no_plain": false, "plain_weight": 1.0, "cutters": 10, "cutter_gap": 2.0,
		"ai": 1.0, "min_hit_pct": 0.0, "boss_telegraph": 1.0, "boss_rest": 0.95, "reward": 1.5},
	"nightmare": {"special": 1.35, "infected": true, "infected_chance": 2.4, "infected_hp": 1.85, "infected_early": true,
		"boss_hp": 2.8, "cutter_hp": 1.7, "enemy_hp": 2.3, "enemy_damage": 2.0, "speed": 1.25, "cooldown": 0.70,
		"dash_speed": 1.30, "dash_reach": 1.35, "early": 90.0, "no_plain": false, "plain_weight": 0.30, "cutters": 12, "cutter_gap": 1.8,
		"ai": 1.4, "min_hit_pct": 0.08, "boss_telegraph": 0.90, "boss_rest": 0.85, "reward": 2.0},
	"impossible": {"special": 1.0, "infected": true, "infected_chance": 3.2, "infected_hp": 2.3, "infected_early": true,
		"boss_hp": 4.8, "cutter_hp": 2.5, "enemy_hp": 3.6, "enemy_damage": 2.8, "speed": 1.35, "cooldown": 0.60,
		"dash_speed": 1.40, "dash_reach": 1.45, "early": 120.0, "no_plain": true, "plain_weight": 0.0, "cutters": 15, "cutter_gap": 1.6,
		"ai": 1.8, "min_hit_pct": 0.14, "boss_telegraph": 0.85, "boss_rest": 0.78, "reward": 3.0},
}

## 어려움·불가능 meteor traits (P4-01 [DIFF-HARD-TRAITS], Claude 값 2026-12-12): every skill meteor gets one sharper rule on top of
## the table above; 불가능 is never softer than 어려움. 쉬움 and 보통 read KIND_TRAITS_BASE (the game as it was). Infected meteors keep
## their own counts (방패 9장, 부화 10발, 프리즘 5겹, 산탄 18줄, 성운 11발, 차원 이동 12발, 충격파 3번); the multipliers still reach them.
## Read with `kind_value(s, key)`.
const KIND_TRAITS_BASE := {
	"dash_chain": 0, # 4 돌진: extra charges in a row (a short 0.3 s warning between them)
	"chain_warn": 1.0, # 5 연속 돌진: x the 0.45 s stop and warning between charges
	"single_speed": 1.0, # 6 단발: x its shot speed
	"rapid_lead": 0, # 7 연사: every n-th shot aims where the ship is heading (0 = never)
	"spread_extra": 0, # 8 산탄: extra pellets on the fan (plan: +2)
	"laser_time": 1.0, # 9 레이저: x how long the beam stays
	"laser_width": 1.0, # 9 레이저: x the beam's width (hit and look)
	"buff_period": 1.0, # 10 증폭: x the time it takes to charge
	"lens_pull": 1.0, # 15 블랙홀: x its pull on the ship
	"mine_radius": 1.0, # 16 지뢰: x the blast radius
	"prism_rings": 0, # 17 프리즘: extra rings it can build up to (3 on 보통)
	"pulse_extra": 0, # 18 성운 포격: extra shots in its ring (24 on 보통)
	"warp_extra": 0, # 19 차원 이동: extra shots after a jump (10 on 보통)
	"comet_turn": 1.0, # 20 혜성: x how sharply it turns
	"hatch_extra": 0, # 21 소환: extra small meteors it carries (5 on 보통)
	"sniper_speed": 1.0, # 22 저격: x its shot speed
	"plate_extra": 0, # 23 방패: extra plates (3 on 보통; they share the same arc of the orbit)
	"wave_extra": 0, # 25 충격파: extra rings after the first, 0.7 s apart
	"rush_rest": 1.0, # 26 차원 추격자: x the 2 s rest between rushes
	"rush_warn": 1.0, # 26 차원 추격자: x the 1.35 s warning telegraph before rushing (never too short)
}
const KIND_TRAITS := {
	"hard": {"dash_chain": 1, "chain_warn": 0.85, "single_speed": 1.25, "rapid_lead": 3, "spread_extra": 2, "laser_time": 1.25,
		"laser_width": 1.2, "buff_period": 0.8, "lens_pull": 1.3, "mine_radius": 1.25, "prism_rings": 1, "pulse_extra": 8, "warp_extra": 4,
		"comet_turn": 1.3, "hatch_extra": 1, "sniper_speed": 1.25, "plate_extra": 1, "wave_extra": 1, "rush_rest": 0.8, "rush_warn": 0.78},
	"nightmare": {"dash_chain": 1, "chain_warn": 0.80, "single_speed": 1.32, "rapid_lead": 2, "spread_extra": 3, "laser_time": 1.32,
		"laser_width": 1.28, "buff_period": 0.72, "lens_pull": 1.4, "mine_radius": 1.32, "prism_rings": 1, "pulse_extra": 10, "warp_extra": 5,
		"comet_turn": 1.4, "hatch_extra": 2, "sniper_speed": 1.32, "plate_extra": 2, "wave_extra": 1, "rush_rest": 0.68, "rush_warn": 0.70},
	"impossible": {"dash_chain": 2, "chain_warn": 0.75, "single_speed": 1.4, "rapid_lead": 2, "spread_extra": 4, "laser_time": 1.4,
		"laser_width": 1.35, "buff_period": 0.65, "lens_pull": 1.5, "mine_radius": 1.4, "prism_rings": 2, "pulse_extra": 12, "warp_extra": 6,
		"comet_turn": 1.5, "hatch_extra": 2, "sniper_speed": 1.4, "plate_extra": 2, "wave_extra": 2, "rush_rest": 0.55, "rush_warn": 0.65},
}

## A meteor trait of run state `s`'s difficulty (the 보통 value when the state has none).
static func kind_value(s: RefCounted, key: String) -> Variant:
	var id := DEFAULT
	if s != null and s.get("difficulty_id") != null: id = safe_id(s.get("difficulty_id"))
	return KIND_TRAITS.get(id, {}).get(key, KIND_TRAITS_BASE[key])

static func safe_id(id: Variant) -> String:
	return String(id) if String(id) in IDS else DEFAULT

## A number or flag of run state `s`'s difficulty (보통 when the state has none, e.g. old tests and tools).
static func value(s: RefCounted, key: String) -> Variant:
	var id := DEFAULT
	if s != null and s.get("difficulty_id") != null: id = safe_id(s.get("difficulty_id"))
	return TABLE[id][key]

static func of(id: String, key: String) -> Variant:
	return TABLE[safe_id(id)][key]

static func name_of(id: Variant) -> String:
	return String(NAMES[safe_id(id)])

## The difficulty that opens when the final boss falls on `id` ("" when none): 보통 -> 어려움; 악몽 and 불가능 go by 1,000,000 score.
static func unlocks_after(id: String) -> String:
	match safe_id(id):
		"normal": return "hard"
	return ""

## The difficulty a run's score opens on `id` ("" when none): 1,000,000 on 어려움 -> 악몽, 1,000,000 on 악몽 -> 불가능.
static func unlocks_by_score(id: String, score: int) -> String:
	if score < IMPOSSIBLE_SCORE: return ""
	match safe_id(id):
		"hard": return "nightmare"
		"nightmare": return "impossible"
	return ""
