extends SceneTree
const Recorder = preload("res://scripts/meta/perf_recorder.gd")
var failures := 0
var checks := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var sample := {"logic_ms": 1.0, "gpu_ms": 0.4, "engine": {"process_ms": 900.0, "physics_ms": 500.0}, "sections": {"world": 10.0, "sec_prisms_enemy_loop": 6.0, "body": 3.0, "status": 2.0, "sec_ship": 2.0, "ship_trail": 1.0, "cached_bodies": 3.0, "glow": 2.0, "hud_update": 0.5, "glow_spots": 1200.0, "run_physics": 1.5}}
	var parts := {}
	for row: Array in Recorder.causes(sample): parts[row[0]] = row[1]
	check(parts["기타 그리기"] == 2.0, "child canvases do not subtract from world timer")
	check(parts["운석 캐시"] == 3.0, "cached canvas cost is not lost")
	check(not parts.has("상태 표시") and not parts.has("기체 궤적"), "nested timers counted once")
	check(not parts.has("glow_spots"), "count is not milliseconds")
	check(not parts.has("미계측 물리 처리") and not parts.has("미계측 UI·엔진 처리"), "incompatible monitor windows do not create false residuals")
	check(parts["GPU 렌더(별도)"] == 0.4, "GPU reported separately, not inferred wait")
	var legacy := {"logic_ms": 1.0, "gpu_ms": 0.0, "sections": {"world": 5.0, "body": 3.0}}
	var legacy_parts := {}
	for row: Array in Recorder.causes(legacy): legacy_parts[row[0]] = row[1]
	check(legacy_parts.get("운석 그리기", 0) == 3.0, "old reports retain body timing without parent section")
	# Persistence is independent of the separate physics-limit policy test.
	var recorder := Recorder.new()
	recorder.started = "perf-accounting-test-%d" % Time.get_ticks_usec()
	recorder.output_dir = "res://validation"
	sample.merge({"t": 1.0, "fps": 60.0, "frame_ms": 16.67})
	recorder.samples.append(sample)
	var path := recorder.save()
	check(path != "" and FileAccess.file_exists(path), "text report saved")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.trim_suffix(".txt") + ".json"))
	check(data is Dictionary and data.samples[0].engine.process_ms == 900.0, "raw engine monitors preserved in JSON")
	var report := FileAccess.get_file_as_string(path)
	check(report.contains("운석 캐시") and not report.contains("미계측 UI·엔진 처리"), "persisted report includes cache without false residual")
	print("PERF_ACCOUNTING_REPORT ", path)
	print("PERF_ACCOUNTING checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
