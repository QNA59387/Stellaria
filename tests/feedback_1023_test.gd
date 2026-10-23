extends SceneTree
## The 2026-10-23 feedback batches (docs/ai/PLAN_FEEDBACK_20261023.md).
const State = preload("res://scripts/core/run_state.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const BossSpecial = preload("res://scripts/combat/boss_special.gd")
const BossFlow = preload("res://scripts/combat/boss_flow.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(id: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 1023)
	s.apply_ship(id)
	s.spawning = false; s.treasure_next = INF; s.player = Vector2(640, 500)
	return s

func _initialize() -> void:
	await process_frame
	# A1: 타이탄 is never offered homing.
	var s := fresh("titan")
	var homing_seen := false
	for i in 400:
		for card: Dictionary in s.draw_cards(s.pool, 3):
			if String(card.get("effect", "")) == "homing": homing_seen = true
	check(not homing_seen, "타이탄 never draws a homing card")
	var o := fresh("orion")
	var orion_homing := false
	for i in 400:
		for card: Dictionary in o.draw_cards(o.pool, 3):
			if String(card.get("effect", "")) == "homing": orion_homing = true
	check(orion_homing, "other ships still can (the filter is 타이탄's only)")
	# A2: 피어서's lance bounces off a wall.
	var p := fresh("piercer")
	p.fire_bullet(Vector2(1270, 300), Vector2.RIGHT, 10.0)
	var lance: Dictionary = p.bullets[p.bullets.size() - 1]
	check(int(lance.get("bounce_left", 0)) >= 1, "피어서's shot can bounce")
	var orion_shot := fresh("orion")
	orion_shot.fire_bullet(Vector2(600, 300), Vector2.RIGHT, 10.0)
	check(int(orion_shot.bullets[0].get("bounce_left", 0)) == 0, "오리온's shot does not")
	# A3: the returning shot keeps 60% of its damage.
	var b := {"damage": 100.0, "hit": {}, "pierce": 0, "target_id": 0}
	Synergy.boomerang_turn(b)
	check(is_equal_approx(float(b.damage), 60.0), "돌아오는 탄 returns with 60% damage")
	# A4/A5: the final boss barrier core 300, the final boss 12000 a bar.
	check(is_equal_approx(BossFlow.FINAL_BOSS_HEALTH, 12000.0), "final boss 12000 per bar")
	var f := fresh("orion")
	var boss: Dictionary = f.spawn_enemy(Vector2(640, 250), 14)
	var core: Dictionary = BossSpecial.core(f, boss)
	check(not core.is_empty() and is_equal_approx(float(core.max_hp), 300.0), "final boss barrier core has 300 health")
	print("FEEDBACK_1023 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
