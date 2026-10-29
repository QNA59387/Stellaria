extends SceneTree
## Deterministic render bottleneck probe. The simulation is stopped after setup so every scenario keeps the same object counts.
## Run with a real renderer (not --headless):
## godot --path . --no-window --audio-driver Dummy --disable-vsync --position 9000,9000 -s tests/perf_bottleneck_probe.gd

const WARMUP := 90
const FRAMES := 360
const MIXED_KINDS := [0, 1, 2, 4, 6, 8, 9, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25]

func _initialize() -> void:
	call_deferred("run_probe")

func fresh() -> Node:
	var app := root.get_node("App")
	app.selected_ship = "orion"
	app.graphics = "high"
	app.perf_record = false
	app.ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	for _i in 4: await process_frame
	if run.modal_kind != "": run._resume()
	var state: RefCounted = run.state
	state.spawning = false
	state.treasure_next = INF
	state.max_hp = 1.0e9
	state.hp = state.max_hp
	state.enemies.clear()
	state.hostile.clear()
	state.bullets.clear()
	state.gems.clear()
	var world: Node = run.get_node("World")
	world.quality_auto = false
	world._set_quality(0)
	return run

func add_enemies(state: RefCounted, count: int, kinds: Array) -> void:
	for i in count:
		var enemy: Dictionary = state.spawn_enemy(Vector2(130 + (i % 10) * 105, 150 + (i / 10) * 150), int(kinds[i % kinds.size()]))
		enemy.hp = 1.0e8
		enemy.max_hp = enemy.hp
		enemy.speed = 0.0
		enemy.velocity = Vector2.ZERO
		enemy.warning = 0.0
		enemy.laser = 0.0
		enemy.dash = 0.0

func add_final_boss(state: RefCounted) -> void:
	state.mid_boss_spawned = true
	var boss: Dictionary = state.BossFlow.begin(state, 14)
	state.boss_intro = 0.0
	boss.bar = 2
	boss.evolved = true
	boss.phase = 3
	boss.evolve = 0.0
	boss.speed = 0.0
	boss.velocity = Vector2.ZERO
	boss.warning = 0.0
	boss.move = 0
	state.field = state.WIDE_FIELD

func add_hostile(state: RefCounted, count: int) -> void:
	for i in count:
		state.hostile.append({"pos": Vector2(90 + (i % 11) * 110, 120 + (i / 11) * 120), "velocity": Vector2.ZERO,
			"damage": 0.0, "radius": 5.0, "age": 0.3, "source": 14})

func percentile(sorted: Array[float], share: float) -> float:
	return sorted[clampi(ceili(float(sorted.size()) * share) - 1, 0, sorted.size() - 1)]

func measure(label: String, run: Node, warmup: int = WARMUP, sample_frames: int = FRAMES) -> void:
	Engine.max_fps = 0
	var world: Node = run.get_node("World")
	for _i in warmup: await process_frame
	world.perf = {}
	world.perf_on = true
	var frame_ms: Array[float] = []
	var process_ms: Array[float] = []
	var physics_ms: Array[float] = []
	var gpu_ms: Array[float] = []
	for _i in sample_frames:
		var before := Time.get_ticks_usec()
		await process_frame
		frame_ms.append(float(Time.get_ticks_usec() - before) / 1000.0)
		process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		physics_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	world.perf_on = false
	frame_ms.sort()
	process_ms.sort()
	physics_ms.sort()
	gpu_ms.sort()
	var avg := func(values: Array[float]) -> float:
		var total := 0.0
		for value: float in values: total += value
		return total / float(values.size())
	var sections: Array = []
	for key: String in world.perf:
		sections.append([key, float(world.perf[key]) / float(sample_frames) / 1000.0])
	sections.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	var top: Array[String] = []
	for i in mini(12, sections.size()): top.append("%s=%.3f" % [sections[i][0], sections[i][1]])
	print("BOTTLENECK %s objects[e=%d h=%d b=%d] frame avg=%.3f p95=%.3f p99=%.3f process avg=%.3f p95=%.3f physics=%.3f gpu=%.3f draws=%d" % [
		label, run.state.enemies.size(), run.state.hostile.size(), run.state.bullets.size(), avg.call(frame_ms), percentile(frame_ms, 0.95),
		percentile(frame_ms, 0.99), avg.call(process_ms), percentile(process_ms, 0.95), avg.call(physics_ms), avg.call(gpu_ms),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	print("PRIMS %s primitives=%d objects=%d" % [label, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
	print("SECTIONS %s %s" % [label, " ".join(top)])

func scenario(label: String, setup: Callable, warmup: int = WARMUP, sample_frames: int = FRAMES) -> void:
	var run: Node = await fresh()
	setup.call(run.state)
	await measure(label, run, warmup, sample_frames)
	run.queue_free()
	await process_frame

func run_probe() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	Engine.max_fps = 0 # no frame cap: costs below 4.2 ms (240 fps) must show (2026-10-30)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if OS.get_cmdline_user_args().has("kinds"):
		for kind: int in MIXED_KINDS:
			await scenario("kind_%02d_x20" % kind, func(state: RefCounted) -> void: add_enemies(state, 20, [kind]), 30, 120)
		print("BOTTLENECK_KINDS_DONE")
		quit()
		return
	await scenario("empty", func(_state: RefCounted) -> void: pass)
	await scenario("ordinary40", func(state: RefCounted) -> void: add_enemies(state, 40, [0, 1, 2]))
	await scenario("mixed40", func(state: RefCounted) -> void: add_enemies(state, 40, MIXED_KINDS))
	await scenario("final3", func(state: RefCounted) -> void: add_final_boss(state))
	await scenario("final3_hostile55", func(state: RefCounted) -> void: add_final_boss(state); add_hostile(state, 55))
	print("BOTTLENECK_DONE")
	quit()
