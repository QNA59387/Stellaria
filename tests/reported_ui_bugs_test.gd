extends SceneTree
## Regression checks for the 2026-10-28 Discord playtest reports.  Visual layout still needs a human pass.
const State = preload("res://scripts/core/run_state.gd")
const CardRules = preload("res://scripts/core/card_rules.gd")
const BossFlow = preload("res://scripts/combat/boss_flow.gd")

var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func _initialize() -> void: call_deferred("verify")

func verify() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 28102026)
	var harvest: Dictionary = s.special_pool.filter(func(c: Dictionary) -> bool: return String(c.id) == "special_harvest")[0]
	check(CardRules.special_current_after_text(s, harvest) == "현재 100% → 130%", "풍요의 별 stage one preview shows the actual +30% total")
	s.owned[harvest.id] = 1; s.stats.xp = 0.30
	check(CardRules.special_current_after_text(s, harvest) == "현재 130% → 180%", "풍요의 별 stage two adds its +50% (stages stack, 2026-10-29)")

	var execute: Dictionary = s.pool.filter(func(c: Dictionary) -> bool: return String(c.id) == "execute")[0]
	check(String(execute.name) == "처형" and int(execute.cap) == 2 and String(execute.description).contains("25% → 50%") and String(execute.note).contains("보스 제외"), "처형은 두 단계로 50%까지 증가한다고 명시")

	s.elapsed = BossFlow.MID_BOSS_TIME
	check(BossFlow.status_text(s) == "중간 보스 접근 중", "zero-second mid-boss limbo is labelled as approaching")
	s.final_due = s.elapsed
	check(BossFlow.status_text(s) == "최종 보스 접근 중", "zero-second final-boss limbo is labelled as approaching")

	print("REPORTED_UI_BUGS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
