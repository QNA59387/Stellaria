extends SceneTree
## Rendering performance of the real game scene.
##   godot --path . --disable-vsync -s res://tests/perf.gd -- <ship> <elapsed> <high|low|auto> [mid|final|crowd]
## 2026-10-23: the 60 fps cap is lifted while measuring (otherwise every scene read 16.7 ms), GPU time is measured, "crowd" fills
## the field (10 ordinary + 10 minions + special kinds), and the boss scenes wait until the boss is really fighting.
var run: Node
var frames := 0
var times: Array[float] = []
var gpu: Array[float] = []
var last := 0
var world
var proc_sum := 0.0
var n := 0
var start_at := -1
var mode := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var app = root.get_node("App")
	app.selected_ship = args[0] if args.size() > 0 else "flare"
	app.graphics = (args[2] if args.size() > 2 else "high")
	mode = args[3] if args.size() > 3 else ""
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)

func _process(_dt: float) -> bool:
	frames += 1
	Engine.max_fps = 0 # App sets 60; lifted for the measurement
	if run == null or not ("state" in run): return false
	var s = run.state
	s.invincible = 99.0
	if frames == 5:
		s.elapsed = float(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 400.0
		if mode == "mid": s.elapsed = 119.0
		elif mode == "final": s.mid_boss_spawned = true; s.final_due = s.elapsed + 1.0
		else: s.mid_boss_spawned = true; s.final_due = -1
		world = run.get_node_or_null("World")
		for i in 12: s.xp += s.next_xp * 2
	if mode == "crowd" and frames > 5:
		while s.has_spawn_slot(): s.spawn_enemy()
		for kind in [6, 9, 15, 16, 17, 18, 21, 23]:
			if s.enemies.size() < 28: s.spawn_enemy(Vector2.INF, kind)
	if not s.cards.is_empty(): s.choose_card(0)
	if "perk_choices" in s and s.has_method("take_perk") and not s.perk_choices().is_empty(): s.take_perk(0)
	# Start measuring once the scene is what it should be: the boss up for the boss scenes, else after 150 frames.
	var ready: bool = frames >= 150 and (mode not in ["mid", "final"] or s.BossFlow.fighting(s))
	if start_at < 0 and ready:
		start_at = frames
		if world: world.perf_on = true; world.perf = {}
	if frames > 3000 and start_at < 0:
		print("BOSS never appeared"); quit(); return false
	var now := Time.get_ticks_usec()
	if start_at > 0 and frames > start_at:
		times.append((now - last) / 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		proc_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		n += 1
	last = now
	if start_at > 0 and frames >= start_at + 300:
		times.sort(); gpu.sort()
		var avg := 0.0
		for t in times: avg += t
		avg /= times.size()
		var gavg := 0.0
		for g in gpu: gavg += g
		gavg /= gpu.size()
		print("SCENE %s BOSS %s " % [mode if mode != "" else "late", str(s.BossFlow.fighting(s))], "FRAME avg=%.1fms (%.0f fps) p95=%.1f | GPU avg=%.2fms p95=%.2f | CPU process=%.2fms | draw_calls=%d enemies=%d hostile=%d quality=%d" % [avg, 1000.0 / avg, times[int(times.size() * 0.95)], gavg, gpu[int(gpu.size() * 0.95)], proc_sum / n, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), s.enemies.size(), s.hostile.size(), int(world.quality) if world else -1])
		quit()
	return false
