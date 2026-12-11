extends SceneTree
## Captures a ship in play after a few seconds of real ticks (the new ships, 2026-12-12): `-- <ship_id> [upgrade_id] [perk ...]`;
## a word `ult` among the perks fires the ultimate 1.7 s in (and a left click on the field a third of a second later), so short
## ultimates (오라클's marks) still show at the capture; `dash` dashes right at 1.2 s and left at 2 s.
## Rendering only through tests/Run-Hidden.ps1 (a hidden desktop: no window ever shows). Writes validation/ship-<id>.png and, with
## `select`, the ship selection screen to validation/ship-select.png.

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var ship: String = args[0] if args.size() > 0 else "swarm"
	var app: Node = root.get_node("App")
	if ship == "select":
		var menu: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		app.guide_seen = true
		menu.start_game()
		for frame in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://validation/ship-select.png")
		print("SHIP_CAPTURED select")
		quit()
		return
	app.selected_ship = ship
	app.tutorial_mode = false
	app.ask_start_upgrade = false
	app.start_upgrade = args[1] if args.size() > 1 else ""
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.treasure_next = INF
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.start_upgrade = app.start_upgrade
	var ult := false
	var dash := false
	for k in range(2, args.size()):
		if args[k] == "ult": ult = true
		elif args[k] == "dash": dash = true
		else: s.stats[args[k]] = 1.0
	s.player = Vector2(640, 560)
	for k in 7:
		var e: Dictionary = s.spawn_enemy(Vector2(240 + 130 * k, 220 + 40 * (k % 2)), [0, 1, 6, 7, 2, 8, 0][k])
		e.entered = true; e.max_hp = 4000.0; e.hp = 4000.0; e.speed = 12.0
	# A few seconds of real play, firing at the nearest.
	for frame in 150:
		if ult and frame == 100:
			s.ult_charge = s.Ultimates.MAX
			s.try_ultimate()
		if ult and frame == 120 and s.ship_module != null: s.ship_module.field_click(Vector2(500, 240))
		if dash and frame in [72, 120]: s.try_dash(Vector2(1, 0) if frame == 72 else Vector2(-1, -0.4), Vector2(640, 260))
		s.advance_frame(1.0 / 60.0, Vector2(sin(float(frame) * 0.05), 0.0), Vector2(640, 260), true)
		if s.cards.size() > 0: s.cards.clear()
	s.paused = true
	run._update_hud()
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/ship-%s.png" % ship)
	print("SHIP_CAPTURED %s" % ship)
	quit()
