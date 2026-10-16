extends SceneTree
## The 절단자 with its bar, and the final boss's absorbing core with the screen menace. Run with a timeout.
var _run: Node
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)
func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		if _run.modal_kind == "pause": _run._resume()
		_run.state.invincible = 5.0
		await create_timer(0.05).timeout
		left -= 0.05
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "rc"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	_run = run
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6; s.spawning = false
	var rusher: Dictionary = s.spawn_enemy(Vector2(400, 300), 26)
	await wait(1.0)
	await shot(prefix + "-rusher")
	s.enemies.clear()
	var boss: Dictionary = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	run.boss_banner.kind = ""
	boss.pos = Vector2(640, 280)
	s.BossSpecial.core(s, boss)
	await wait(1.5)
	await shot(prefix + "-core")
	boss.hp = boss.max_hp * 0.6
	await wait(0.3)
	await shot(prefix + "-phase")
	quit()
