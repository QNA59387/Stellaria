extends SceneTree
## Hidden capture of glitched cards (2026-10-28): an up glitch, a down glitch and a glitch family card.
##   godot --path . --no-window --audio-driver Dummy -s tests/glitch_capture.gd -- <prefix>
const Glitch = preload("res://scripts/core/glitch.gd")

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "glitch"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.stats["glitch"] = 1.0
	var by_id := {}
	for card: Dictionary in s.pool: by_id[String(card.id)] = card
	var up := {}
	var down := {}
	while up.is_empty() or down.is_empty():
		var made: Dictionary = Glitch.make(s, by_id["power_1"] if up.is_empty() else by_id["hull_1"])
		if made.has("glitch") and bool(made.glitch.up) and up.is_empty(): up = made
		elif made.has("glitch") and not bool(made.glitch.up) and down.is_empty() and String(made.id) == "hull_1": down = made
	s.cards.clear()
	s.cards.assign([up, down, by_id["glitch_rate"]])
	s.cards_requested.emit()
	await create_timer(1.2).timeout
	run._show_cards()
	print("REVEALS ", run.manual_reveals, " ", run.modal_kind)
	run.card_age = 5.0
	run.reveal_all_cards()
	await create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s-cards.png" % prefix)
	await create_timer(0.4).timeout # the glitch keeps moving after the cards settle
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s-cards-b.png" % prefix)
	print("CAPTURED ", prefix)
	quit()
