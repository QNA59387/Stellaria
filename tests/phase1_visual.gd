extends Node
## Reproducible visual and input harness. Run this scene only for validation.
var run: Node
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func capture(label: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://validation/phase1-" + label + ".png")

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await get_tree().process_frame

func _ready() -> void:
	call_deferred("validate")

func validate() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.state.spawning = false
	await get_tree().process_frame
	var before: Vector2 = run.state.player
	await key(KEY_D, true)
	await get_tree().create_timer(0.4).timeout
	await key(KEY_D, false)
	check(run.state.player.x > before.x + 20, "physical D input moves player")
	await key(KEY_ESCAPE, true)
	await key(KEY_ESCAPE, false)
	check(run.state.paused and run.overlay.visible, "physical ESC pauses")
	var time: float = run.state.elapsed
	await get_tree().create_timer(0.1).timeout
	check(run.state.elapsed == time, "pause freezes elapsed time")
	await capture("pause")
	await key(KEY_ESCAPE, true)
	await key(KEY_ESCAPE, false)
	check(not run.state.paused, "physical ESC resumes")
	run.set_physics_process(false)
	for pos: Vector2 in [Vector2(430,240),Vector2(800,310),Vector2(950,490),Vector2(280,510)]: run.state.spawn_enemy(pos)
	for i in 60: run.state.tick(1.0/60, Vector2.ZERO, Vector2(430,240))
	run._update_hud()
	await capture("combat-1280")
	# Ensure Control clicks never fall through to click-to-move.
	run.state.destination = Vector2.INF
	run.state.xp = 90
	run.state._check_level()
	await capture("cards-1280")
	var card_button: Button = run.modal_column.get_child(2)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = card_button.get_global_rect().get_center()
	click.pressed = true
	Input.parse_input_event(click)
	await get_tree().process_frame
	click = click.duplicate()
	click.pressed = false
	Input.parse_input_event(click)
	await get_tree().process_frame
	check(run.state.cards.is_empty() and not run.overlay.visible, "mouse click applies card")
	check(run.state.destination == Vector2.INF, "card click does not move player")
	run.state.xp = run.state.next_xp
	run.state._check_level()
	await key(KEY_1, true)
	await key(KEY_1, false)
	check(run.state.cards.is_empty(), "physical 1 selects a card")
	get_window().size = Vector2i(960,540)
	await capture("combat-960")
	run.state.xp = run.state.next_xp
	run.state._check_level()
	await capture("cards-960")
	run._select_card(0)
	run.state.shield = 0
	run.state.invincible = 0
	run.state.hurt(1000)
	run._update_hud()
	await capture("result-960")
	check(run.modal_kind == "result", "result UI visible")
	get_window().size = Vector2i(1280,720)
	await capture("result-1280")
	var report := FileAccess.open("res://validation/phase1-visual.txt", FileAccess.WRITE)
	report.store_string("PHASE1_VISUAL_INPUT: " + ("PASS" if failures == 0 else "FAIL") + " (" + str(failures) + " failures)\nPhysical D/ESC/1, card mouse click consumption, screenshots 1280x720 and 960x540.\n")
	report.close()
	print("PHASE1_VISUAL_INPUT: ", "PASS" if failures == 0 else "FAIL", " (", failures, " failures)")
