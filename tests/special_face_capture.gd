extends SceneTree
## Hidden capture (2026-10-28): the special draw's tidy faces, the RMB greyscale front preview and the hack shot.
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)
func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s._open_special_chest()
	s.cards_requested.emit()
	for i in 150:
		if run.modal_kind == "pause": run._resume()
		await process_frame
	run._show_cards()
	run.card_age = 6.0
	for i in run.manual_reveals.size(): run.manual_reveals[i] = 0.0
	await create_timer(1.0).timeout
	await shot("20261028-special-faces")
	run.special_preview_index = 1
	run.special_preview_stage = 2
	run.special_preview_revision += 1
	await create_timer(0.35).timeout
	await shot("20261028-special-preview")
	quit()
