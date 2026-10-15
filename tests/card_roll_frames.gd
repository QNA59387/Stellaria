extends SceneTree
## Hidden, silent frames (24 per second) of a high-rarity card being drawn: the drum roll, the turn and the
## burst. godot --path . --audio-driver Dummy --disable-vsync -s tests/card_roll_frames.gd -- <prefix> [tier]
func _initialize() -> void: call_deferred("capture")

func hold(run: Node, seconds: float) -> void:
	var end: float = run.card_age + seconds
	while run.card_age < end:
		await physics_frame

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "roll"
	var tier := int(arguments[1]) if arguments.size() > 1 else 5
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.level = 3; s.xp = s.next_xp; s._check_level()
	var tiers := [1, tier, 3]
	for i in 3:
		for pooled: Dictionary in s.pool:
			if int(pooled.tier) == int(tiers[i]) and not s.cards.any(func(c: Dictionary) -> bool: return c.id == pooled.id):
				s.cards[i] = pooled
				break
	run.card_key = ""
	run._show_cards()
	for i in 3: await process_frame
	await hold(run, 0.6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/anim"))
	print("REVEALING")
	run.reveal_card(1)
	for frame in 90:
		# Step the draw clock by hand so every frame is exactly 1/24 s apart whatever the machine does.
		run.card_age += 1.0 / 24.0
		for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/anim/%s-%03d.png" % [prefix, frame]))
	print("FRAMES ", prefix)
	quit()
