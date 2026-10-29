extends SceneTree
## Game-logic cost per frame (headless, no drawing), by RunState section: a crowd of 40 mixed meteors that move, shoot and are shot,
## and the final boss phase 3. Fixed seed, invincible ship, 600 frames after 120 warm-up (not in the suite).
const State = preload("res://scripts/core/run_state.gd")
func _initialize() -> void: call_deferred("go")
func bench(label: String, setup: Callable) -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 77)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.invincible = 1e9; s.max_hp = 1e9; s.hp = 1e9
	s.elapsed = 200.0
	setup.call(s)
	for i in 120: s.advance_frame(1.0 / 60.0, Vector2(sin(i * 0.05), 0), s.player + Vector2(0, -300), true)
	s.prof = {}; s.prof_on = true
	var t0 := Time.get_ticks_usec()
	for i in 600:
		s.advance_frame(1.0 / 60.0, Vector2(sin(i * 0.05), cos(i * 0.03) * 0.3), s.player + Vector2(0, -300), true)
		for e: Dictionary in s.enemies: e.hp = maxf(float(e.hp), float(e.max_hp) * 0.5)
		if s.cards.size() > 0: s.cards.clear()
	s.prof_on = false
	var total := float(Time.get_ticks_usec() - t0) / 600.0 / 1000.0
	var rows: Array = []
	for k: String in s.prof: rows.append([float(s.prof[k]) / 600.0 / 1000.0, k])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var top := ""
	for r: Array in rows.slice(0, 9): top += "%s=%.3f " % [r[1], r[0]]
	print("SIM %s %.3f ms/frame en=%d shots=%d hostile=%d | %s" % [label, total, s.enemies.size(), s.bullets.size(), s.hostile.size(), top])
func go() -> void:
	var mixed := [0, 1, 2, 4, 6, 7, 8, 9, 10, 15, 17, 18, 19, 20, 21, 22, 23, 25]
	await bench("crowd40", func(s: RefCounted) -> void:
		for i in 40:
			var e: Dictionary = s.spawn_enemy(Vector2(120 + (i % 10) * 105, 80 + (i / 10) * 110), mixed[i % mixed.size()])
			e.hp = 1e6; e.max_hp = 1e6; e.entered = true)
	var AI = load("res://scripts/combat/meteor_ai.gd")
	AI.enabled = false
	await bench("crowd40_noAI", func(s: RefCounted) -> void:
		for i in 40:
			var e: Dictionary = s.spawn_enemy(Vector2(120 + (i % 10) * 105, 80 + (i / 10) * 110), mixed[i % mixed.size()])
			e.hp = 1e6; e.max_hp = 1e6; e.entered = true)
	AI.enabled = true
	await bench("final3", func(s: RefCounted) -> void:
		s.mid_boss_spawned = true
		var b: Dictionary = s.BossFlow.begin(s, 14)
		b.bar = 2; b.phase = 3; b.hp = 1e9; b.max_hp = 1e9; s.boss_intro = 0.0)
	quit()
