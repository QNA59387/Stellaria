extends RefCounted
## Hands-on tutorial (user decision 2026-10-13; replaces the source's text briefing).
## One short goal at a time; the step ends when the player has done it. This class only
## drives the run state and reports what to show; run.gd draws the goal line and spotlight.
## A tutorial run is never recorded: it has no result screen and the player cannot die.

const BossFlow = preload("res://scripts/combat/boss_flow.gd")

## 2026-10-23 (user request: the game has many systems; each gets one short line, nothing deep): dash, ultimate and perks added.
const MOVE := 0
const SHOOT := 1
const CARD := 2
const DASH := 3
const DODGE := 4
const ULT := 5
const VITALS := 6
const PERK := 7
const BOSS := 8
const STEP_COUNT := 9
const PERK_READ := 4.0
const MOVE_DISTANCE := 300.0
const TARGETS := 3
const TARGET_HEALTH := 15.0
const READ_TIME := 3.0
const BOSS_HEALTH := 350.0
const GOALS := [
	"WASD 또는 방향키로 움직여 보세요. 마우스 클릭으로도 이동합니다.",
	"사격은 자동입니다. 운석 3개를 부수고 떨어진 구슬을 주우세요.",
	"레벨이 올랐습니다! 카드 3장 중 하나를 고르세요. (1 · 2 · 3 또는 클릭)",
	"Q로 대쉬합니다. 한 번 써 보세요.",
	"돌진 운석입니다. 경고선이 보이면 옆으로 피하세요.",
	"궁극기 게이지가 찼습니다. Space로 궁극기를 써 보세요.",
	"맞으면 보호막이 먼저 깎이고, 그다음 체력이 줄어듭니다. 체력이 0이 되면 끝입니다.",
	"특전 게이지가 차면 ALT로 특전 창을 열어 고릅니다. 고르는 동안 게임이 멈춥니다.",
	"보스입니다! 위쪽 체력 바를 보면서 공격을 피하고 격파하세요.",
]
const DONE_TEXT := "튜토리얼 완료! ENTER를 누르면 실제 출격을 시작합니다."
const RETRY_TEXT := "맞았습니다. 경고선이 보이는 순간 옆으로 움직이세요. 다시 한 번!"

var state: RefCounted
var step := -1
var done := false
var note := ""           # Extra line for this step, such as a retry message.
var last_player := Vector2.ZERO
var moved := 0.0
var kills_before := 0
var owned_before := 0
var hits_before := 0
var dasher: Dictionary = {}
var dashing := false
var dash_hits := 0
var hit_seen := false
var read_left := 0.0
var boss: Dictionary = {}
var ult_before := 0
var dashes_before := 0

func start(run_state: RefCounted) -> void:
	state = run_state
	state.tutorial_safe = true
	# Nothing appears by itself: every meteor of the tutorial is placed by a step.
	state.spawning = false
	state.treasure_next = INF
	state.mid_boss_spawned = true
	state.final_boss_spawned = true
	state.next_xp = 1000000000
	state.stats.buff_drop = -1.0
	_enter(MOVE)

func goal() -> String:
	return DONE_TEXT if done else String(GOALS[step])

func progress() -> String:
	return "튜토리얼 완료" if done else "튜토리얼 %d / %d" % [step + 1, STEP_COUNT]

## What the spotlight should leave bright: "player", "experience", "enemy" (with `focus_enemy`),
## "vitals", "boss_bar". An empty list means no shade.
func highlights() -> Array[String]:
	if done or state.paused or not state.cards.is_empty(): return []
	match step:
		MOVE: return ["player"]
		SHOOT: return ["player", "experience"]
		DODGE: return ["player", "enemy"]
		DASH, ULT: return ["player"]
		VITALS: return ["player", "vitals"]
		BOSS: return ["enemy", "boss_bar"]
	return []

func focus_enemy() -> Dictionary:
	if step == DODGE and state.enemies.has(dasher): return dasher
	if step == BOSS and state.enemies.has(boss): return boss
	return {}

