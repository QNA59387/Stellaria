extends SceneTree
## Deterministic CPU/render comparison, not a target-laptop FPS claim.
## Run after App._ready; the older cpu_profile selected the ship before settings loaded.
## Rendered: --audio-driver Dummy --disable-vsync --fixed-fps 60 --resolution 1280x720
## Headless is supported but cannot measure rendering/GPU cost.
const WARMUP := 90
const SAMPLES := 300
var run: Node
var failures := 0

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	var app = root.get_node("App")
	app.graphics = "high"
	app.show_fps = true
	app.perf_record = false
	app.tutorial_mode = false
	app.ask_start_upgrade = false
	app.selected_ship = "flare"
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for mode: String in ["normal", "final3"]:
		for ring: bool in [false, true]:
			app.start_upgrade = "su_flare_ring" if ring else ""
			await scenario(mode, ring)
	# Worst Flare interaction requested by the user: 360 flame with both returning and wall reflection.
	app.start_upgrade = "su_flare_ring"
	await scenario("normal", true, true)
	print("PERF_MATRIX failures=%d renderer=%s" % [failures, DisplayServer.get_name()])
	quit(1 if failures else 0)

func scenario(mode: String, ring: bool, combined_perks: bool = false) -> void:
	seed(12345)
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	run.set_physics_process(false)
	var s = run.state
	s.rng.seed = 12345
	var world = run.get_node("World")
	# Prevent diagnostic half-second resets; read the exact draw accumulators ourselves.
	world.perf_on = true
	var sums := {}
	var samples := []
	var hostile_peak := 0
	var flames_peak := 0
	var draws := 0.0
	s.spawning = false
	s.mid_boss_spawned = true
	s.final_due = -1.0
	s.next_xp = 1e12
	s.elapsed = 370.0
	s.player = Vector2(640, 430)
	if combined_perks:
		s.stats["perk_boomerang"] = 1.0
		s.stats["perk_bounce"] = 1.0
	if mode == "final3":
		var boss: Dictionary = s.BossFlow.begin(s, 14)
		boss.bar = 2
		boss.evolved = true
		boss.evolve = 0.0
		boss.phase = 3
		boss.pos = Vector2(640, 230)
		boss.p3_time = 0.0
		s.field = s.WIDE_FIELD
		s.boss_intro = 0.0
	else:
		var kinds := [0, 1, 2, 6, 9, 17, 18, 20, 21, 23]
		for i in 20:
			s.spawn_enemy(Vector2(640, 360) + Vector2.from_angle(i * TAU / 20.0) * 220.0, kinds[i % kinds.size()])
	for enemy: Dictionary in s.enemies:
		enemy.hp = 1e9
		enemy.max_hp = 1e9
	s.paused = false
	if s.ship_id != "flare" or s.start_upgrade != ("su_flare_ring" if ring else ""):
		push_error("Benchmark setup did not select the requested Flare build")
		failures += 1
	var last := Time.get_ticks_usec()
	for frame in WARMUP + SAMPLES:
		# Include a real projectile pattern and an area-pattern telegraph in every run.
		if mode == "final3" and frame in [0, 240]:
			var boss: Dictionary = s.BossFlow.current(s)
			s.BossFlow.BossMoves.begin(s, boss, 4 if frame == 0 else 6)
		world.perf.clear()
		# Publishing resets perf on a clock, so isolate that clock from the sampled frames.
		world.set("_diag_wait", 100000.0)
		s.invincible = 99.0
		var t := Time.get_ticks_usec()
		s.advance_frame(1.0 / 60.0, Vector2(sin(frame * 0.03), cos(frame * 0.02)) * 0.5, Vector2(640, 230), true)
		var logic := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		run._update_camera(1.0 / 60.0)
		run._step_xp(1.0 / 60.0)
		run._update_hud()
		var hud := Time.get_ticks_usec() - t
		await process_frame
		var now := Time.get_ticks_usec()
		if frame >= WARMUP:
			samples.append(float(now - last) / 1000.0)
			add(sums, "logic", logic / 1000.0)
			add(sums, "hud", hud / 1000.0)
			add(sums, "engine_process", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			add(sums, "render_cpu", RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
			add(sums, "render_gpu", RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			for key: String in world.perf:
				if key not in ["glow_spots", "bar_hit", "bar_miss", "fire_hit"]: add(sums, "draw." + key, float(world.perf[key]) / 1000.0)
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			hostile_peak = maxi(hostile_peak, s.hostile.size())
			flames_peak = maxi(flames_peak, s.flame_puffs.size())
		last = now
	if s.paused or not s.cards.is_empty() or s.over:
		push_error("Benchmark stopped simulating")
		failures += 1
	if mode == "final3" and hostile_peak == 0:
		push_error("Final3 benchmark never produced hostile projectiles")
		failures += 1
	samples.sort()
	var result := {"mode": mode, "ring": ring, "combined_perks": combined_perks, "ship": s.ship_id, "enemies": s.enemies.size(), "hostile_peak": hostile_peak, "flames_peak": flames_peak, "draw_calls": snappedf(draws / SAMPLES, 0.1), "wall_p50_ms": samples[SAMPLES / 2], "wall_p95_ms": samples[int(SAMPLES * 0.95)], "ms_per_frame": {}}
	for key: String in sums: result.ms_per_frame[key] = snappedf(float(sums[key]) / SAMPLES, 0.001)
	print("PERF_CASE ", JSON.stringify(result))
	run.queue_free()
	await process_frame
	await process_frame

func add(sums: Dictionary, key: String, value: float) -> void:
	sums[key] = float(sums.get(key, 0.0)) + value
