extends RefCounted
## 대결 rules (MASTER_PLAN_V2 P11-01, design packet D7). The user has not approved a D7 packet yet: every value here is a Claude
## default (2026-12-13) taken from the plan's proposal where it gave one, kept in this one file so it is easy to change.
## docs/ai/VERSUS_COOP_D7_20261213.md lists them for the user's check.
##
## What the user did decide (MOBILE_PLAN 2026-12-11): 1v1 / 1v1v1 / 1v1v1v1 / 2v2, the score decides, every player keeps their own
## score (their 점수 배율 special and combo count only for them), no 점수 배율 special in versus, sabotage cards above the
## level-up cards, the opponents' progress visible, bots to play against.

## Players per mode and the team of each (index = player; player 0 is the human in the game).
const MODES := {
	"1v1": [0, 1],
	"1v1v1": [0, 1, 2],
	"1v1v1v1": [0, 1, 2, 3],
	"2v2": [0, 0, 1, 1],
}
const MODE_ORDER := ["1v1", "1v1v1", "1v1v1v1", "2v2"]
const MODE_NAMES := {"1v1": "1 대 1", "1v1v1": "3인 개인전", "1v1v1v1": "4인 개인전", "2v2": "2 대 2"}

const DEFAULTS := {
	## 0.0 = no time limit (user rule 2026-12-14): match escalates enemy intensity until decisive elimination!
	## Set > 0.0 explicitly in tests or custom presets to re-enable a timed finish.
	"time_limit": 0.0,
	## A team's score: "sum" of its players (plan proposal for 2v2).
	"team_score": "sum",
	## How often the progress board is refreshed (the planned room server relays a summary twice a second).
	"progress_every": 0.5,
	## Bots are stepped in steps of this length. 1/30 s keeps three bots light enough beside the player's own game.
	"bot_dt": 1.0 / 30.0,
	## Time budget (ms) a frame may spend on bots; the rest waits for the next frame.
	"bot_budget_ms": 8.0,
	## Watching after the player is out: the bots run this many times as fast.
	"fast_forward": 8.0,
}

const ESCALATION_START := 60.0

static func escalation_hp_scale(elapsed: float) -> float:
	if elapsed <= ESCALATION_START: return 1.0
	return 1.0 + pow((elapsed - ESCALATION_START) / 90.0, 1.45) * 0.90

static func escalation_damage_scale(elapsed: float) -> float:
	if elapsed <= ESCALATION_START: return 1.0
	return 1.0 + pow((elapsed - ESCALATION_START) / 110.0, 1.35) * 0.65

static func escalation_spawn_gap_scale(elapsed: float) -> float:
	if elapsed <= ESCALATION_START: return 1.0
	return 1.0 / (1.0 + (elapsed - ESCALATION_START) / 180.0)

## Bot strength (plan 3-2 #51: 쉬움 / 보통 / 어려움). policy = Autopilot card policy; lazy = the share of frames it does not
## steer (so it dodges worse); sabotage = the chance it takes the sabotage card at a level-up.
const BOT_LEVELS := {
	"easy": {"name": "쉬움", "policy": "random", "lazy": 0.5, "sabotage": 0.10},
	"normal": {"name": "보통", "policy": "random", "lazy": 0.2, "sabotage": 0.20},
	"hard": {"name": "어려움", "policy": "value", "lazy": 0.0, "sabotage": 0.30},
}
const BOT_LEVEL_ORDER := ["easy", "normal", "hard"]

static func teams(mode: String) -> Array:
	return MODES.get(mode, MODES["1v1"])

static func player_count(mode: String) -> int:
	return teams(mode).size()
