extends SceneTree
## A boss fight in a real window: frames at several moments, to look for stray banners. Run with a timeout.
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)
var _run: Node
## Waits `seconds`, undoing the pause a lost window focus causes.
func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		if _run != null and _run.modal_kind == "pause": _run._resume()
		await create_timer(minf(0.1, left)).timeout
		left -= 0.1

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "bosstext"
	var kind := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 13
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	_run = run
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6
	s.BossFlow.begin(s, kind)
	var last := 0.0
	for t in [0.8, 2.0, 3.6, 5.5, 9.0]:
		await wait(t - last)
		last = t
		await shot("%s-t%d" % [prefix, int(t * 10)])
	var boss: Dictionary = s.BossFlow.current(s)
	if not boss.is_empty():
		boss.hp = boss.max_hp * 0.49
		await wait(0.35)
		await shot(prefix + "-phase2-a")
		await wait(0.8)
		await shot(prefix + "-phase2-b")
		await wait(2.5)
		await shot(prefix + "-phase2-c")
	quit()
