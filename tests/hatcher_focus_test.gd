extends SceneTree
## 소환 focus (2026-10-29): out of satellites it stops and takes one back every 0.7 s (infected every 0.1 s) until full, summoning
## nothing meanwhile; then it summons again on its own clock.
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
var checks := 0
var failures := 0
func check(ok: bool, m: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(m)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var s := State.new(); s.setup(root.get_node("App").source_catalog, 21); s.spawning = false
	var e: Dictionary = s.spawn_enemy(Vector2(640, 300), 21)
	e.hatch_count = Special.HATCH_TOTAL
	var before := Vector2(e.pos)
	Special.step(s, e, 0.05)
	check(bool(e.get("focusing", false)), "no satellites left: it focuses")
	var minions: int = s.minion_count()
	for i in 14: Special.step(s, e, 0.05) # 0.75 s in all
	check(int(e.hatch_count) == Special.HATCH_TOTAL - 1, "one satellite back after 0.7 s (%d used)" % int(e.hatch_count))
	check(s.minion_count() == minions, "nothing summoned while focusing")
	for i in 60: Special.step(s, e, 0.05)
	check(int(e.hatch_count) == 0 and not bool(e.get("focusing", false)), "all five back after 3.5 s, focus over")
	check(Vector2(e.pos).distance_to(before) < 20.0, "it held still while focusing")
	var sick: Dictionary = s.spawn_enemy(Vector2(400, 300), 21)
	sick.infected = true; Special.apply_infected(sick)
	sick.infected_hatch_charges = 0
	Special.step(s, sick, 0.05)
	for i in 21: Special.step(s, sick, 0.05)
	check(int(sick.infected_hatch_charges) == Special.INFECTED_HATCH_TOTAL and not bool(sick.get("focusing", false)), "infected: ten back in about a second (%d)" % int(sick.infected_hatch_charges))
	# Two 강화 meteors never empower each other (user 2026-10-29).
	var s2 := State.new(); s2.setup(root.get_node("App").source_catalog, 10); s2.spawning = false
	var a1: Dictionary = s2.spawn_enemy(Vector2(500, 300), 10)
	var a2: Dictionary = s2.spawn_enemy(Vector2(560, 300), 10)
	a1.buff_timer = 0.01; a2.buff_timer = 0.01
	Special.step_support(s2, 0.05)
	check(int(a1.get("buff_stacks", 0)) == 0 and int(a2.get("buff_stacks", 0)) == 0, "two 강화 meteors do not empower each other")
	print("HATCHER_FOCUS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
