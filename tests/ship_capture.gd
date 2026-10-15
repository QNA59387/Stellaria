extends SceneTree
## Capture of the ship selection (one image per ship) and of a run with a ship, to look at.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/ship_capture.gd -- <prefix>
## Opens a window; run it with a timeout.

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "ship"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.start_game()
	for i in 6: await process_frame
	for id: String in ["orion", "flare", "splitter", "titan", "swift", "piercer"]:
		menu.ship_select._choose(id)
		for i in 8: await process_frame
		await shot("%s-select-%s" % [prefix, id])
	menu.queue_free()
	await process_frame
	var app: Node = root.get_node("App")
	app.selected_ship = "flare"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	for k in 6: s.spawn_enemy(Vector2(500 + k * 90, 260 + (k % 3) * 70), k % 3)
	for i in 90: await physics_frame
	await shot(prefix + "-run-flare")
	quit()
