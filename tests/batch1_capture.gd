extends SceneTree
## Hidden, silent capture of the real run screen for the 2026-10-15 batch 1: three comets side by
## side with their trails, shooters (단발 연사 산탄 저격) with their shots leaving the muzzle, an orbit
## meteor with one plate shot away, a void mine, a hatcher and a treasure meteor.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/batch1_capture.gd -- <prefix>

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "batch1"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.elapsed = 200.0; s.level = 5; s.hp = 100.0; s.max_hp = 100.0; s.invincible = 9999.0
	s.player = Vector2(640, 600); s.aim = Vector2(0, -1)
	for i in 6: await process_frame
	if run.modal_kind != "": run._resume()
	# Three comets flying side by side, plus a fourth crossing them.
	var comets: Array = []
	for i in 3:
		var comet: Dictionary = s.spawn_enemy(Vector2(120 + 130 * i, 90), 20)
		comet.speed = 0.0; comet.velocity = Vector2(70.0 + 20.0 * i, 130.0)
		comets.append(comet)
	# Shooters to the right, each aimed at the player below-left.
	var shooters := {6: Vector2(760, 150), 7: Vector2(900, 250), 8: Vector2(1040, 150), 22: Vector2(1170, 300)}
	for kind: int in shooters:
		var enemy: Dictionary = s.spawn_enemy(shooters[kind], kind)
		enemy.speed = 0.0; enemy.velocity = Vector2.ZERO
		enemy.attack = 0.05; enemy.screen_time = 5.0
	var orbit: Dictionary = s.spawn_enemy(Vector2(300, 420), 23)
	orbit.speed = 0.0; orbit.velocity = Vector2.ZERO
	var mine: Dictionary = s.spawn_enemy(Vector2(520, 340), 16)
	mine.speed = 0.0; mine.velocity = Vector2.ZERO
	var hatcher: Dictionary = s.spawn_enemy(Vector2(780, 480), 21)
	hatcher.speed = 0.0; hatcher.velocity = Vector2.ZERO
	var treasure: Dictionary = s.spawn_enemy(Vector2(1000, 520), 24)
	treasure.speed = 0.0; treasure.velocity = Vector2.ZERO; treasure.treasure_lifetime = 99.0
	# Batch 2: a prism that has just thrown its wave, and every buff pickup in a row.
	var prism: Dictionary = s.spawn_enemy(Vector2(1000, 330), 17)
	prism.speed = 0.0; prism.velocity = Vector2.ZERO
	load("res://scripts/combat/special_enemies.gd").emit_prism(s, prism)
	var buff_kinds := ["luck", "explosion", "repair", "phase", "rapid", "triple", "pierce", "overcharge", "absorb"]
	for i in buff_kinds.size():
		s.buff_pickups.append({"pos": Vector2(90 + 125 * i, 650), "kind": buff_kinds[i], "age": 0.0})
	# Shoot the first orbit plate away and let the effect show.
	var plate: Vector3 = load("res://scripts/combat/special_enemies.gd").satellite_position(orbit, 0)
	var test_shot := {"pos": Vector2(plate.x, plate.y), "velocity": Vector2.ZERO, "damage": 1.0, "radius": 4.0}
	load("res://scripts/combat/special_enemies.gd").intercept_satellite(s, test_shot, test_shot.pos)
	for i in 100:
		if run.modal_kind != "": run._resume()
		await process_frame
	await shot(prefix + "-game-a")
	# A moment later: shots in flight, trails longer, hatcher burst.
	for i in 90:
		if run.modal_kind != "": run._resume()
		await process_frame
	await shot(prefix + "-game-b")
	print("TRAILS ", s.trails.size(), " HOSTILE ", s.hostile.size())
	quit()
