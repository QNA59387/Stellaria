extends SceneTree
## Primitive counts of the final boss fight by layer and HUD part (not in the suite).
func _initialize() -> void: call_deferred("go")
func prims() -> int:
	var t := 0
	for f in 8:
		await process_frame
		t += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	return t / 8
func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var app := root.get_node("App"); app.ask_start_upgrade = false; app.graphics = "high"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 4: await process_frame
	var s = run.state
	s.spawning = false; s.treasure_next = INF; s.invincible = 1e9; s.max_hp = 1e9; s.hp = 1e9; s.elapsed = 400.0
	s.enemies.clear(); s.mid_boss_spawned = true
	var b: Dictionary = s.BossFlow.begin(s, 14)
	b.bar = 2; b.phase = 3; b.evolved = true; b.hp = 1e9; b.max_hp = 1e9
	var w: Node = run.get_node("World"); w.quality_auto = false; w._set_quality(0)
	for i in 400: await process_frame
	pass # live: the fight keeps going
	var full: int = await prims()
	var out := "full=%d" % full
	for c: Node in w.get_children():
		if String(c.name).begins_with("@") and (c as CanvasItem).visible:
			(c as CanvasItem).visible = false
			out += " body(%s)=-%d" % [c.name, full - await prims()]
			(c as CanvasItem).visible = true
	for layer in ["Glow", "GlowBack", "Edges", "Rocks", "Names", "HitNumbers", "Contours"]:
		var n: CanvasItem = w.get_node_or_null(layer)
		if n == null: continue
		n.visible = false; out += " %s=-%d" % [layer, full - await prims()]; n.visible = true
	for skip in ["hazards", "overlay"]:
		w.bench_skip = [skip]; out += " %s=-%d" % [skip, full - await prims()]
	w.bench_skip = []
	var hud: CanvasItem = run.get_node("HUD").get_child(0)
	for c: Node in hud.get_children():
		if c is CanvasItem and (c as CanvasItem).visible:
			(c as CanvasItem).visible = false
			var d: int = full - await prims()
			(c as CanvasItem).visible = true
			if d > 150: out += " hud:%s(%s)=-%d" % [c.name, c.get_script().resource_path.get_file() if c.get_script() else c.get_class(), d]
	hud.visible = false; out += " HUD=-%d" % (full - await prims()); hud.visible = true
	print("BP ", out)
	var TB = load("res://scripts/ui/tri_batch.gd")
	TB.trace = {}; TB.tracing = true
	for i in 10: await process_frame
	TB.tracing = false
	var rows: Array = []
	for k: String in TB.trace: if k.begins_with("bar"): rows.append([int(TB.trace[k]) / 10, k])
	rows.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
	print("BT ", rows.slice(0, 12))
	quit()
