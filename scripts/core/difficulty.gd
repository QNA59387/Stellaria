extends RefCounted
## Difficulty (user design 2026-12-11, docs/ai/MOBILE_PLAN.md): 쉬움 / 보통 / 어려움 / 불가능. 보통 is the game as it was; the others
## scale it through the numbers below, read with `value(s, key)`. 쉬움 and 보통 are open from the start; 어려움 opens after the final
## boss falls on 보통, 불가능 after it falls on 어려움 (App keeps what is open).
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

const IDS := ["easy", "normal", "hard", "impossible"]
const NAMES := {"easy": "쉬움", "normal": "보통", "hard": "어려움", "impossible": "불가능"}
const UNLOCK_TEXT := {"hard": "보통에서 최종 보스를 처치하면 열립니다", "impossible": "어려움에서 1,000,000점을 넘기면 열립니다"}
## 불가능 opens with a score, not a boss (2026-12-11 user: "어려움에서 1,000,000점 찍으면 불가능이 열려").
const IMPOSSIBLE_SCORE := 1000000
const DEFAULT := "normal"

const TABLE := {
	"easy": {"special": 0.6, "infected": false, "infected_chance": 0.0, "infected_hp": 1.0, "infected_early": false,
		"boss_hp": 0.6, "cutter_hp": 0.5, "enemy_hp": 1.0, "enemy_damage": 1.0, "speed": 1.0, "cooldown": 1.0,
		"dash_speed": 1.0, "dash_reach": 1.0, "early": 0.0, "no_plain": false, "cutters": 5, "cutter_gap": 5.0, "ai": 1.0, "reward": 0.7},
	"normal": {"special": 1.0, "infected": true, "infected_chance": 1.0, "infected_hp": 1.0, "infected_early": false,
		"boss_hp": 1.0, "cutter_hp": 1.0, "enemy_hp": 1.0, "enemy_damage": 1.0, "speed": 1.0, "cooldown": 1.0,
		"dash_speed": 1.0, "dash_reach": 1.0, "early": 0.0, "no_plain": false, "cutters": 5, "cutter_gap": 5.0, "ai": 1.0, "reward": 1.0},
	"hard": {"special": 1.0, "infected": true, "infected_chance": 2.0, "infected_hp": 1.5, "infected_early": false,
		"boss_hp": 1.5, "cutter_hp": 1.0, "enemy_hp": 1.3, "enemy_damage": 1.3, "speed": 1.15, "cooldown": 0.8,
		"dash_speed": 1.25, "dash_reach": 1.3, "early": 60.0, "no_plain": false, "cutters": 10, "cutter_gap": 2.0, "ai": 1.0, "reward": 1.5},
	"impossible": {"special": 1.0, "infected": true, "infected_chance": 3.0, "infected_hp": 1.5, "infected_early": true,
		"boss_hp": 2.0, "cutter_hp": 1.0, "enemy_hp": 1.6, "enemy_damage": 1.5, "speed": 1.25, "cooldown": 0.7,
		"dash_speed": 1.35, "dash_reach": 1.4, "early": 120.0, "no_plain": true, "cutters": 10, "cutter_gap": 2.0, "ai": 1.8, "reward": 2.5},
}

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

## The difficulty that opens when the final boss falls on `id` ("" when none): only 보통 -> 어려움; 불가능 goes by score.
static func unlocks_after(id: String) -> String:
	match safe_id(id):
		"normal": return "hard"
	return ""

## The difficulty a run's score opens on `id` ("" when none): 1,000,000 points on 어려움 open 불가능.
static func unlocks_by_score(id: String, score: int) -> String:
	if safe_id(id) == "hard" and score >= IMPOSSIBLE_SCORE: return "impossible"
	return ""
