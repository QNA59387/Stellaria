extends SceneTree
## Infected odds (user 2026-10-29): 3% to start, +0.1% for every 절단자 that has arrived.
func _initialize() -> void:
	var s = load("res://scripts/core/run_state.gd").new()
	var fails := 0
	if not is_equal_approx(s.infected_chance(), 0.03): fails += 1; push_error("starts at 3%")
	s.rush_spawned = 10
	if not is_equal_approx(s.infected_chance(), 0.04): fails += 1; push_error("ten cutters make it 4%")
	print("INFECTED_CHANCE failures=%d" % fails)
	quit(1 if fails > 0 else 0)
