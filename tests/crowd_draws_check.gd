extends SceneTree
## Draw calls a crowd adds, part by part (not in the suite).
func _initialize() -> void: call_deferred("go")
func wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until: await process_frame
func draws() -> float:
	var total := 0.0
	for i in 20:
		await process_frame
		total += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	return total / 20.0
func go() -> void:
	root.get_node("App").ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await wait(1.0)
	var s = run.state
	s.spawning = false; s.enemies.clear(); s.invincible = 1e9
	await wait(0.3)
	var empty := await draws()
	for i in 12:
		var e: Dictionary = s.spawn_enemy(Vector2(250 + (i % 6) * 150, 200 + (i / 6) * 150), [6, 7, 8, 9, 10, 20, 23, 21, 17, 18, 22, 25][i])
		e.speed = 0.0; e.attack = 999.0; e.hp = 1e6; e.max_hp = 1e6
	await wait(1.0)
	var full := await draws()
	root.get_texture().get_image().save_png("res://validation/crowd_special_after.png")
	print("CROWD empty=%.0f twelve=%.0f per_meteor=%.1f" % [empty, full, (full - empty) / 12.0])
	var world: Node = run.get_node("World")
	for skip: String in ["bars", "status"]:
		world.bench_skip = [skip]
		print("CROWD no_%s -%.0f" % [skip, full - await draws()])
	world.bench_skip = []
	for layer_name: String in ["Glow", "GlowBack", "Rocks", "Edges", "Names", "Contours"]:
		var layer: CanvasItem = world.get_node_or_null(layer_name)
		if layer == null: continue
		layer.visible = false
		print("CROWD no_%s -%.0f" % [layer_name, full - await draws()])
		layer.visible = true
	var hidden := 0
	for child: Node in world.get_children():
		if child is Node2D and String(child.name).begins_with("@"): (child as CanvasItem).visible = false; hidden += 1
	print("CROWD no_bodynodes(%d) -%.0f" % [hidden, full - await draws()])
	quit()
