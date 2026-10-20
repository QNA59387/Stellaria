extends SceneTree
## Boss redesign W2 captures: the shared presentation on the real run screen. Start off screen and
## hidden (no focus):
##   godot --path . --audio-driver Dummy --disable-vsync --position 9000,9000 -s tests/boss_fx_capture.gd -- <prefix>
## Writes validation/<prefix>-{rest,charge,phase-a,phase-b,phase-c,transform,death}.png.

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var prefix := String(arguments[0]) if arguments.size() > 0 else "boss-fx"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.player = Vector2(640, 560)
	for i in 4: await process_frame
	if run.modal_kind != "": run._resume()
	var boss: Dictionary = s.BossFlow.begin(s, 13)
	s.boss_intro = 0.0
	boss.pos = Vector2(640, 300); boss.velocity = Vector2.ZERO; boss.age = 10.0
	run._update_hud()
	await shot(prefix + "-rest")
	# Charge darkening at full level.
	s.BossFx.charge(s, 3.0)
	for i in 10: s.BossFx.advance(s, 0.05)
	await shot(prefix + "-charge")
	s.BossFx.end_charge(s)
	for i in 10: s.BossFx.advance(s, 0.05)
	# Phase change: three moments of the freeze (flash, swell and crack, settling).
	boss.hp = boss.max_hp * 0.49
	s.BossFlow.step(s, boss, 0.016, 0.016)
	await shot(prefix + "-phase-a")
	s.BossFx.advance(s, 0.35)
	await shot(prefix + "-phase-b")
	s.BossFx.advance(s, 0.5)
	await shot(prefix + "-phase-c")
	# Transformation frame (final boss).
	s.enemies.clear()
	s.encounter_stage = "intermission"
	s.final_boss_spawned = false
	var eye: Dictionary = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	eye.pos = Vector2(640, 300); eye.velocity = Vector2.ZERO; eye.age = 10.0
	s.BossFx.start_transform(s, eye, 3.0)
	s.BossFx.advance(s, 1.3)
	await shot(prefix + "-transform")
	# Killing blow: slow motion and the flash over the explosion.
	s.BossFx.advance(s, 2.0)
	eye.hp = 0
	s.BossFlow.defeated(s, eye)
	s.enemies.erase(eye)
	await shot(prefix + "-death")
	quit()
