extends SceneTree
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	var app = root.get_node("App")
	var names := []
	for mode in ["", "su_flare_ring"]:
		app.selected_ship = "flare"
		var run: Node = load("res://scenes/run.tscn").instantiate()
		root.add_child(run)
		await process_frame
		var s = run.state
		s.spawning = false; s.hp = 1e6; s.max_hp = 1e6; s.invincible = 1e6; s.start_upgrade = mode
		for k in 5: s.spawn_enemy(s.player + Vector2.from_angle(-PI * 0.5 + (float(k) - 2.0) * 0.6) * 200.0, 2).hp = 1e6
		for i in 3:
			if run.modal_kind != "": run._resume()
			await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var n := "flame-area-" + ("ring" if mode != "" else "cone")
		root.get_texture().get_image().save_png("res://validation/%s.png" % n)
		print("CAPTURED ", n)
		run.queue_free(); await process_frame
	quit()
