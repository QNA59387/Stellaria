extends SceneTree
## Infected odds (user 2026-10-29): 3% to start, +0.1% for every 절단자 that has arrived; infected orbit plates take two hits.
func _initialize() -> void: call_deferred("run")

func run() -> void:
	var s = load("res://scripts/core/run_state.gd").new()
	var fails := 0
	if not is_equal_approx(s.infected_chance(), 0.03): fails += 1; push_error("starts at 3%")
	s.rush_spawned = 10
	if not is_equal_approx(s.infected_chance(), 0.04): fails += 1; push_error("ten cutters make it 4%")
	# Infected 궤도 plates break on their second hit (user 2026-10-29).
	var r = load("res://scripts/core/run_state.gd").new()
	r.setup(root.get_node("App").source_catalog, 303)
	var orbit: Dictionary = r.spawn_enemy(Vector2(400, 300), 23, true)
	var SE = load("res://scripts/combat/special_enemies.gd")
	orbit.infected = true
	SE.apply_infected(orbit)
	var hit := {"enemy": orbit, "index": 0, "center": Vector2(400, 300)}
	SE.hit_satellite(r, {}, hit)
	if float(orbit.satellites[0]) <= 0.0: fails += 1; push_error("one hit cracks an infected plate")
	SE.hit_satellite(r, {}, hit)
	if float(orbit.satellites[0]) > 0.0: fails += 1; push_error("the second hit breaks it")
	print("INFECTED_CHANCE failures=%d" % fails)
	quit(1 if fails > 0 else 0)
