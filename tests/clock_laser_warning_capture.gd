extends SceneTree
## Captures the real #13 rotating-laser warning with physics held still.
## godot --path . --audio-driver Dummy --position 9000,9000 -s res://tests/clock_laser_warning_capture.gd

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	run.set_physics_process(false)
	var state: RefCounted = run.state
	state.spawning = false
	state.player = Vector2(960, 560)
	var boss: Dictionary = state.BossFlow.begin(state, 13)
	state.boss_intro = 0.0
	boss.pos = Vector2(640, 300)
	boss.velocity = Vector2.ZERO
	boss.speed = 0.0
	boss.phase = 2
	boss.screen_time = 3.0
	state.BossMoves.begin(state, boss, 13)
	state.BossMoves.fire(state, boss)
	assert(state.boss_hazards.size() == 1 and bool(state.boss_hazards[0].get("clock", false)))
	state.boss_hazards[0].age = float(state.boss_hazards[0].delay) * 0.72
	state.paused = true
	run._update_hud()
	for frame in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/clock-laser-warning-sector.png")
	print("CLOCK_LASER_WARNING_CAPTURED")
	quit()
