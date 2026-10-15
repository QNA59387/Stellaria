extends SceneTree
## Hidden, silent capture of the card backs by rarity and of the drum roll before a high rarity:
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/card_suspense_capture.gd -- <prefix>
## <prefix>-backs-1..3.png the face-down cards for rarities 0-2, 3-5 and 6-7; <prefix>-roll-a..f.png the
## middle card (a 신화) held back, shaking and glowing, then snapping over.

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func hold(run: Node, seconds: float) -> void:
	var end: float = run.card_age + seconds
	while run.card_age < end:
		await physics_frame

func force(run: Node, tiers: Array) -> void:
	var s: RefCounted = run.state
	for i in 3:
		for pooled: Dictionary in s.pool:
			if int(pooled.tier) == int(tiers[i]) and not s.cards.any(func(c: Dictionary) -> bool: return c.id == pooled.id):
				s.cards[i] = pooled
				break
	run.card_key = ""
	run._show_cards()
	for i in 3: await process_frame

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "sus"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.level = 3; s.xp = s.next_xp; s._check_level()
	var sheets := [[0, 1, 2], [3, 4, 5], [6, 7, 5]]
	for n in sheets.size():
		await force(run, sheets[n])
		await hold(run, 0.7)
		await shot("%s-backs-%d" % [prefix, n + 1])
	await force(run, [3, 5, 4])
	await hold(run, 0.7)
	run.reveal_card(1)
	var marks := [0.12, 0.55, 1.0, 1.22, 1.32, 1.5]
	var done := 0.0
	var names := "abcdef"
	for k in marks.size():
		await hold(run, float(marks[k]) - done)
		done = float(marks[k])
		await shot("%s-roll-%s" % [prefix, names[k]])
	quit()
