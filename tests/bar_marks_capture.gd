extends SceneTree
## Hidden capture (2026-10-28): a meteor bar with the execute zone and one with maximum health cut, both leaned like the bar.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.stats["execute"] = 1.0
	var a: Dictionary = s.spawn_enemy(Vector2(500, 300), 0)
	var b: Dictionary = s.spawn_enemy(Vector2(780, 300), 0)
	for i in 30:
		a.pos = Vector2(500, 300); b.pos = Vector2(780, 300); a.velocity = Vector2.ZERO; b.velocity = Vector2.ZERO
		a.hp = a.max_hp * 0.12; b.hp = b.max_hp * 0.6; b.ult_cut = 0.3
		if run.modal_kind == "pause": run._resume()
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/20261028-bar-marks.png")
	print("CAPTURED")
	quit()
