extends SceneTree
## Hidden capture of the test zone's dummy coming back (2026-10-28: sigil, streaks, pillar, arrival burst).
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)
func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.start_game()
	await create_timer(0.6).timeout
	var zone: Control = menu.ship_select.test_zone
	zone.dummy.hp = 0.0
	await create_timer(2.6).timeout
	await shot("20261028-summon-a")
	await create_timer(0.48).timeout
	await shot("20261028-summon-b")
	quit()
