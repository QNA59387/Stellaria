extends SceneTree
## Which painter lines make the most triangles per meteor kind (not in the suite; TriBatch.tracing).
func _initialize() -> void: call_deferred("go")
func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var TB = load("res://scripts/ui/tri_batch.gd")
	var app := root.get_node("App"); app.ask_start_upgrade = false; app.graphics = "high"
	for kind in [23, 17, 19, 24]:
		var run: Node = load("res://scenes/run.tscn").instantiate()
		root.add_child(run)
		for i in 4: await process_frame
		var s = run.state
		s.spawning = false; s.enemies.clear()
		var e: Dictionary = s.spawn_enemy(Vector2(640, 300), kind)
		e.hp = 1e8; e.max_hp = 1e8; e.speed = 0.0; e.velocity = Vector2.ZERO
		run.set_physics_process(false)
		for i in 6: await process_frame
		TB.trace = {}; TB.tracing = true
		for i in 10: await process_frame
		TB.tracing = false
		var rows: Array = []
		for k: String in TB.trace: rows.append([int(TB.trace[k]) / 10, k])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var total := 0
		for r: Array in rows: total += int(r[0])
		print("TR kind %d tris/frame=%d top: %s" % [kind, total, str(rows.slice(0, 8))])
		run.queue_free()
		await process_frame
	quit()
