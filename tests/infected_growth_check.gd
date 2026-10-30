extends SceneTree
## Infected meteors grow with the post-final-boss 3%/s health rule like every meteor, and the infected 지뢰 has 1000 health
## five seconds after the final boss falls (2026-10-30 user). Headless.
const State = preload("res://scripts/core/run_state.gd")
var failures := 0
func _initialize() -> void: call_deferred("go")
func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: failures += 1
func health_at(kind: int, infected: bool, after: float) -> float:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 7)
	s.spawning = false; s.treasure_next = INF
	s.elapsed = 900.0
	s.surge_time = s.elapsed - after
	var e: Dictionary = s.spawn_test_enemy(kind, infected)
	return -1.0 if e.is_empty() else float(e.max_hp)
func go() -> void:
	var probe := State.new()
	probe.setup(root.get_node("App").source_catalog, 1)
	for kind: int in probe.INFECTED_KINDS:
		var name := String(probe.meteors[kind].get("name", kind))
		var early := health_at(kind, true, 5.0)
		var late := health_at(kind, true, 15.0)
		var plain_early := health_at(kind, false, 5.0)
		var plain_late := health_at(kind, false, 15.0)
		# 1 + 0.03 x 15 over 1 + 0.03 x 5
		check(absf(late / early - 1.45 / 1.15) < 0.01, "%s infected grows 3%%/s (%.0f -> %.0f)" % [name, early, late])
		check(absf(plain_late / plain_early - 1.45 / 1.15) < 0.01, "%s plain grows 3%%/s" % name)
	var mine := health_at(16, true, 5.0)
	check(absf(mine - 1000.0) < 1.0, "infected 지뢰 at final + 5 s has 1000 health (%.1f)" % mine)
	# Mini mines stay where they are laid (2026-10-30 user), even with the ship and other meteors about.
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 9)
	s.spawning = false; s.treasure_next = INF; s.elapsed = 300.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 560)
	var big: Dictionary = s.spawn_test_enemy(16, true)
	big.pos = Vector2(640, 260); big.entered = true
	var laid := {}
	var drift := 0.0
	for f in 900:
		s.advance_frame(1.0 / 60.0, Vector2(sin(f * 0.03), 0), s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
		for e: Dictionary in s.enemies:
			if not bool(e.get("infected_spawned_mine", false)): continue
			if not e.has("probe_id"): e.probe_id = laid.size(); laid[int(e.probe_id)] = Vector2(e.pos)
			drift = maxf(drift, Vector2(e.pos).distance_to(laid[int(e.probe_id)]))
	check(laid.size() > 0, "the infected 지뢰 lays mini mines (%d)" % laid.size())
	check(drift < 1.0, "mini mines stay where they are laid (max drift %.2f px)" % drift)
	print("INFECTED_GROWTH failures=%d" % failures)
	quit(1 if failures > 0 else 0)
