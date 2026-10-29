extends SceneTree
## The mine zone as the game draws it, at radius 80 and at 150, beside the ship for scale (not in the suite).
func _initialize() -> void: call_deferred("go")
func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var app := root.get_node("App"); app.ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 10: await process_frame
	run.state.spawning = false; run.state.player = Vector2(640, 600)
	var layer := Node2D.new()
	run.get_node("World").add_child(layer)
	layer.draw.connect(func() -> void:
		for spec: Array in [[Vector2(400, 330), 80.0], [Vector2(880, 330), 150.0]]:
			var at: Vector2 = spec[0]; var r: float = spec[1]
			layer.draw_circle(at, r, Color(0.27, 0.07, 0.41, 0.42))
			layer.draw_circle(at, r * 0.71, Color(1, 0.28, 0.25, 0.22))
			layer.draw_arc(at, r, 0, TAU, 56, Color("c540ff"), 4, false)
			layer.draw_arc(at, r - 7, 0, TAU, 52, Color("ff3d5b"), 2, false)
			layer.draw_arc(at, r * 0.6, 0, TAU, 40, Color("ffb746"), 3, false)
			for spoke in 10:
				var a: float = spoke * TAU / 10.0
				layer.draw_line(at + Vector2.from_angle(a) * 22, at + Vector2.from_angle(a) * (r - 11), Color(0.84, 0.36, 1, 0.57), 2)
			layer.draw_string(ThemeDB.fallback_font, at + Vector2(-30, r + 30), "반경 %d" % int(r), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE))
	layer.queue_redraw()
	for i in 10: await process_frame
	root.get_texture().get_image().save_png("res://validation/mine_80_150.png")
	run.state.stats.special_upgrade = 3.0
	run.state.xp = run.state.next_xp
	for i in 150: await process_frame
	for i in run.manual_reveals.size(): run.manual_reveals[i] = 0.0
	for i in 60: await process_frame
	var img := ""
	for result: String in ["fail", "break"]:
		run.upgrade_fx = {"index": 0, "start": run.card_age, "result": result, "before": run.state.cards[0]}
		if result == "break": run.state.cards[0]["destroyed"] = true
		var until := Time.get_ticks_msec() + 1300
		while Time.get_ticks_msec() < until: await process_frame
		root.get_texture().get_image().get_region(Rect2i(300, 180, 1320, 760)).save_png("res://validation/lift_%s.png" % result)
	print("MR done")
	quit()
