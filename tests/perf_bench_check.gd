extends SceneTree
## Repeatable frame-time bench (not in the suite): the final boss's phase 3, the dimension chasers with a crowd, and a plain crowd,
## each measured for a few seconds with the world's section timers. Run with a window (draw time needs rendering):
##   godot --path . --position 9000,9000 -s res://tests/perf_bench_check.gd
var run: Node
func _initialize() -> void: call_deferred("go")
func wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until: await process_frame
func measure(label: String, seconds: float) -> void:
	var world: Node = run.get_node("World")
	world.perf_on = true
	world.perf.clear()
	var frames := 0
	var process := 0.0
	var draws := 0.0
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		run.state.invincible = 1e9; run.state.hp = run.state.max_hp
		frames += 1
		process += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var rows: Array = []
	for key: String in world.perf:
		if key.begins_with("sec_") or key in ["glow_spots"]: continue
		rows.append([float(world.perf[key]) / 1000.0 / float(frames), key])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var top := ""
	for r: Array in rows.slice(0, 7): top += "%s %.2f  " % [r[1], r[0]]
	print("BENCH %s fps=%.0f frames=%d process=%.2fms draws=%.0f en=%d shots=%d | %s" % [label, frames / seconds, frames, process / frames, draws / frames, run.state.enemies.size(), run.state.hostile.size(), top])
	world.perf_on = false
func go() -> void:
	var app := root.get_node("App")
	app.ask_start_upgrade = false
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await wait(0.5)
	var s = run.state
	s.spawning = false
	await measure("empty", 2.0)
	# 1. a plain crowd of 20.
	for i in 20: s.spawn_enemy(Vector2(200 + (i % 10) * 90, 120 + (i / 10) * 120), [0, 1, 2, 6, 7, 8, 9, 10, 20, 23][i % 10])
	await wait(1.5)
	await measure("crowd20", 4.0)
	s.enemies.clear(); s.hostile.clear()
	# 2. the final boss in phase 3.
	var e: Dictionary = s.BossFlow.begin(s, 14)
	e.phase = 3; e.bar = 2
	await wait(6.0)
	await measure("final_p3", 4.0)
	var world: Node = run.get_node("World")
	for skip: String in ["hazards", "overlay"]:
		world.bench_skip = [skip]
		await measure("p3_no_" + skip, 2.0)
	world.bench_skip = []
	for layer_name: String in ["Glow", "GlowBack", "Rocks", "Edges", "Names", "HitNumbers"]:
		var layer: CanvasItem = world.get_node_or_null(layer_name)
		if layer == null: continue
		layer.visible = false
		await measure("p3_no_" + layer_name, 2.0)
		layer.visible = true
	for child: Node in world.get_children():
		if child.get_class() == "Node2D" and child.get_script() != null and child.name.begins_with("@"): (child as CanvasItem).visible = false
	await measure("p3_no_bodynodes", 2.0)
	var hud: Node = run.get_node("HUD")
	for node: Node in hud.get_children():
		if node is CanvasItem and (node as CanvasItem).visible:
			(node as CanvasItem).visible = false
			await measure("hud_hide_" + String(node.name), 1.0)
			(node as CanvasItem).visible = true
	print("BENCH done")
	quit()
