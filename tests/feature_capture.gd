extends SceneTree
## Looks at the 2026-10-16 features in a real window: perk choice, special draw, laser, seekers, cold zone, parry, stun, attribute window.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/feature_capture.gd -- <prefix>
## Opens a window; run it with a timeout.

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func frames(n: int) -> void:
	for i in n: await process_frame

func new_run(ship: String) -> Node:
	root.get_node("App").selected_ship = ship
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	run.state.spawning = false
	return run

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "feat"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	# Perk choice and the attribute window.
	var run: Node = await new_run("orion")
	var s: RefCounted = run.state
	s.level = 9; s.xp = s.next_xp
	await frames(4)
	await shot(prefix + "-perk-10")
	s.apply_perk(0)
	await frames(3)
	run.attribute_panel.set_expanded(true)
	await frames(4)
	await shot(prefix + "-attribute-open")
	run.queue_free()
	await frames(2)
	# Special draw from a boss.
	run = await new_run("orion")
	s = run.state
	s.queue_special_draw()
	await frames(30)
	await shot(prefix + "-special-deal")
	run.reveal_all_cards()
	await frames(40)
	await shot(prefix + "-special-revealed")
	run.queue_free()
	await frames(2)
	# Laser, seekers, cold zone, stun, parry.
	run = await new_run("orion")
	s = run.state
	s.stats["perk_laser"] = 1.0
	s.stats["seeker"] = 1.0
	s.stats["frost_shot"] = 1.0
	s.stats["perk_parry"] = 1.0
	s.stats["shock_stun"] = 1.0
	for k in 7: s.spawn_enemy(Vector2(520 + k * 85, 300 + (k % 3) * 60), k % 3)
	s.fields.append({"pos": Vector2(900, 360), "radius": 110.0, "power": 0.4, "life": 5.0, "shot": true})
	s.enemies[0].stun_time = 2.0
	s.enemies[0].pos = Vector2(760, 330)
	for i in 20: await physics_frame
	for k in 4: s.seekers.append({"pos": Vector2(700 + k * 40, 200 + k * 30), "velocity": Vector2(120, 40), "life": 3.0, "gen": 0})
	s.hostile.append({"pos": Vector2(690, 380), "velocity": Vector2(-60, 0), "damage": 5.0, "radius": 5.0, "source": 6, "age": 0.0})
	s.try_parry()
	await frames(5)
	Input.warp_mouse(Vector2(900, 330))
	for i in 12: await physics_frame
	await shot(prefix + "-combat")
	quit()
