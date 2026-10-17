extends SceneTree
## Every tab of the ESC panel, one picture each, plus several meteors, a buff and a card page. Run in an off-screen window.
func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	for i in 3: await process_frame
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s.png" % name)

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "pn"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.hp = 62; s.max_hp = 100
	s.level = 14; s.score = 1284500; s.kills = 377; s.combo = 63; s.elapsed = 412.0
	var taken := 0
	for card: Dictionary in s.pool:
		if taken < 14 and int(card.tier) < 6 and taken % 2 == 0 or taken < 3:
			s.owned[card.id] = 1 + taken % 3
		taken += 1
	run.panel.discovered = {0: true, 1: true, 2: true, 4: true, 17: true, 20: true, 21: true, 23: true, 13: true, 26: true, 15: true, 24: true}
	s.paused = true
	for tab in 8:
		run._show_panel(tab)
		await shot("%s-tab%d" % [prefix, tab])
	run._show_panel(4)
	var book: Control = run.panel.book
	for id in [0, 20, 17, 23, 13, 26, 15, 9]:
		for i in book.entries.size():
			if int(book.entries[i].id) == id: book.select(i)
		await shot("%s-meteor%d" % [prefix, id])
	run._show_panel(3)
	book = run.panel.book
	for i in [0, 40, 100]:
		book.select(i)
		await shot("%s-card%d" % [prefix, i])
	run._show_panel(5)
	run.panel.book.select(3)
	await shot("%s-buff3" % prefix)
	print("CAPTURED")
	quit()
