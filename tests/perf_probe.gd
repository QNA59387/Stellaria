extends SceneTree
## Performance probe (2026-10-22): runs the real run scene off screen under several loads and prints, per scenario, the average and
## worst cost of the simulation step (RunState.advance_frame, timed directly) and of a whole frame (process + draw, from
## Performance monitors and the frame delta). Start hidden:
##   godot --path . --no-window --resolution 1920x1080 --audio-driver Dummy --disable-vsync -s tests/perf_probe.gd [-- quick]
## (--no-window: no window is created, so the user's game keeps its focus; never a positioned window)

const FRAMES := 180

func _initialize() -> void: call_deferred("run")

var level := 0

func fresh() -> Node:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.max_hp = 1.0e9; s.hp = 1.0e9
	for i in 3: await process_frame
	if run.modal_kind != "": run._resume()
	# A fixed quality level while measuring (`-- quick low1` / `low2` for the low-spec levels).
	var world: Node = run.get_node("World")
	world.quality_auto = false
	world._set_quality(level)
	return run

func spawn_mix(s: RefCounted, count: int, kinds: Array) -> Array:
	var made: Array = []
	for i in count:
		var kind: int = kinds[i % kinds.size()]
		var e: Dictionary = s.spawn_enemy(Vector2(120 + (i % 10) * 110, 140 + (i / 10) * 110), kind)
		e.hp = 1.0e7; e.max_hp = 1.0e7; e.speed = 0.0; e.velocity = Vector2.ZERO
		made.append(e)
	return made

func measure(label: String, run: Node, setup: Callable) -> void:
	var s: RefCounted = run.state
	var sim: Array[float] = []
	var frame: Array[float] = []
	var draw_ms: Array[float] = []
	for i in FRAMES:
		setup.call(s, i)
		s.invincible = 1.0
		if run.modal_kind != "": run._resume()
		s.paused = false
		var t0 := Time.get_ticks_usec()
		s.advance_frame(1.0 / 60.0, Vector2(sin(i * 0.05), 0), Vector2(640, 200), true)
		sim.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		var f0 := Time.get_ticks_usec()
		await process_frame
		frame.append(float(Time.get_ticks_usec() - f0) / 1000.0)
		draw_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	var avg := func(a: Array[float]) -> float:
		var t := 0.0
		for v in a.slice(30): t += v
		return t / float(a.size() - 30)
	var worst := func(a: Array[float]) -> float:
		var w := 0.0
		for v in a.slice(30): w = maxf(w, v)
		return w
	print("PERF %-34s sim avg %6.2f ms max %6.2f | frame avg %6.2f ms max %6.2f | process %6.2f ms | enemies %d bullets %d hostile %d draw_calls %d" % [label, avg.call(sim), worst.call(sim), avg.call(frame), worst.call(frame), avg.call(draw_ms), s.enemies.size(), s.bullets.size(), s.hostile.size(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])

## The heavy scenarios only, with the section split and the frame time.
func quick() -> void:
	var kinds := [0, 1, 2, 4, 6, 8, 9, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 10]
	for burn: bool in [false, true]:
		var r := await fresh()
		var group := spawn_mix(r.state, 40, kinds)
		var w: Node = r.get_node("World")
		var label := "40 mixed" + (" burning" if burn else "")
		await measure(label, r, func(_s: RefCounted, _i: int) -> void:
			if burn:
				for e: Dictionary in group: e.burn_time = 3.0; e.burn = 1.0)
		await profile(label, r, w, func(_s: RefCounted, _i: int) -> void:
			if burn:
				for e: Dictionary in group: e.burn_time = 3.0; e.burn = 1.0)
		if OS.get_cmdline_user_args().has("still"):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("validation/20261022-perf-%s-q%d.png" % ["burning" if burn else "mixed", level])
		r.queue_free(); await process_frame
	# Shots: the player's guns at full and enemy shots raining (ring texture, multiline glow).
	var g := await fresh()
	spawn_mix(g.state, 30, kinds)
	g.state.stats.shots = 6.0; g.state.stats.rate = 3.0; g.state.stats.drone = 7.0; g.state.stats.orbit = 4.0
	var rain := func(s: RefCounted, i: int) -> void:
		for k in 4: s.hostile.append({"pos": Vector2(100 + (i * 37 + k * 211) % 1080, 90), "velocity": Vector2(0, 160), "damage": 0.0, "radius": 5.0, "age": 0.0, "source": 6})
	await measure("30 mixed + max guns", g, rain)
	await profile("30 mixed + max guns", g, g.get_node("World"), rain)
	if OS.get_cmdline_user_args().has("still"):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("validation/20261022-perf-guns-q%d.png" % level)
	g.queue_free(); await process_frame

## World drawing split into sections (World.perf), ms per frame over 60 frames.
func profile(label: String, run: Node, w: Node, setup: Callable) -> void:
	var s: RefCounted = run.state
	w.perf = {}
	w.perf_on = true
	for i in 60:
		setup.call(s, i)
		s.invincible = 1.0
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 200), false)
		await process_frame
	w.perf_on = false
	var parts: Array[String] = []
	for key: String in ["world", "body", "outline_flash", "bars", "status", "glow", "numbers", "contours", "rocks"]:
		parts.append("%s %.2f" % [key, float(w.perf.get(key, 0.0)) / 60.0 / 1000.0])
	var kinds_total := 0.0
	for key: String in w.perf:
		if key.begins_with("kind_"): kinds_total += float(w.perf[key])
	parts.append("enemy loop %.2f" % (kinds_total / 60.0 / 1000.0))
	parts.append("glow spots %d" % int(float(w.perf.get("glow_spots", 0.0)) / 60.0))
	parts.append("bar hit/miss %d/%d fire hit %d every %d" % [int(w.perf.get("bar_hit", 0.0)), int(w.perf.get("bar_miss", 0.0)), int(w.perf.get("fire_hit", 0.0)), int(w._body_every)])
	print("PROF %-26s %s  draw_calls %d" % [label, "  ".join(parts), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])

