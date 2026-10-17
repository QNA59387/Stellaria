extends SceneTree
## Looks at the 2026-10-17 visuals: outlines on special kinds and a boss, the white flash, the five enemy bars, the settings gallery.
## Meant to run in a window that is off the screen (see the handoff note); prints CAPTURED lines.
var _run: Node
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name, " ", image != null)
func hold(seconds: float, target_id: int = -1, aim: Vector2 = Vector2.ZERO) -> void:
	var left := seconds
	while left > 0.0:
		if _run.modal_kind == "pause": _run._resume()
		_run.state.invincible = 5.0
		if target_id >= 0:
			_run.state.target_id = target_id
			_run.state.aim = aim
		await create_timer(0.03).timeout
		left -= 0.03
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "v"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	_run = run
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6; s.spawning = false
	# One meteor at a time so it is the aimed one whatever the mouse does.
	for k in [2, 6, 7, 12, 18, 20, 22, 8, 9]:
		s.enemies.clear()
		var e: Dictionary = s.spawn_enemy(Vector2(640, 300), k)
		e.velocity = Vector2.ZERO; e.speed = 0.0; e.hp = 480.0; e.max_hp = 480.0; e.entered = true; e.warning = 0.0
		await hold(0.35)
		await shot("%s-target-%d" % [prefix, k])
	# The five bar looks on damaged meteors.
	s.enemies.clear()
	for i in 5:
		var e: Dictionary = s.spawn_enemy(Vector2(160 + i * 240, 300), 2)
		e.velocity = Vector2.ZERO; e.speed = 0.0; e.entered = true
		e.max_hp = 480.0; e.hp = 300.0 - float(i) * 40.0; e.ghost = e.hp + 70.0; e.ghost_wait = 5.0
	var world: Node = run.get_children().filter(func(n: Node) -> bool: return n.get("hit_glow") != null)[0]
	for style in 5:
		root.get_node("App").enemy_bar_style = style
		await hold(0.1)
		await shot("%s-bars-%d" % [prefix, style])
	root.get_node("App").enemy_bar_style = 0
	# The white flash on a boss-sized body.
	s.enemies.clear()
	var boss: Dictionary = s.BossFlow.begin(s, 13)
	s.boss_intro = 0.0
	run.boss_banner.kind = ""
	boss.pos = Vector2(640, 300)
	await hold(0.6)
	world.hit_glow[int(boss.id)] = 0.24
	await shot(prefix + "-flash-boss")
	await hold(0.1, int(boss.id), Vector2(640, 300))
	await shot(prefix + "-target-boss")
	quit()
