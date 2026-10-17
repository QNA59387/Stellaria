extends SceneTree
## Every screen of a run that is not the field: level-up cards, perk choice, chests, report, record entry, the tutorial and a busy field.
func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	for i in 3: await process_frame
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s.png" % name)

func fresh_run() -> Node:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	return run

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "au"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var app: Node = root.get_node("App")
	app.tutorial_mode = false
	var run := fresh_run()
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.hp = 1e6; s.max_hp = 1e6
	s.xp = s.next_xp; s._check_level()
	await process_frame
	run.card_age = 10.0; run.reveal_all_cards(); run._update_hud()
	await shot("%s-cards" % prefix)
	run.queue_free(); await process_frame
	run = fresh_run(); await process_frame
	s = run.state; s.spawning = false
	s.level = 9; s.xp = s.next_xp; s._check_level()
	await process_frame
	await shot("%s-perks" % prefix)
	run.queue_free(); await process_frame
	run = fresh_run(); await process_frame
	s = run.state; s.spawning = false
	s.open_chest(3)
	await process_frame
	run.card_age = 10.0; run._update_hud()
	await shot("%s-chest" % prefix)
	run.queue_free(); await process_frame
	run = fresh_run(); await process_frame
	s = run.state; s.spawning = false
	s.open_chest(7)
	await process_frame
	run.card_age = 10.0; run._update_hud()
	await shot("%s-special" % prefix)
	run.queue_free(); await process_frame
	run = fresh_run(); await process_frame
	s = run.state; s.spawning = false
	s.level = 14; s.score = 84210; s.kills = 377; s.combo = 63; s.elapsed = 412.0
	s.finish()
	run._show_result()
	await shot("%s-report0" % prefix)
	run._result_set_tab(1)
	await shot("%s-report1" % prefix)
	run.result.page = "identity"
	run._render_result()
	await shot("%s-identity" % prefix)
	run.queue_free(); await process_frame
	app.tutorial_mode = true
	run = fresh_run(); await process_frame
	await shot("%s-tutorial" % prefix)
	run.queue_free(); await process_frame
	app.tutorial_mode = false
	run = fresh_run(); await process_frame
	s = run.state
	s.hp = 60; s.level = 8
	for k in [0, 1, 2, 10, 15, 21, 22, 23]: s.spawn_enemy(Vector2(200 + 130 * k % 900, 160 + 90 * (k % 5)), k)
	s.spawning = false
	for i in 20: await process_frame
	await shot("%s-field" % prefix)
	print("CAPTURED")
	quit()
