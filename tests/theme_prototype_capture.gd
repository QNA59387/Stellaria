extends SceneTree
## Captures the visual prototype of the user brief of 2026-10-13: the real run screen with the
## player, shots, experience crystals, the HUD and only small, medium and large ordinary
## meteors, once on each backdrop variant. Needs a rendering window (not headless); run it
## only with the user's permission. Writes validation/<prefix>-a.png and -b.png and quits.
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
	for variant: String in ["a", "b"]:
		Visuals.background_variant = variant
		for i in 6: await process_frame
		await RenderingServer.frame_post_draw
		var path := "res://validation/%s-%s.png" % [prefix, variant]
		root.get_texture().get_image().save_png(path)
		print("CAPTURED ", path)
	quit()
