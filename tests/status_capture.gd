extends SceneTree
## Buff pickups, HUD icons, enemy status marks, the sniper warning and its shots, in a real window. Run with a timeout.
func _initialize() -> void: call_deferred("capture")
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)
func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "status"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "piercer"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.hp = 1e6; s.max_hp = 1e6
	var kinds := ["explosion", "repair", "phase", "rapid", "triple", "pierce", "overcharge", "absorb"]
	for i in kinds.size(): s.buff_pickups.append({"pos": Vector2(160 + i * 120, 560), "kind": kinds[i], "age": 0.0})
	s.active_buffs["rapid"] = 8.0; s.active_buffs["pierce"] = 5.5; s.active_buffs["triple"] = 2.4
	s.shield_lock = 7.0
	var a: Dictionary = s.spawn_enemy(Vector2(500, 250), 2); a.hp = 60.0; a.burn = 1.0; a.burn_time = 4.0; a.velocity = Vector2.ZERO
	var b: Dictionary = s.spawn_enemy(Vector2(700, 250), 2); b.hp = 70.0; b.velocity = Vector2.ZERO
	s.fields.append({"pos": Vector2(700, 250), "radius": 90.0, "power": 0.4, "life": 9.0, "shot": true})
	var c: Dictionary = s.spawn_enemy(Vector2(900, 250), 2); c.stun_time = 4.0; c.velocity = Vector2.ZERO
	var d: Dictionary = s.spawn_enemy(Vector2(300, 250), 2); d.hp = 80.0; d.buff_stacks = 1; d.velocity = Vector2.ZERO
	var e7: Dictionary = s.spawn_enemy(Vector2(300, 400), 7); e7.hp = 80.0; e7.buff_stacks = 1; e7.velocity = Vector2.ZERO
	var sniper: Dictionary = s.spawn_enemy(Vector2(1000, 400), 22); sniper.warning = 0.5; sniper.aim = s.player; sniper.velocity = Vector2.ZERO; sniper.speed = 0
	s.hostile.append({"pos": Vector2(300, 400), "velocity": Vector2(-300, 0), "damage": 5.0, "radius": 3.0, "source": 22, "age": 0.0})
	s.ult_charge = 43.0
	s.active_buffs["rapid"] = 8.0
	for kind in ["freeze", "nova", "sun"]: s.stats[kind] = 1.0
	await create_timer(0.7).timeout
	await shot(prefix + "-all")
	quit()
