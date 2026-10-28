extends SceneTree
## Hidden capture of 해킹 (2026-10-28): hacked shooters firing purple shots at others, a hack shot in flight and the hack moment.
##   godot --path . --no-window --audio-driver Dummy -s tests/hack_capture.gd -- <prefix>
const Hack = preload("res://scripts/combat/hack.gd")

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "hack"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.stats["hack"] = 1.0; s.stats["hack_max"] = 1.0
	s.hp = 1e6; s.max_hp = 1e6
	var spots := [Vector2(400, 260), Vector2(560, 200), Vector2(760, 240), Vector2(900, 330), Vector2(480, 380), Vector2(700, 400)]
	var kinds := [6, 0, 7, 1, 8, 2]
	var list: Array = []
	for i in spots.size():
		var e: Dictionary = s.spawn_enemy(spots[i], kinds[i])
		e.pos = spots[i]; e.velocity = Vector2.ZERO; e.hp = 5000.0; e.max_hp = 5000.0; e.screen_time = 5.0
		list.append(e)
	Hack.apply(s, list[0]); Hack.apply(s, list[2])
	for i in 40: await physics_frame
	for e: Dictionary in list: e.pos = spots[list.find(e)]
	s.hack_shots.append({"pos": Vector2(640, 520), "velocity": Vector2(0, -620), "target": int(list[5].id), "age": 0.0, "bounces": 0, "hit": {}})
	Hack.apply(s, list[4])
	for i in 6: await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % prefix)
	print("CAPTURED ", prefix, " ally=", s.ally_shots.size())
	quit()
