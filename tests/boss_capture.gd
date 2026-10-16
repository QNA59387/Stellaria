extends SceneTree
## Looks at the boss presentation in a real window (bar, title cards, shards, lasers, death). Run with a timeout.
##   godot --path . --audio-driver Dummy --disable-vsync -s tests/boss_capture.gd -- <prefix>

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "boss"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e7; s.max_hp = 1e7
	s.elapsed = 119.9
	await create_timer(1.3).timeout
	await shot(prefix + "-a-intro")
	await create_timer(2.6).timeout
	var boss: Dictionary = s.BossFlow.current(s)
	boss.pos = Vector2(760, 330)
	await shot(prefix + "-b-bar")
	s.Effects.damage(s, boss, 700.0)
	await create_timer(0.15).timeout
	await shot(prefix + "-c-hit")
	await create_timer(1.2).timeout
	boss.hp = boss.max_hp * 0.5002
	s.Effects.damage(s, boss, 10.0)
	await create_timer(0.6).timeout
	await shot(prefix + "-d-phase")
	# A shot against a shard, and the telegraphed laser.
	var shards: Array = s.SpecialEnemies.boss_shards(boss, s.elapsed)
	if not shards.is_empty():
		var at: Vector2 = shards[0]
		s.fire_bullet(at + Vector2(-60, 0), Vector2.RIGHT, 5.0)
	boss.warning = 1.2
	boss.aim = s.player
	await create_timer(0.12).timeout
	await shot(prefix + "-e-shard")
	boss.hp = 0.0
	s.Effects.damage(s, boss, 1.0)
	await create_timer(0.9).timeout
	await shot(prefix + "-f-death")
	await create_timer(1.1).timeout
	await shot(prefix + "-g-finale")
	await create_timer(1.3).timeout
	await shot(prefix + "-h-felled")
	quit()
