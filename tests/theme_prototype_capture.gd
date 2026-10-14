extends SceneTree
## Screenshots for judging the theme (user brief 2026-10-14). Needs a rendering window, so it
## is not part of the headless regression; start it hidden so that it takes no focus:
##   Start-Process godot -ArgumentList '--path','.','--audio-driver','Dummy','--disable-vsync',
##     '-s','tests/theme_prototype_capture.gd','--','<prefix>' -WindowStyle Hidden
## Writes into validation/: <prefix>-variants-plain.png (18 shapes, no starlight, collision
## circles, plain ground), <prefix>-variants-lit.png (same with starlight on the backdrop),
## <prefix>-backdrop.png (backdrop and HUD only), <prefix>-game.png (staged play),
## <prefix>-crowd.png (every kind and many shots), and prints frame times.
const MeteorSheet = preload("res://tests/meteor_sheet.gd")

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "theme"
	root.set_flag(Window.FLAG_NO_FOCUS, true)

	# 1. Reference sample: one large meteor in three states, enlarged and at gameplay size.
	var sheet := MeteorSheet.new()
	root.add_child(sheet)
	sheet.mode = "sample"; sheet.with_backdrop = true
	sheet.refresh()
	for i in 4: await process_frame
	await shot(prefix + "-sample")
	if arguments.size() > 1 and String(arguments[1]) == "sample":
		quit()
		return
	# The shape sets: base form with collision circles on plain ground, then lit on the backdrop.
	sheet.mode = "variants"; sheet.lit = false; sheet.show_colliders = true; sheet.with_backdrop = false
	sheet.refresh()
	for i in 4: await process_frame
	await shot(prefix + "-variants-plain")
	sheet.lit = true; sheet.show_colliders = false; sheet.with_backdrop = true
	sheet.refresh()
	for i in 4: await process_frame
	await shot(prefix + "-variants-lit")
	sheet.queue_free()
	await process_frame

	# 2. The run screen: backdrop and HUD only.
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.elapsed = 38.0; s.level = 3; s.score = 1840; s.kills = 23; s.combo = 7; s.combo_timer = 1.8
	s.hp = 82.0; s.max_hp = 100.0; s.shield = 18.0; s.xp = 34.0; s.next_xp = 126
	s.player = Vector2(640, 400); s.aim = Vector2(1, -0.25).normalized(); s.velocity = Vector2(120, 0)
	run._update_hud()
	for i in 6: await process_frame
	# A hidden window has no focus, which pauses the run (source behaviour): undo that here.
	if run.modal_kind != "": run._resume()
	await process_frame
	await shot(prefix + "-backdrop")

	# 3. Staged play: several meteors of each ordinary size, crystals, shots, a comet, one hit.
	var layout := [[1, Vector2(250, 210)], [1, Vector2(450, 560)], [1, Vector2(900, 250)], [1, Vector2(1090, 520)], [1, Vector2(700, 610)], [1, Vector2(90, 330)],
		[0, Vector2(380, 340)], [0, Vector2(820, 430)], [0, Vector2(1010, 200)], [0, Vector2(230, 520)], [0, Vector2(560, 520)],
		[2, Vector2(560, 210)], [2, Vector2(930, 600)], [2, Vector2(150, 400)]]
	for row: Array in layout:
		var enemy: Dictionary = s.spawn_enemy(row[1], int(row[0]))
		enemy.speed = 0.0; enemy.velocity = Vector2.ZERO
	s.enemies[7].hp = float(s.enemies[7].max_hp) * 0.45
	for at: Vector2 in [Vector2(700, 300), Vector2(735, 318), Vector2(520, 470), Vector2(860, 330), Vector2(310, 430)]:
		s.gems.append({"pos": at, "value": 6, "velocity": Vector2.ZERO, "attract": 0.0})
	for i in 4:
		var direction := Vector2(1, -0.25 + 0.06 * i).normalized()
		s.bullets.append({"pos": s.player + direction * (60.0 + 38.0 * i), "velocity": direction * 300.0, "damage": 1.0, "radius": 4.0, "age": 0.1, "pierce": 0, "hit": {}})
	var comet: Dictionary = s.spawn_enemy(Vector2(1120, 300), 20)
	comet.speed = 0.0; comet.velocity = Vector2(-260, 150)
	for i in 6: await process_frame
	if run.modal_kind != "": run._resume()
	var calm_start := Time.get_ticks_usec()
	for i in 120: await process_frame
	var calm_frame := (Time.get_ticks_usec() - calm_start) / 120000.0
	# The flash lasts a tenth of a second: trigger it right before the picture.
	run.get_node("World")._add_impact(s.enemies[7].pos)
	await process_frame
	await shot(prefix + "-game")
	# Freeze visual updates for an exact same-foreground background A/B pair.
	var world: Node = run.get_node("World")
	world.set_process(false)
	var grade: ShaderMaterial = world.get_node("Backdrop/Picture").material
	grade.set_shader_parameter("strength", 0.0)
	await process_frame
	await shot(prefix + "-background-before")
	grade.set_shader_parameter("strength", 1.0)
	await process_frame
	await shot(prefix + "-background-after")
	world.set_process(true)

	# 4. Crowded late field for readability and frame time: every kind, many hostile shots.
	for kind in 27:
		if kind in [13, 14]: continue
		for copy in 2:
			var crowd: Dictionary = s.spawn_enemy(Vector2(90 + (kind * 97 + copy * 431) % 1100, 130 + (kind * 61 + copy * 257) % 520), kind)
			crowd.speed = 0.0
	for i in 20: await process_frame
	if run.modal_kind != "": run._resume()
	var rocks_start := Time.get_ticks_usec()
	for i in 120: await process_frame
	var rocks_frame := (Time.get_ticks_usec() - rocks_start) / 120000.0
	for i in 220:
		s.hostile.append({"pos": Vector2(40 + (i * 53) % 1200, 110 + (i * 37) % 560), "velocity": Vector2(40, 30), "age": 0.0, "radius": 5.0, "damage": 0.0, "source": 6})
	for i in 30: await process_frame
	if run.modal_kind != "": run._resume()
	var started := Time.get_ticks_usec()
	for i in 120: await process_frame
	var per_frame := (Time.get_ticks_usec() - started) / 120000.0
	if run.modal_kind != "": run._resume()
	await process_frame
	await shot(prefix + "-crowd")
	print("FRAMES meteors=%d hostile=%d frame_ms=%.2f meteors_only_frame_ms=%.2f staged_frame_ms=%.2f (15 meteors)" % [s.enemies.size(), s.hostile.size(), per_frame, rocks_frame, calm_frame])
	quit()
