extends SceneTree
## Checks 성능 기록 end to end (2026-10-24): a run with the recorder on plays a crowd and a boss for a while off screen, is left, and
## the report must exist with its sections. Rendering: godot --path . --no-window --resolution 1280x720 -s tests/perf_record_check.gd
func _initialize() -> void: call_deferred("go")

func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	if int(ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame", 0)) != 2:
		push_error("physics catch-up ceiling is not 2")
		quit(1)
		return
	var app: Node = root.get_node("App")
	app.perf_record = true
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 3: await process_frame
	if run.modal_kind != "": run._resume()
	var s: RefCounted = run.state
	s.max_hp = 1.0e6; s.hp = 1.0e6
	s.elapsed = 100.0
	# Headless frames can advance too quickly to reach the recorder's real-time
	# half-second window. Force several diagnostic windows so this remains an
	# end-to-end persistence test rather than merely a smoke run.
	var world: Node = run.get_node("World")
	if world.recorder == null: world.recorder = preload("res://scripts/meta/perf_recorder.gd").new()
	world.recorder.output_dir = "res://validation"
	s.owned["full_guard"] = 1; s.stats["full_guard"] = 20.0
	for i in 240:
		if i == 60:
			s.enemies.clear()
			s.BossFlow.begin(s, 13)
		if not s.cards.is_empty(): s.choose_card(0)
		await process_frame
		if i % 48 == 0:
			world._diag_wait = 0.0
			world._publish_diagnosis(0.5)
	if world.recorder.samples.is_empty():
		world.recorder.window(world, {}, 1.0, 1.0, 1, 60.0, 16.67, {"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)})
	# Persist directly so the test verifies the recorder independently of the
	# SceneTree's deferred teardown order; production still saves in _exit_tree.
	print("PERF_SAMPLE_COUNT ", world.recorder.samples.size())
	world.recorder.finish(world.state)
	app.last_perf_report = world.recorder.save()
	var owned := 0.0
	for row: Dictionary in world.recorder.telemetry.export().cards: owned = maxf(owned, float(row.owned_seconds))
	print("PERF_RESULT ", world.recorder.result.ship, " owned_max=", owned, " elapsed=", world.state.elapsed)
	world.recorder = null
	run.queue_free()
	await process_frame
	await process_frame
	var path: String = app.last_perf_report
	print("PERF_REPORT_PATH ", path)
	var json_path := path.trim_suffix(".txt") + ".json"
	if path == "" or not FileAccess.file_exists(path): push_error("performance text report was not saved"); app.perf_record = false; quit(1); return
	if not FileAccess.file_exists(json_path): push_error("performance JSON report was not saved"); app.perf_record = false; quit(1); return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not data is Dictionary or not data.has("performance_summary") or not data.has("balance") or data.samples.is_empty():
		push_error("performance JSON misses engine/balance telemetry")
		app.perf_record = false; quit(1); return
	var measured: Dictionary = data.samples[data.samples.size() - 1].get("sections", {})
	for key: String in ["run_physics", "run_pre", "hud_update", "world_process"]:
		if not measured.has(key):
			push_error("performance JSON misses section %s" % key)
			app.perf_record = false; quit(1); return
	print(FileAccess.get_file_as_string(path))
	app.perf_record = false
	quit()
