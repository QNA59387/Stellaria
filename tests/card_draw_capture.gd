extends SceneTree
## Hidden, silent capture of the basic level-up card draw (user request 2026-10-15):
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/card_draw_capture.gd -- <prefix>
## <prefix>-cards-a.png three cards face down with their rarity glow, -b.png one card mid-flip,
## -c.png it turned (and the others still face down), -d.png all three turned.
## The rarity of the three cards is forced (일반 / 에픽 / 신화) so the glow colours can be compared.

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func hold(run: Node, seconds: float) -> void:
	var end: float = run.card_age + seconds
	while run.card_age < end:
		await physics_frame

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "cards"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.level = 3; s.xp = s.next_xp; s._check_level()
	# Force one card of tier 0, 3 and 5 for the sheet.
	var wanted := [0, 3, 5]
	for i in 3:
		for pooled: Dictionary in s.pool:
			if int(pooled.tier) == wanted[i] and not s.cards.any(func(c: Dictionary) -> bool: return c.id == pooled.id):
				s.cards[i] = pooled
				break
	run.card_key = ""
	run._show_cards()
	for i in 3: await process_frame
	await hold(run, 0.6)
	await shot(prefix + "-cards-a")
	# The three cards turn one after another; catch the burst early, in full and settling.
	run.reveal_card(1)
	await hold(run, 0.20)
	await shot(prefix + "-cards-b")
	await hold(run, 0.14)
	await shot(prefix + "-cards-c")
	run.reveal_card(0)
	run.reveal_card(2)
	await hold(run, 0.30)
	await shot(prefix + "-cards-d")
	await hold(run, 1.2)
	await shot(prefix + "-cards-e")
	quit()