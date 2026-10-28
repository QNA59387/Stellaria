extends SceneTree
## Hidden capture (2026-10-28): Flare with 벽 반사탄 aiming into the top-left corner area, to look at the reflected flame.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "flare"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.stats["perk_bounce"] = 1.0; s.stats["perk_laser"] = 1.0
	s.hp = 1e6; s.max_hp = 1e6
	var e: Dictionary = s.spawn_enemy(Vector2(600, 110), 0)
	e.hp = 1e7; e.max_hp = 1e7
	for i in 90:
		s.player = Vector2(640, 230)
		e.pos = Vector2(600, 110); e.velocity = Vector2.ZERO
		if run.modal_kind == "pause": run._resume()
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/20261028-flare-laser.png")
	print("CAPTURED")
	quit()