func update(dt: float) -> void:
	if done or state == null: return
	# RunState clamps damaging hits at one hull point.  Keep a secondary guard
	# for hand-built tutorial states and future non-hurt damage paths.
	if state.hp < 1.0: state.hp = 1.0
	if state.paused: return
	match step:
		MOVE:
			moved += state.player.distance_to(last_player)
			last_player = state.player
			if moved >= MOVE_DISTANCE: _enter(SHOOT)
		SHOOT:
			if state.kills >= kills_before + TARGETS and state.gems.is_empty(): _enter(CARD)
		CARD:
			if state.cards.is_empty() and state.owned.size() > owned_before:
				state.next_xp = 1000000000
				_enter(DASH)
		DASH:
			if int(state.dashes) > dashes_before: _enter(DODGE)
		DODGE: _update_dodge()
		ULT:
			if int(state.ult_uses) > ult_before: _enter(VITALS)
		PERK:
			read_left -= dt
			if read_left <= 0: _enter(BOSS)
		VITALS:
			if not hit_seen and state.hits_taken > hits_before:
				hit_seen = true
				read_left = READ_TIME
				_clear_enemies()
			elif hit_seen:
				read_left -= dt
				if read_left <= 0: _enter(PERK)
		BOSS:
			if state.mid_boss_defeated_at >= 0:
				# The practice boss leaves no reward: the run is discarded.
				state.chests.clear()
				state.pending_special_rewards.clear()
				state.hostile.clear()
				done = true
				note = ""

func _enter(next: int) -> void:
	step = next
	note = ""
	match step:
		MOVE:
			last_player = state.player
			moved = 0.0
		SHOOT:
			kills_before = state.kills
			for i in TARGETS:
				var at: Vector2 = state.player + Vector2.from_angle(-PI / 2 + (i - 1) * 0.9) * 260.0
				var target: Dictionary = state.spawn_enemy(at.clamp(Vector2(80, 140), Vector2(1200, 660)), 0)
				target.hp = TARGET_HEALTH; target.max_hp = TARGET_HEALTH
				target.speed = float(target.speed) * 0.4
		CARD:
			owned_before = state.owned.size()
			state.gems.clear()
			state.next_xp = 1
			state.xp = 1.0
			state._check_level()
		DASH:
			state.stamina = state.max_stamina()
			dashes_before = int(state.dashes)
		DODGE: _spawn_dasher()
		ULT:
			ult_before = int(state.ult_uses)
			state.add_ult(1000.0)
		PERK:
			read_left = PERK_READ
		VITALS:
			hits_before = state.hits_taken
			hit_seen = false
			state.invincible = 0.0
			var bump: Dictionary = state.spawn_enemy(state.player + Vector2(0, -150), 1)
			bump.hp = 1000000.0; bump.max_hp = 1000000.0
		BOSS:
			_clear_enemies()
			state.mid_boss_spawned = false
			boss = BossFlow.begin(state, 13)
			if not boss.is_empty():
				boss.hp = BOSS_HEALTH; boss.max_hp = BOSS_HEALTH

func _spawn_dasher() -> void:
	_clear_enemies()
	var side := -1.0 if state.player.x > 640 else 1.0
	var at := Vector2(clampf(state.player.x + side * 430.0, 80, 1200), clampf(state.player.y, 160, 640))
	dasher = state.spawn_enemy(at, 4)
	# It must survive the player's fire long enough to dash.
	dasher.hp = 1000000.0; dasher.max_hp = 1000000.0
	# The danger lane is now only as wide as the meteor (DASH_MARGIN 0, user rule 2026-10-15) and a
	# random speed factor could make the dash end short of a player who stands still. The practice
	# dasher always dashes the full standard length (1560 * 0.45 = 702 px), far past the 430 px it starts at.
	dasher.speed_factor = 1.0
	dashing = false

func _update_dodge() -> void:
	if not state.enemies.has(dasher):
		_spawn_dasher()
		return
	if not dashing and float(dasher.dash) > 0:
		dashing = true
		dash_hits = state.hits_taken
	elif dashing and float(dasher.dash) <= 0:
		dashing = false
		if state.hits_taken == dash_hits:
			_clear_enemies()
			_enter(ULT)
		else: note = RETRY_TEXT

func _clear_enemies() -> void:
	# Removed without credit: these are props of the lesson.
	state.enemies.clear()
	state.hostile.clear()
	state.temporal_summons.clear()
