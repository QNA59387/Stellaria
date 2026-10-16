extends SceneTree
## A boss held still at the middle of the screen: first phase, mid change, the next phase; with the aim on it. Run with a timeout.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/boss_look_capture.gd -- <prefix> <kind> <ship>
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
		boss.pos = Vector2(640, 290); boss.attack = 1e9; boss.warning = 0.0
		await create_timer(0.05).timeout
		left -= 0.05
func capture() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix := String(args[0]) if args.size() > 0 else "look"
	var kind := int(args[1]) if args.size() > 1 else 13
	var ship := String(args[2]) if args.size() > 2 else "orion"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = ship
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	_run = run
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6
	var boss: Dictionary = s.BossFlow.begin(s, kind)
	s.boss_intro = 0.0
	run.boss_banner.kind = ""
	s.player = Vector2(640, 600)
	await hold(1.0, boss)
	s.aim = Vector2(640, 290)
	s.target_id = int(boss.id)
	await hold(0.4, boss)
	await shot(prefix + "-1")
	boss.hp = boss.max_hp * (0.49 if kind == 13 else 0.66)
	await hold(0.35, boss)
	await shot(prefix + "-2a")
	await hold(0.55, boss)
	await shot(prefix + "-2b")
	await hold(1.6, boss)
	await shot(prefix + "-2c")
	if kind == 14:
		boss.hp = boss.max_hp * 0.33
		await hold(1.0, boss)
		await shot(prefix + "-3a")
		await hold(2.5, boss)
		await shot(prefix + "-3b")
	quit()
