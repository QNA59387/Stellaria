extends SceneTree
## Every tab of the ESC panel, one picture each. Run in an off-screen window.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "pn"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.hp = 62; s.max_hp = 100
	s.level = 14; s.score = 1284500; s.kills = 377; s.combo = 63; s.elapsed = 412.0
	s.perks["perk_dash"] = true
	var taken := 0
	for card: Dictionary in s.pool:
		if taken < 9 and int(card.tier) < 5:
			s.owned[card.id] = 1
			taken += 1
	run._show_panel(0)
	s.paused = true
	for tab in 10:
		run._show_panel(tab)
		for i in 4: await process_frame
		await create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_viewport().get_texture().get_image()
		if image != null: image.save_png("res://validation/%s-tab%d.png" % [prefix, tab])
	run._ask_give_up()
	await create_timer(0.15).timeout
	await RenderingServer.frame_post_draw
	var shot := root.get_viewport().get_texture().get_image()
	if shot != null: shot.save_png("res://validation/%s-giveup.png" % prefix)
	print("CAPTURED")
	quit()
