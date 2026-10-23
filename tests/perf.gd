extends SceneTree
var run: Node
var frames := 0
var times: Array[float] = []
var last := 0
var world
var label := ""
var proc_sum := 0.0
var phys_sum := 0.0
var n := 0
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var app = root.get_node("App")
	app.selected_ship = args[0] if args.size() > 0 else "flare"
	app.graphics = (OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else "high")
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
func _process(dt: float) -> bool:
	frames += 1
	if run == null or not ("state" in run): return false
	var s = run.state
	s.invincible = 99.0
	if frames == 5:
		s.elapsed = float(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 400.0
		var mode: String = OS.get_cmdline_user_args()[3] if OS.get_cmdline_user_args().size() > 3 else ""
		if mode == "mid": s.elapsed = 119.0
		elif mode == "final": s.mid_boss_spawned = true; s.final_due = s.elapsed + 1.0
		else: s.mid_boss_spawned = true; s.final_due = -1
		world = run.get_node_or_null("World")
		for i in 12: s.xp += s.next_xp * 2
	if not s.cards.is_empty(): s.choose_card(0)
	if frames == 150 and world: world.perf_on = true; world.perf = {}; times.clear()
	var now := Time.get_ticks_usec()
	if last > 0 and frames > 150:
		times.append((now - last) / 1000.0)
		proc_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		phys_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		n += 1
	last = now
	if frames >= 450:
		times.sort()
		var avg := 0.0
		for t in times: avg += t
		avg /= times.size()
		print("BOSS %s " % str(s.BossFlow.fighting(s)), "FRAME avg=%.1fms p50=%.1f p95=%.1f enemies=%d hostile=%d bullets=%d" % [avg, times[times.size()/2], times[int(times.size()*0.95)], s.enemies.size(), s.hostile.size(), s.bullets.size()])
		print("CPU process=%.2fms physics=%.2fms" % [proc_sum / n, phys_sum / n])
		if world:
			var keys: Array = world.perf.keys(); keys.sort()
			for k in keys: print("  %s = %.2f ms/frame" % [k, float(world.perf[k]) / 1000.0 / 300.0])
		quit()
	return false
