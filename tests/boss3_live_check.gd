extends SceneTree
## The final boss's third phase fighting for real (patterns, shots, hazards), the run scene drawing it; per-section times and the
## frame (not in the suite). Silent, no focus, uncapped.
func _initialize() -> void: call_deferred("go")
func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	Engine.max_fps = 0
	var app := root.get_node("App"); app.ask_start_upgrade = false; app.graphics = "high"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 4: await process_frame
	Engine.max_fps = 0
	var s = run.state
	s.spawning = false; s.treasure_next = INF; s.invincible = 1e9; s.max_hp = 1e9; s.hp = 1e9; s.elapsed = 400.0
	s.enemies.clear()
	s.mid_boss_spawned = true
	var b: Dictionary = s.BossFlow.begin(s, 14)
	b.bar = 2; b.phase = 3; b.evolved = true; b.hp = 1e9; b.max_hp = 1e9
	var w: Node = run.get_node("World"); w.quality_auto = false; w._set_quality(0)
	for i in 600:
		await process_frame
		s.invincible = 1e9; s.hp = s.max_hp
	var prims := func() -> int:
		var total := 0
		for f in 10:
			await process_frame
			total += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		return total / 10
	var full: int = await prims.call()
	var parts := "full=%d" % full
	for skip: String in ["hazards", "overlay"]:
		w.bench_skip = [skip]
		parts += " no_%s=-%d" % [skip, full - await prims.call()]
	w.bench_skip = []
	for c: Node in w.get_children():
		if c is CanvasItem and (c as CanvasItem).visible and not String(c.name).begins_with("@"):
			(c as CanvasItem).visible = false
			var d: int = full - await prims.call()
			(c as CanvasItem).visible = true
			if d > 400: parts += " %s=-%d" % [c.name, d]
	var hud: CanvasItem = run.get_node("HUD").get_child(0)
	hud.visible = false
	parts += " HUD=-%d" % (full - await prims.call())
	hud.visible = true
	print("BOSS3 layers ", parts)
	var TB = load("res://scripts/ui/tri_batch.gd")
	TB.trace = {}; TB.tracing = true
	for i in 30: await process_frame
	TB.tracing = false
	var tr: Array = []
	var traced := 0
	for k: String in TB.trace: tr.append([int(TB.trace[k]) / 30, k]); traced += int(TB.trace[k]) / 30
	tr.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
	print("BOSS3 traced tris/frame=%d top: %s" % [traced, str(tr.slice(0, 10))])
	s.prof = {}; s.prof_on = true; w.perf = {}; w.perf_on = true
	var by_move := {}
	var t0 := Time.get_ticks_usec()
	var frames := 0
	var worst := 0.0
	var last := t0
	while Time.get_ticks_usec() - t0 < 25000000:
		await process_frame
		s.invincible = 1e9; s.hp = s.max_hp
		var now := Time.get_ticks_usec()
		var ms := float(now - last) / 1000.0
		worst = maxf(worst, ms)
		var mv := str(b.get("move", -1))
		var agg: Array = by_move.get(mv, [0, 0.0, 0.0, 0])
		agg[0] += 1; agg[1] += ms; agg[2] = maxf(agg[2], ms); agg[3] = maxi(agg[3], int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		by_move[mv] = agg
		last = now
		frames += 1
	s.prof_on = false; w.perf_on = false
	var rows: Array = []
	for k: String in s.prof: rows.append([float(s.prof[k]) / frames / 1000.0, "sim:" + k])
	for k: String in w.perf:
		if not k.begins_with("sec_") and k != "glow_spots": rows.append([float(w.perf[k]) / frames / 1000.0, "draw:" + k])
	rows.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
	var top := ""
	for r: Array in rows.slice(0, 12): top += "%s=%.3f " % [r[1], r[0]]
	print("BOSS3 state pos=%s move=%s warn=%s screen=%s intro=%s enemies=%d" % [b.pos, b.get("move"), b.get("warning"), b.get("screen_time"), s.get("boss_intro"), s.enemies.size()])
	for mv in by_move: print("BOSS3 move %s frames=%d avg=%.2f worst=%.2f maxprims=%d" % [mv, by_move[mv][0], by_move[mv][1] / by_move[mv][0], by_move[mv][2], by_move[mv][3]])
	print("BOSS3 frame=%.3f worst=%.2f hostile=%d zones=%d waves=%d prims=%d | %s" % [25000.0 / frames, worst, s.hostile.size(), s.boss_zones.size(), s.boss_waves.size(), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), top])
	quit()
