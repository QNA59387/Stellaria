extends SceneTree
## One look at the final boss bar in phase 3 with the draw-call count (not in the suite).
func _initialize() -> void: call_deferred("go")
func wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until: await process_frame
func go() -> void:
	root.get_node("App").ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await wait(0.5)
	var s = run.state
	s.spawning = false; s.invincible = 1e9
	var e: Dictionary = s.BossFlow.begin(s, 14)
	e.phase = 3; e.bar = 2
	await wait(6.0)
	var draws := 0.0
	for i in 60:
		await process_frame
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("BOSSBAR draws=%.0f" % (draws / 60.0))
	root.get_texture().get_image().get_region(Rect2i(0, 0, 1920, 330)).save_png("res://validation/boss_bar_after.png")
	quit()
