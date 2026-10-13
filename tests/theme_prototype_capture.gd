extends SceneTree
## Captures the visual prototype of the user brief of 2026-10-13: the real run screen with the
## player, shots, experience crystals, the HUD and ordinary meteors of the three sizes, then
## a crowded field with every kind for readability and frame time. Needs a rendering window (not headless); run it
## only with the user's permission. Writes validation/<prefix>.png and <prefix>-crowd.png and quits.
## Usage: godot --path . --audio-driver Dummy -s tests/theme_prototype_capture.gd -- <prefix>
const Visuals = preload("res://scripts/ui/visuals.gd")

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "theme-prototype"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.elapsed = 38.0; s.level = 3; s.score = 1840; s.kills = 23; s.combo = 7; s.combo_timer = 1.8
	s.hp = 82.0; s.max_hp = 100.0; s.shield = 18.0; s.xp = 34.0; s.next_xp = 126
	s.player = Vector2(640, 400); s.aim = Vector2(1, -0.25).normalized(); s.velocity = Vector2(120, 0)
	# Kind 1 small, 0 medium, 2 large; several of each at their natural size.
	var layout := [[1, Vector2(250, 210), 0.3], [1, Vector2(450, 560), 1.9], [1, Vector2(900, 250), 3.4], [1, Vector2(1090, 520), 5.0],
		[0, Vector2(380, 340), 0.0], [0, Vector2(820, 430), 1.2], [0, Vector2(1010, 200), 2.6], [0, Vector2(230, 520), 4.1],
		[2, Vector2(560, 210), 0.5], [2, Vector2(930, 600), 2.2], [2, Vector2(150, 360), 3.9]]
	for row: Array in layout:
		var enemy: Dictionary = s.spawn_enemy(row[1], int(row[0]))
		enemy.speed = 0.0; enemy.velocity = Vector2.ZERO; enemy.rotation = float(row[2])
	s.enemies[5].hp = float(s.enemies[5].max_hp) * 0.45
	for at: Vector2 in [Vector2(700, 300), Vector2(735, 318), Vector2(520, 470), Vector2(860, 330), Vector2(310, 430)]:
		s.gems.append({"pos": at, "value": 6, "velocity": Vector2.ZERO, "attract": 0.0})
	for i in 4:
		var direction := Vector2(1, -0.25 + 0.06 * i).normalized()
		s.bullets.append({"pos": s.player + direction * (60.0 + 38.0 * i), "velocity": direction * 300.0, "damage": 1.0, "radius": 4.0, "age": 0.1, "pierce": 0, "hit": {}})
	s.hostile.clear()
	run._update_hud()
	# A shot that has just landed on the meteor to the right of the ship, and a comet coming in.
	var comet: Dictionary = s.spawn_enemy(Vector2(1120, 300), 20)
	comet.speed = 0.0; comet.velocity = Vector2(-260, 150)
	for i in 6: await process_frame
	# A hidden window has no focus, which pauses the run (source behaviour): undo that here.
	if run.modal_kind != "": run._resume()
	var calm_start := Time.get_ticks_usec()
	for i in 120: await process_frame
	var calm_frame := (Time.get_ticks_usec() - calm_start) / 120000.0
	# The flash lasts a tenth of a second: trigger it right before the picture.
	run.get_node("World")._add_impact(s.enemies[5].pos)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://validation/%s.png" % prefix
	var shot := root.get_texture().get_image()
	shot.save_png(path)
	# Close-ups at three times the size: large, medium and small meteor, and the comet.
	var sheet := Image.create(1320, 360, false, shot.get_format())
	var boxes := [Rect2i(500, 150, 120, 120), Rect2i(770, 370, 110, 110), Rect2i(210, 170, 80, 80), Rect2i(1070, 230, 130, 120)]
	var across := 0
	for box: Rect2i in boxes:
		var piece := shot.get_region(box)
		piece.resize(box.size.x * 3, box.size.y * 3, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(across, 0))
		across += piece.get_width()
	sheet.save_png("res://validation/%s-closeup.png" % prefix)
	print("CAPTURED ", path)
	# Crowded late field for readability and frame time: every kind, many hostile shots.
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
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s-crowd.png" % prefix)
	print("CROWD enemies=%d hostile=%d frame_ms=%.2f meteors_only_frame_ms=%.2f calm_frame_ms=%.2f (12 meteors)" % [s.enemies.size(), s.hostile.size(), per_frame, rocks_frame, calm_frame])
	quit()