func run() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	if OS.get_cmdline_user_args().has("quick"):
		for at_level in ([0, 1, 2] if OS.get_cmdline_user_args().has("levels") else [0]):
			level = at_level
			print("QUALITY ", level)
			await quick()
		print("PERF_DONE")
		quit()
		return
	var all_kinds := [0, 1, 2, 4, 6, 8, 9, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 10]
	# 1. Empty field.
	var r := await fresh()
	await measure("empty", r, func(_s: RefCounted, _i: int) -> void: pass)
	r.queue_free(); await process_frame
	# 2. 20 ordinary meteors.
	r = await fresh(); spawn_mix(r.state, 20, [0, 1, 2])
	await measure("20 ordinary", r, func(_s: RefCounted, _i: int) -> void: pass)
	r.queue_free(); await process_frame
	# 3. 40 mixed specials.
	r = await fresh(); spawn_mix(r.state, 40, all_kinds)
	await measure("40 mixed special", r, func(_s: RefCounted, _i: int) -> void: pass)
	r.queue_free(); await process_frame
	# 4. 40 mixed, all frozen (ice coats).
	r = await fresh(); spawn_mix(r.state, 40, all_kinds)
	await measure("40 mixed + 절대영도 ice", r, func(s: RefCounted, _i: int) -> void: s.ult_freeze = 5.0)
	r.queue_free(); await process_frame
	# 5. 40 mixed, all burning (fire coats).
	r = await fresh()
	var burning := spawn_mix(r.state, 40, all_kinds)
	await measure("40 mixed burning", r, func(_s: RefCounted, _i: int) -> void:
		for e: Dictionary in burning: e.burn_time = 3.0; e.burn = 1.0)
	r.queue_free(); await process_frame
	# 6. Heavy fire: max shots, drones, many hostile shots.
	r = await fresh(); spawn_mix(r.state, 30, all_kinds)
	r.state.stats.shots = 6.0; r.state.stats.rate = 3.0; r.state.stats.drone = 7.0; r.state.stats.orbit = 4.0
	await measure("30 mixed + max guns", r, func(s: RefCounted, i: int) -> void:
		for k in 4: s.hostile.append({"pos": Vector2(100 + (i * 37 + k * 211) % 1080, 90), "velocity": Vector2(0, 160), "damage": 0.0, "radius": 5.0, "age": 0.0, "source": 6}))
	r.queue_free(); await process_frame
	# 7. Comets with long trails.
	r = await fresh(); var comets := spawn_mix(r.state, 6, [20])
	for c: Dictionary in comets: c.speed = 120.0
	await measure("6 comets with trails", r, func(_s: RefCounted, _i: int) -> void: pass)
	r.queue_free(); await process_frame
	# 8. Final boss evolved (wide field) with patterns.
	r = await fresh()
	var s8: RefCounted = r.state
	s8.mid_boss_spawned = true
	var boss: Dictionary = s8.BossFlow.begin(s8, 14)
	s8.boss_intro = 0.0
	boss.bar = 2; boss.evolved = true; boss.phase = 3; boss.evolve = 0.0
	s8.field = s8.WIDE_FIELD
	spawn_mix(s8, 20, all_kinds)
	await measure("evolved final boss + 20 mixed", r, func(_s: RefCounted, _i: int) -> void: pass)
	r.queue_free(); await process_frame
	# Per kind: 12 of one kind, world sections in ms per frame.
	for kind: int in all_kinds + [5, 7, 12, 26]:
		r = await fresh()
		var group := spawn_mix(r.state, 12, [kind])
		var w: Node = r.get_node("World")
		await profile("kind %d x12" % kind, r, w, func(_s: RefCounted, _i: int) -> void: pass)
		await profile("kind %d x12 burning" % kind, r, w, func(_s: RefCounted, _i: int) -> void:
			for e: Dictionary in group: e.burn_time = 3.0; e.burn = 1.0)
		r.queue_free(); await process_frame
	print("PERF_DONE")
	quit()
