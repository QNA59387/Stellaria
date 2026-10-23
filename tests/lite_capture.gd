extends SceneTree
## Off screen: the light meteors of the lowest quality level.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	root.get_node("App").selected_ship = "titan"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s = run.state
	s.spawning = false; s.hp = 1e6; s.max_hp = 1e6; s.invincible = 1e6
	var w = run.get_node("World")
	w.quality_auto = false
	w._set_quality(3)
	for k in 20: s.spawn_enemy(Vector2(140 + (k % 10) * 110, 200 + int(k / 10) * 140), [0, 1, 2, 4, 6, 9, 15, 16, 17, 18][k % 10]).hp = 1e6
	await create_timer(1.0).timeout
	if run.modal_kind != "": run._resume()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/lite-meteors.png")
	print("CAPTURED")
	quit()
