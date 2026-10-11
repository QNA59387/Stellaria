extends Node
var run: Node
var failures := 0

func _ready() -> void:
	call_deferred("verify")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func capture(label: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.save_png("res://validation/phase2-followup-" + label + ".png")
	print("CAPTURE ", label, " image=", picture.get_size(), " window=", get_window().size)
	if OS.get_cmdline_user_args().has("--standalone-check"):
		check(picture.get_size() == Vector2i(960,540), "independent screenshot must actually be 960x540")

func verify() -> void:
	get_window().size = Vector2i(960,540)
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	for card: Dictionary in run.state.pool:
		if String(card.id) in ["nova", "incendiary", "freeze"]: run.state.cards.append(card)
	run._show_cards()
	await capture("three-cards")
	for child: Node in run.modal_column.get_children():
		if child is Button:
			var font: Font = child.get_theme_font("font")
			for line: String in child.text.split("\n"):
				check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,child.get_theme_font_size("font_size")).x < child.size.x - 16, "card text fits button")
	run.state.cards.clear()
	run.overlay.hide()
	for tier in 7: run.state.chests.append({"pos":Vector2(250 + tier*125,360),"tier":tier})
	await capture("chests")
	run._show_codex()
	run._show_card_catalog()
	await capture("catalog-top")
	var scroll: ScrollContainer = run.modal_column.get_node("CardCatalogScroll")
	check(scroll.get_child(0).get_child_count() == 126, "catalog includes all non-special cards")
	scroll.scroll_vertical = 100000
	await capture("catalog-bottom")
	check(scroll.scroll_vertical > 0, "catalog reaches lower entries")
	run._show_card_catalog(true)
	await capture("catalog-empty")
	check(run.modal_column.get_node("CardCatalogScroll").get_child(0).get_child_count() == 1, "empty owned filter has clear message")
	run.state.owned.power_0 = 1
	run._show_card_catalog(true)
	await capture("catalog-owned")
	var entries: VBoxContainer = run.modal_column.get_node("CardCatalogScroll").get_child(0)
	check(entries.get_child_count() == 1 and entries.get_child(0).text.contains("[1/5]"), "owned filter shows real stack count")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await get_tree().process_frame
	escape.pressed = false
	Input.parse_input_event(escape)
	check(not run.state.paused and not run.overlay.visible, "physical ESC resumes from card catalog")
	run._show_probability()
	await capture("probability")
	print("PHASE2_FOLLOWUP_VISUAL: ", "PASS" if failures == 0 else "FAIL", " (", failures, " failures)")
	if OS.get_cmdline_user_args().has("--standalone-check"):
		# Let the audio mixer retire its active WAV playback before the short-lived harness exits.
		run._release_audio()
		await get_tree().create_timer(0.15).timeout
		run.queue_free()
		await get_tree().process_frame
		run = null
		get_tree().quit(0 if failures == 0 else 1)
