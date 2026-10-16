extends SceneTree
## The final boss's corner sweeps in a real window: warning, the rush body crossing, the wiped corners. Run with a timeout.
var _run: Node
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)
func hold(seconds: float, boss: Dictionary) -> void:
	var left := seconds
	while left > 0.0:
		if _run.modal_kind == "pause": _run._resume()
		boss.pos = Vector2(640, 250); boss.attack = 1e9; boss.warning = 0.0
		_run.state.player = Vector2(640, 330); _run.state.invincible = 5.0
		await create_timer(0.05).timeout
		left -= 0.05
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "sweep"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	_run = run
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6
	var boss: Dictionary = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	run.boss_banner.kind = ""
	await hold(0.5, boss)
	s.BossFlow.start_corner_sweeps(s, 4)
	await hold(1.1, boss)
	await shot(prefix + "-warn")
	await hold(0.75, boss)
	await shot(prefix + "-dash")
	await hold(0.8, boss)
	await shot(prefix + "-void")
	quit()
