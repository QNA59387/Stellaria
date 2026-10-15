extends SceneTree
## Hidden, silent capture of the card hover emphasis and the aim point (user request 2026-10-15):
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/card_hover_capture.gd -- <prefix>
## <prefix>-hover-a..d.png all three cards turned, the middle one hovered (start, mid, settled, left),
## <prefix>-aim.png the crosshair over an enemy during play.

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
	var prefix := String(arguments[0]) if arguments.size() > 0 else "hover"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.level = 3; s.xp = s.next_xp; s._check_level()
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
	for i in 3: run.reveal_card(i)
	await hold(run, 1.4)
	# Hover the middle card (the cards sit side by side around the middle of the screen).
	root.warp_mouse(Vector2(640, 390))
	Input.parse_input_event(_motion(Vector2(640, 390)))
	await hold(run, 0.06)
	await shot(prefix + "-hover-a")
	await hold(run, 0.12)
	await shot(prefix + "-hover-b")
	await hold(run, 0.5)
	await shot(prefix + "-hover-c")
	root.warp_mouse(Vector2(20, 20))
	Input.parse_input_event(_motion(Vector2(20, 20)))
	await hold(run, 0.5)
	await shot(prefix + "-hover-d")
	quit()

func _motion(at: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	return event
