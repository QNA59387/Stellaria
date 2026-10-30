extends SceneTree
## The 보유 카드 tab with a few cards held (not in the suite): validation/owned_tab.png.
func _initialize() -> void: call_deferred("go")
func go() -> void:
	root.get_node("App").ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 10: await process_frame
	var s = run.state
	s.spawning = false
	for id: String in ["meteor", "freeze", "sun", "storm", "heart"]:
		for c: Dictionary in s.pool:
			if String(c.effect) == id: s.owned[c.id] = 1; s._apply_card_effects(c); break
	run._show_panel(2)
	for i in 10: await process_frame
	root.get_texture().get_image().save_png("res://validation/owned_tab.png")
	print("OWNED done")
	quit()
