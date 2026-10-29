extends SceneTree
## Captures the death screens (mission report, record entry) and the leaderboard for a visual check. Not part of the suite.
func _initialize() -> void: call_deferred("go")
func shot(name: String) -> void:
	for i in 20: await process_frame
	root.get_texture().get_image().save_png("res://validation/%s.png" % name)
func go() -> void:
	root.get_node("App").allow_skip_record = true
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	run.state.elapsed = 312.4; run.state.score = 18420; run.state.level = 12; run.state.kills = 247; run.state.total_damage = 9130
	run.state.finish()
	await shot("result_0_report")
	run.result.page = "identity"; run._render_result()
	await shot("result_1_id")
	run.result.student_id = "20514"; run.result.input_stage = "name"; run._render_result()
	await shot("result_2_name")
	run.result.saved = true; run.result.rank = 1; run.result.page = "stats"; run._render_result()
	await shot("result_4_saved")
	run.queue_free()
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.open_ranking()
	await shot("result_3_ranking")
	print("RESULT_CAPTURE done")
	quit()
