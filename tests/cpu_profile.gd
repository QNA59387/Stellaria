extends SceneTree
## Where the CPU time of a frame goes (2026-10-23, the school laptop's bottleneck hunt).
##   godot --path . --no-window --resolution 1920x1080 --disable-vsync -s res://tests/cpu_profile.gd -- <ship> <crowd|mid|final|final3>
## The run's own physics and process are switched off and driven here, each timed: the simulation (RunState.advance_frame), the run
## screen's _process (HUD), the world's drawing (World.perf sections) and every other node's _process, plus the engine's frame.
var run: Node
var world: Node
var frames := 0
var start_at := -1
var mode := "crowd"
var sums := {}
var n := 0
var last := 0
var wsums := {}
var _seen := {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var app = root.get_node("App")
	app.selected_ship = args[0] if args.size() > 0 else "titan"
	app.graphics = "high"
	app.show_fps = true # World.perf_on follows it
	mode = args[1] if args.size() > 1 else "crowd"
	seed(12345) # the same crowd every time, so before/after runs compare (2026-10-29)
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)

func _add(key: String, usec: int) -> void:
	sums[key] = float(sums.get(key, 0.0)) + float(usec) / 1000.0

func _process(dt: float) -> bool:
	frames += 1
	Engine.max_fps = 0
	if run == null or not ("state" in run): return false
	var s = run.state
	s.invincible = 99.0
	if frames == 5:
		run.set_physics_process(false)
		world = run.get_node_or_null("World")
		s.elapsed = 400.0
		if mode == "mid": s.elapsed = 119.0
		elif mode in ["final", "final3"]: s.mid_boss_spawned = true; s.final_due = s.elapsed + 1.0
		else: s.mid_boss_spawned = true; s.final_due = -1
		for i in 12: s.xp += s.next_xp * 2
	if frames < 5: return false
	if mode == "crowd":
		while s.has_spawn_slot(): s.spawn_enemy()
		for kind in [6, 9, 15, 16, 17, 18, 21, 23, 20, 20]:
			if s.enemies.size() < 28: s.spawn_enemy(Vector2.INF, kind)
	if mode == "normal":
		# Like ordinary play (2026-10-29): ten meteors of mixed kinds, the ship firing.
		s.spawning = false
		var kinds := [0, 1, 2, 6, 9, 16, 18, 20, 21, 23]
		while s.enemies.size() < 10: s.spawn_enemy(Vector2.INF, kinds[s.enemies.size()])
		for e: Dictionary in s.enemies: e.hp = maxf(float(e.hp), 1e9); e.max_hp = maxf(float(e.max_hp), 1e9)
		# Being shot: like play, a few meteors are mid-flash at any moment (the flash path redraws and traces the body).
		if world != null:
			for k in s.enemies.size():
				if (frames + k * 7) % 20 == 0: world.hit_glow[int(s.enemies[k].id)] = world.FLASH_TIME
	if not s.cards.is_empty(): s.choose_card(0)
	if s.has_method("perk_choices") and not s.perk_choices().is_empty(): s.take_perk(0)
	if mode == "final3":
		var final_boss: Dictionary = s.BossFlow.current(s)
		if not final_boss.is_empty() and not bool(final_boss.get("evolved", false)): final_boss.hp = 0.0
	# The simulation, timed (the run's physics is off).
	var t := Time.get_ticks_usec()
	s.advance_frame(1.0 / 60.0, Vector2(sin(frames * 0.03), cos(frames * 0.02)) * 0.6, s.player + Vector2(0, -300), true)
	if s.prof_on: s._prof_mark("")
	var sim := Time.get_ticks_usec() - t
	var ready: bool = frames >= 150 and (mode not in ["mid", "final", "final3"] or s.BossFlow.fighting(s))
	if ready and mode == "final3":
		var final_boss: Dictionary = s.BossFlow.current(s)
		ready = not final_boss.is_empty() and bool(final_boss.get("evolved", false)) and float(final_boss.get("evolve", 1.0)) <= 0.0
	if start_at < 0 and ready:
		start_at = frames
		if world: world.perf = {}
		s.prof_on = true; s.prof = {}
		sums = {}
	if frames > 3000 and start_at < 0:
		print("BOSS never appeared"); quit(); return false
	var now := Time.get_ticks_usec()
	if start_at > 0 and frames > start_at:
		_add("frame (wall)", now - last)
		_add("simulation (advance_frame)", sim)
		_add("render CPU (canvas cull and batching)", int(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) * 1000.0))
		_add("render GPU", int(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()) * 1000.0))
		_add("script process+draw (TIME_PROCESS)", int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0))
		_add("objects", int(Performance.get_monitor(Performance.OBJECT_COUNT)) * 1000)
		_add("canvas items drawn", int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)) * 1000)
		_add("primitives", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) * 1000)
		n += 1
		# World section times are summed here every frame (2026-10-29): the world empties its own table every half second
		# for the overlay and the recorder, so reading it once at the end counted only the last half second.
		if world:
			for k: String in world.perf:
				var was: float = float(_seen.get(k, 0.0))
				var cur: float = float(world.perf[k])
				wsums[k] = float(wsums.get(k, 0.0)) + (cur - was if cur >= was else cur)
			_seen = world.perf.duplicate()
	last = now
	if start_at > 0 and frames >= start_at + 300:
		print("SCENE %s ship %s enemies %d hostile %d bullets %d draw_calls %d" % [mode, String(s.ship_id), s.enemies.size(), s.hostile.size(), s.bullets.size(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
		var keys: Array = sums.keys(); keys.sort()
		for k: String in keys: print("  %-44s %6.2f ms/frame" % [k, float(sums[k]) / n])
		for k: String in s.prof:
			var v := float(s.prof[k]) / 1000.0 / n
			if v >= 0.03: print("  sim.%-40s %6.2f ms/frame" % [k, v])
		if world:
			var wk: Array = wsums.keys(); wk.sort()
			for k: String in wk:
				var v := float(wsums[k]) / 1000.0 / n
				if v >= 0.05: print("  world.%-38s %6.2f ms/frame" % [k, v])
		# Who the canvas items and processing nodes are.
		var by := {}
		var processing := {}
		var stack: Array = [root]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			for child in node.get_children(): stack.append(child)
			var script: Script = node.get_script()
			var key: String = (script.resource_path.get_file() if script != null and script.resource_path != "" else node.get_class())
			if node is CanvasItem and (node as CanvasItem).is_visible_in_tree(): by[key] = int(by.get(key, 0)) + 1
			if node.is_processing() or node.is_physics_processing(): processing[key] = int(processing.get(key, 0)) + 1
		var rows: Array = by.keys(); rows.sort_custom(func(a, b): return by[a] > by[b])
		print("VISIBLE CANVAS ITEMS (top):")
		for k in rows.slice(0, 15): print("  %-40s %d" % [k, by[k]])
		var prow: Array = processing.keys(); prow.sort_custom(func(a, b): return processing[a] > processing[b])
		print("PROCESSING NODES (top):")
		for k in prow.slice(0, 15): print("  %-40s %d" % [k, processing[k]])
		quit()
	return false
