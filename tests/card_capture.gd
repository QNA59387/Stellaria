extends SceneTree
## Looks at the card faces (attribute icons and motifs) and the perk draw in a real window. Run with a timeout.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/card_capture.gd -- <prefix>

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func pick(s: RefCounted, ids: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: String in ids:
		for card: Dictionary in s.pool:
			if card.id == id: result.append(card)
	return result

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "cards"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	var sets := [["incendiary", "frost_shot", "shock_shot"], ["shield_1", "seeker", "leech"], ["hull_1", "power_1", "pierce"]]
	var index := 0
	for ids: Array in sets:
		s.cards.clear()
		s.cards.assign(pick(s, ids))
		s.cards_requested.emit()
		await create_timer(0.5).timeout
		run.card_age = 5.0
		run.reveal_all_cards()
		await create_timer(0.9).timeout
		await shot("%s-faces-%d" % [prefix, index])
		s.cards.clear()
		index += 1
	s.cards.clear()
	s.level = 9; s.xp = s.next_xp
	s._check_level()
	await create_timer(0.8).timeout
	run.reveal_card(0)
	run.reveal_card(1)
	await create_timer(5.2).timeout
	await shot(prefix + "-perk")
	quit()
