extends SceneTree
## Off screen: the flamethrower (cone and 360), the in-run upgrade picker, the test zone.
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)
func capture() -> void:
	var app = root.get_node("App")
	for mode in ["", "su_flare_ring"]:
		app.selected_ship = "flare"
		var run: Node = load("res://scenes/run.tscn").instantiate()
		root.add_child(run)
		await process_frame
		var s = run.state
		s.spawning = false; s.hp = 1e6; s.max_hp = 1e6; s.invincible = 1e6
		s.start_upgrade = mode
		for k in 6: s.spawn_enemy(s.player + Vector2.from_angle(float(k) * 1.05) * 170.0, 2).hp = 1e6
		if run.modal_kind != "": run._resume()
		await create_timer(1.0).timeout
		if run.modal_kind != "": run._resume()
		await create_timer(0.3).timeout
		await shot("flame-" + ("ring" if mode != "" else "cone"))
		run.queue_free(); await process_frame
	app.selected_ship = "titan"
	app.ask_start_upgrade = true
	var r2: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(r2)
	await create_timer(0.45).timeout
	await shot("picker-rising")
	await create_timer(1.0).timeout
	r2.start_picker.hovered = 1
	await create_timer(0.3).timeout
	await shot("picker-run")
	r2.queue_free(); await process_frame
	var sel: Control = load("res://scripts/ui/ship_select.gd").new()
	root.add_child(sel)
	sel.setup(app.source_catalog, "orion")
	for i in 60: await physics_frame
	await shot("zone-sharp")
	quit()
