extends SceneTree
## One ranking entry per participant (same 학번 + name; the newest record stands), the profile's 지난 기록 lists all of their records,
## and an admin rename or delete covers all of them (2026-10-30 user). Headless, on a scratch score file.
const Ranking = preload("res://scripts/ui/ranking.gd")
const Store = preload("res://scripts/meta/score_store.gd")
const PATH := "user://ranking_profile_test.json"
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func verify() -> void:
	if FileAccess.file_exists(PATH): DirAccess.remove_absolute(PATH)
	var store := Store.new(PATH)
	var rows := [
		{"id": "a1", "name": "10101 김철수", "score": 900, "time": 100.0, "date": "2026-10-30T10:00:00"},
		{"id": "a2", "name": "10101 김철수", "score": 300, "time": 40.0, "date": "2026-10-30T11:00:00"},
		{"id": "b1", "name": "10102 이영희", "score": 500, "time": 60.0, "date": "2026-10-30T10:30:00"},
		{"id": "c1", "name": "10101 김철순", "score": 100, "time": 20.0, "date": "2026-10-30T09:00:00"},
	]
	check(store._write(rows), "scratch rows written")
	var ranking := Ranking.new()
	root.add_child(ranking)
	ranking.setup(PATH, root.get_node("App").source_catalog)
	await process_frame
	var listed: Array = ranking.ranked()
	check(listed.size() == 3, "one entry per participant (%d)" % listed.size())
	check(String(listed[0].id) == "b1" and String(listed[1].id) == "a2", "the newest record stands for 김철수 (300, not the older 900)")
	check(listed.any(func(r: Dictionary) -> bool: return String(r.id) == "c1"), "same 학번 with another name is another participant")
	ranking.open_detail(listed[1])
	ranking.set_detail_tab(2)
	var lines: Array[String] = ranking.detail_lines()
	check(lines.size() == 2 and lines[0].contains("300점") and lines[1].contains("900점"), "지난 기록 lists both records, newest first")
	check(ranking.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "지난 기록 2"), "the profile has a 지난 기록 tab with the count")
	ranking.open_detail(ranking.history_of(listed[1])[1])
	check(String(ranking.detail_row.id) == "a1", "an older record opens from the history")
	ranking.close_detail()
	ranking.submit_pin("1128")
	ranking.begin_edit(ranking.ranked()[1])
	ranking.confirm_admin("10101 김철민")
	var renamed: Array = store.load_rows().filter(func(r: Dictionary) -> bool: return String(r.name) == "10101 김철민")
	check(renamed.size() == 2, "an admin rename covers every record of the participant")
	var target: Dictionary = ranking.ranked().filter(func(r: Dictionary) -> bool: return String(r.name) == "10101 김철민")[0]
	ranking.begin_delete(target)
	ranking.confirm_admin()
	var left: Array = store.load_rows()
	check(left.size() == 2 and not left.any(func(r: Dictionary) -> bool: return String(r.name) == "10101 김철민"), "an admin delete removes every record of the participant")
	check(ranking.ranked().size() == 2, "the list follows")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("RANKING_PROFILE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
