extends SceneTree
## Checks 성능 기록 end to end (2026-10-24): a run with the recorder on plays a crowd and a boss for a while off screen, is left, and
## the report must exist with its sections. Rendering: godot --path . --no-window --resolution 1280x720 -s tests/perf_record_check.gd
func _initialize() -> void: call_deferred("go")

func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var app: Node = root.get_node("App")
	app.perf_record = true
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 3: await process_frame
	if run.modal_kind != "": run._resume()
	var s: RefCounted = run.state
	s.max_hp = 1.0e6; s.hp = 1.0e6
	s.elapsed = 100.0
	for i in 240:
		if i == 60:
			s.enemies.clear()
			s.BossFlow.begin(s, 13)
		if not s.cards.is_empty(): s.choose_card(0)
		await process_frame
	run.queue_free()
	await process_frame
	await process_frame
	var path: String = app.last_perf_report
	print("PERF_REPORT_PATH ", path)
	if path != "" and FileAccess.file_exists(path): print(FileAccess.get_file_as_string(path))
	app.perf_record = false
	quit()
