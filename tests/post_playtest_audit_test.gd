extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const BossBar = preload("res://scripts/ui/boss_bar.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func verify() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 1025)
	s.apply_ship("flare")
	var base: float = s.flame_dps()
	s.stats.double_tap = 1.0
	check(is_equal_approx(s.flame_dps(), base * 1.7), "Flare receives the same 70% follow-up damage as a projectile volley")
	s.perks_enabled = true
	var next_cost := float(s.PERK_COSTS[1])
	s.add_perk_gauge(float(s.PERK_COSTS[0]) + next_cost * 0.3)
	check(s.take_perk(0), "First charged perk can be selected")
	check(is_equal_approx(s.perk_part(), 0.3), "Choosing a delayed perk preserves 30% of the following charge")
	var bar := BossBar.new()
	root.add_child(bar)
	bar.set_process(false)
	bar.max_value = 1000.0
	bar.value = 1000.0
	bar._process(0.01)
	bar.value = 900.0
	bar._process(0.01)
	bar.value = 800.0
	bar._process(0.2)
	check(bar.ghost_value > bar.value, "Damage is white during the fixed window")
	bar._process(0.11)
	check(is_equal_approx(bar.ghost_value, bar.value), "Further hits do not extend the first 0.3 second window")
	bar.queue_free()
	print("POST_PLAYTEST_AUDIT failures=%d" % failures)
	quit(1 if failures else 0)
