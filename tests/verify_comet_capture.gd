extends SceneTree
## A comet is shot dead: its trail before the death, right after it and a little later. Run in an off-screen window.
var _run: Node
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)
func hold(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		if _run.modal_kind == "pause": _run._resume()
		_run.state.invincible = 5.0
		await create_timer(0.02).timeout
		left -= 0.02
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "c"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	_run = run
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6; s.spawning = false
	s.player = Vector2(200, 650)
	var comet: Dictionary = s.spawn_enemy(Vector2(100, 150), 20)
	comet.hp = 1e6; comet.max_hp = 1e6; comet.entered = true
	for i in 90:
		comet.velocity = Vector2(340, 40)
		await hold(0.02)
	await shot(prefix + "-a-alive")
	comet.hp = 0.0
	await hold(0.06)
	await shot(prefix + "-b-dead")
	await hold(0.2)
	await shot(prefix + "-c-later")
	quit()
