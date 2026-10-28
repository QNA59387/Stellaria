extends SceneTree
## Hidden capture (2026-10-28): four cards (선택지 확장), the ▲ 등급 상승 buttons and one broken grey card.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.stats["special_choice"] = 1.0; s.stats["special_upgrade"] = 2.0; s.stats["special_reroll"] = 1.0
	s.xp = s.next_xp
	s._check_level()
	await create_timer(1.2).timeout
	if run.modal_kind == "pause": run._resume()
	run._show_cards()
	run.card_age = 5.0
	run.reveal_all_cards()
	var b: Dictionary = s.cards[2].duplicate(true); b.destroyed = true; s.cards[2] = b
	run._show_cards()
	run.card_age = 5.0
	run.reveal_all_cards()
	await create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/20261028-special-core.png")
	print("CAPTURED ", s.cards.size())
	quit()
