extends SceneTree
## One look at Orion's 완벽주의자 focus ring round the shield (not in the suite).
func _initialize() -> void: call_deferred("go")
func go() -> void:
	var app := root.get_node("App")
	app.ask_start_upgrade = false
	app.start_upgrade = "su_orion_perfect"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	var s = run.state
	s.start_upgrade = "su_orion_perfect"; s.spawning = false; s.invincible = 1e9
	for i in 40: await process_frame
	s.focus_stacks = 99.0
	for i in 60:
		await process_frame
		s.focus_stacks = 99.0
	var p: Vector2 = s.player
	var img := root.get_texture().get_image()
	var k := img.get_width() / 1280.0
	img.get_region(Rect2i(Vector2i((p - Vector2(110, 110)) * k), Vector2i(Vector2(220, 220) * k))).save_png("res://validation/focus_ring.png")
	print("RING focused=", s.ShipKits.focused(s))
	quit()
