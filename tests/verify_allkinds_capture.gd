extends SceneTree
## Every meteor kind alone in the middle of the screen with the aim on it (outline check). Run in an off-screen window.
var _run: Node
func _initialize() -> void: call_deferred("capture")
func hold(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		if _run.modal_kind == "pause": _run._resume()
		_run.state.invincible = 5.0
		_run.state.fire_timer = 1e9
		_run.state.player = Vector2(260, 600)
		await create_timer(0.03).timeout
		left -= 0.03
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "k"
	var wanted: Array = []
	for text in String(OS.get_cmdline_user_args()[1]).split(",") if OS.get_cmdline_user_args().size() > 1 else []: wanted.append(int(text))
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "splitter"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	_run = run
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6; s.spawning = false
	for k in wanted:
		s.enemies.clear(); s.hostile.clear(); s.boss_hazards.clear()
		var e: Dictionary = s.spawn_enemy(Vector2(640, 300), k)
		e.velocity = Vector2.ZERO; e.speed = 0.0; e.hp = 480.0; e.max_hp = 480.0; e.entered = true; e.warning = 0.0
		e.attack = 1e9
		if k == 26:
			e.rush_entry = Vector2.ZERO; e.rush_stage = "chase"; e.rush_timer = 1e9
		await hold(0.35)
		e.pos = Vector2(640, 300)
		await RenderingServer.frame_post_draw
		var image := root.get_viewport().get_texture().get_image()
		if image != null: image.save_png("res://validation/%s-kind-%d.png" % [prefix, k])
	print("CAPTURED ", wanted.size())
	quit()
