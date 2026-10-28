extends SceneTree
const Outbox = preload("res://scripts/meta/leaderboard_outbox.gd")
const Recorder = preload("res://scripts/meta/perf_recorder.gd")
const State = preload("res://scripts/core/run_state.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func verify() -> void:
	await process_frame
	var folder := "user://performance-cloud-test"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var config := folder.path_join("leaderboard.json")
	var f := FileAccess.open(config, FileAccess.WRITE)
	if f == null: push_error("cannot create test config"); quit(1); return
	f.store_string(JSON.stringify({"url":"https://example.invalid", "event":"test", "token":"test-token"})); f.close()
	var outbox := Outbox.new(config, folder)
	var payload := {"version":1, "id":"test-report-1234", "ship":"orion", "duration":1.0, "created_at":"2026-10-24", "summary":"ok", "samples":[{"t":0}], "spikes":[]}
	check(outbox.enqueue_performance(payload), "performance report queued")
	var restored := Outbox.new(config, folder)
	check(restored.perf_pending.has(payload.id), "performance queue survives restart")
	check(restored.first_performance().id == payload.id, "first queued performance report")
	check(restored.acknowledge_performance(payload.id), "performance report acknowledged")
	var s := State.new(); s.setup(root.get_node("App").source_catalog, 1); s.apply_ship("orion") # a run without a ship is not sent (2026-10-28)
	var sample := {"t":0.0, "fps":60.0, "frame_ms":16.67, "logic_ms":1.0, "gpu_ms":2.0, "draw_calls":10, "sections":{}, "enemies":0, "enemy_shots":0, "shots":0, "gems":0, "boss_hazards":0, "quality":2, "context":"일반"}
	var recorder := Recorder.new(); recorder.samples.append(sample); var second: Dictionary = sample.duplicate(); second.t = 1.0; recorder.samples.append(second)
	var cloud := recorder.cloud_payload(s)
	check(cloud.id is String and cloud.samples.size() == 2 and cloud.summary is String, "recorder builds downloadable payload")
	print("PERFORMANCE_CLOUD_QUEUE failures=%d" % failures)
	quit(1 if failures else 0)
