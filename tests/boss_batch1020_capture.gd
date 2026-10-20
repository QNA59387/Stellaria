extends SceneTree
## Stills for the 2026-10-20 batch: the final boss on its second bar with the arena closed in, the
## mid boss close up (silhouette outline), and the HUD health bar at ordinary health (wide black gap
## at every 100). Start off screen and hidden (no focus):
##   godot --path . --audio-driver Dummy --disable-vsync --position 9000,9000 -s tests/boss_batch1020_capture.gd
## Writes validation/20261020-batch-<name>.png.

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	await shot("arena", 14, 4, 460.0)
	await shot("mid", 13, 2, 730.0)
	await shot("final1", 14, 1, 730.0)
	print("BATCH_CAPTURE_DONE")
	quit()

func shot(name: String, kind: int, phase: int, arena: float) -> void:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.player = Vector2(900, 560)
	s.max_hp = 260.0; s.hp = 215.0; s.stats.shield = 60.0; s.shield = 45.0
	for i in 3: await process_frame
	if run.modal_kind != "": run._resume()
	if kind == 14: s.mid_boss_spawned = true
	var e: Dictionary = s.BossFlow.begin(s, kind)
	s.boss_intro = 0.0
	if run.boss_banner != null: run.boss_banner.visible = false
	e.pos = Vector2(640, 300); e.velocity = Vector2.ZERO; e.speed = 0.0; e.age = 10.0; e.screen_time = 5.0
	e.phase = phase
	if kind == 14 and phase >= 3: e.bar = 2
	e.attack = 99.0
	e.hp = e.max_hp * 0.62
	s.boss_arena_radius = arena
	for frame in 40:
		s.invincible = 1.0
		if run.modal_kind != "": run._resume()
		e.attack = 99.0
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, e.pos, true)
		run._update_hud()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/20261020-batch-%s.png" % name))
	run.queue_free()
	await process_frame
