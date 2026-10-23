extends SceneTree
const Snapshot = preload("res://scripts/meta/shared_run_report.gd")
const Report = preload("res://scripts/meta/report.gd")
const Outbox = preload("res://scripts/meta/leaderboard_outbox.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(note)
func verify() -> void:
	var catalog: Dictionary = root.get_node("App").source_catalog
	var s := preload("res://scripts/core/run_state.gd").new()
	s.setup(catalog, 123)
	s.apply_ship("splitter")
	s.start_upgrade = "su_splitter_beam"
	s.score = 12345; s.elapsed = 60; s.damage_taken = 17; s.orbs_collected = 23; s.shots_fired = 81
	s.owned[catalog.upgrades[0].id] = 2
	s.kills_by_kind[0] = 7
	var badges := preload("res://scripts/meta/badges.gd").event_run_badges(s)
	var snapshot := Snapshot.build(s, catalog, badges)
	check(Snapshot.valid_groups(snapshot.report_groups), "real run builds a valid bounded report")
	check(snapshot.orbs_collected == 23 and snapshot.damage_taken == 17 and snapshot.shots_fired == 81, "previously missing counters are captured")
	var serialized := JSON.stringify(snapshot.report_groups)
	check(serialized.contains("녹뢰 광선") and serialized.contains(String(catalog.upgrades[0].name)), "starting upgrade and card names are stored")
	check(serialized.contains("적 종류별 처치") and serialized.contains("기체 표시 능력치"), "enemy breakdown and final ship display stats included")
	s.owned.clear(); s.orbs_collected = 0
	check(JSON.stringify(snapshot.report_groups) == serialized and snapshot.orbs_collected == 23, "snapshot stays immutable after the run resets")
	var row := {"id":"synthetic-full-report", "name":"12345 테스트", "score":12345, "time":60.0, "ship":"splitter"}
	row.merge(snapshot)
	var wire := Outbox.upload_row(row)
	check(Outbox._valid_row(wire), "complete snapshot survives JSON transport")
	check(JSON.stringify(Report.ranking_detail_groups(wire)).contains("12345 테스트"), "unmasked full identity appears in report")
	var ranking := preload("res://scripts/ui/ranking.gd").new()
	root.add_child(ranking)
	var path := OS.get_temp_dir().path_join("stellaria-report-%d.json" % Time.get_ticks_usec())
	ranking.setup(path, catalog)
	ranking.open_detail(wire)
	ranking.set_detail_tab(1)
	check(ranking.detail_tab == 1 and "\n".join(ranking.detail_lines()).contains("녹뢰 광선"), "remote detail shows full stats including starting upgrade")
	ranking.free()
	var store := preload("res://scripts/meta/score_store.gd").new(path)
	var flow := preload("res://scripts/meta/result_flow.gd").new()
	flow.student_id = "12345"; flow.player_name = "테스트"; flow.prepare(s)
	check(flow.save(s, store, catalog), "real result flow saves extended report")
	var saved: Array = store.load_rows()
	check(saved.size() == 1 and saved[0].has("report_groups"), "report persists through local save and reload")
	DirAccess.remove_absolute(path)
	check(not Snapshot.valid_groups([["bad", [["name", {}]]]]), "reject object injection in display text")
	check(not Snapshot.valid_groups([["bad", [["name", "x".repeat(257)]]]]), "reject unbounded text")
	var bad := wire.duplicate(true); bad.report_groups = [["bad", "oops"]]
	check(not Outbox._valid_row(bad), "remote malformed report cannot enter the cache")
	for item: Dictionary in catalog.upgrades: s.owned[item.id] = 3
	var full_inventory := Snapshot.build(s, catalog, badges)
	check(Snapshot.valid_groups(full_inventory.report_groups), "entire current card catalog fits report row budget")
	check(JSON.stringify(full_inventory).to_utf8_buffer().size() < 30000, "entire current card catalog leaves room inside server payload limit")
	print("SHARED_RUN_REPORT checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
