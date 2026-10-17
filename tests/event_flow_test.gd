extends SceneTree
## P5-01 checkpoint C: result screen, ID/name entry, save, ranking screen and admin flow,
## driven through the real scenes with synthetic participants. The score file lives in a
## fresh folder under the OS temp directory; the project's user:// save is never touched.
const Badges = preload("res://scripts/meta/badges.gd")
const Store = preload("res://scripts/meta/score_store.gd")
const Ranking = preload("res://scripts/ui/ranking.gd")
var checks := 0
var failures := 0
var work := ""
var app: Node
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func all_text(node: Node) -> String:
	var parts: Array[String] = []
	if node is Label or node is Button: parts.append(node.text)
	for child: Node in node.get_children(): parts.append(all_text(child))
	return "\n".join(parts)

func key(code: Key, shift: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code; event.physical_keycode = code; event.pressed = true; event.shift_pressed = shift
	return event

func action(name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name; event.pressed = true
	return event

func new_run() -> Node:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	return run

func enter(run: Node) -> void:
	# One ENTER press on the result screen, outside the 0.25 s double-press guard.
	run.result.last_submit = -1000.0
	if is_instance_valid(run.result_input): run.result_input.text_submitted.emit(run.result_input.text)
	else: run._unhandled_input(action("confirm_action"))

func type_text(run: Node, text: String) -> void:
	run.result_input.text = text
	run.result_input.text_changed.emit(text)

func finish_run(run: Node, score: int, elapsed: float, level: int, kills: int) -> void:
	run.state.score = score-int(elapsed)*10; run.state.elapsed = elapsed; run.state.level = level; run.state.kills = kills
	run.state.total_damage = kills*120.0; run.state.max_combo = kills/3
	run.state.finish()

func stored() -> Array:
	return Store.new(app.score_store_path).load_rows()

func remove_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for file: String in dir.get_files():
		FileAccess.set_read_only_attribute(path.path_join(file),false)
		dir.remove(file)
	for sub: String in dir.get_directories(): remove_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)

func verify() -> void:
	app = root.get_node("App")
	var real := ProjectSettings.globalize_path(Store.DEFAULT_PATH)
	var real_existed := FileAccess.file_exists(real)
	var real_before := FileAccess.get_file_as_bytes(real) if real_existed else PackedByteArray()
	work = OS.get_temp_dir().path_join("stellaria-godot-flow-%08x%08x" % [randi(),randi()])
	check(app.score_store_path == Store.DEFAULT_PATH,"the game saves under user:// by default")
	app.score_store_path = work.path_join("scores.json")

	# --- First participant: result pages, input rules, save.
	var run := new_run(); await process_frame
	run.state.mid_boss_started_at = 180.0; run.state.elapsed = 221.5
	run.state.kills_by_kind = {0:30,13:1}; run.state.mid_boss_time = 41.5; run.state.chests_opened = 3
	finish_run(run,34210,305.25,21,260)
	check(run.modal_kind == "result" and run.overlay.visible and run.result.page == "stats" and run.result.tab == 0 and not run.result.saved,"a finished run opens the report on the badge tab")
	var badge_list: Node = run.modal_column.find_child("BadgeList",true,false)
	var badge_text := "\n".join(run.result_badge_lines())
	check(badge_list != null and badge_list.get_child_count() == 5 and run.result_badge_lines().size() == 5 and badge_text.contains("[동] 최고 점수   34,210   →   70,000 이상") and badge_text.contains("[동] 보스 격파   중간 보스 격파   →   최종 보스 격파") and all_text(badge_list).contains("최고 점수") and all_text(badge_list).contains("34,210"),"five badge lines with this run's values and the next condition")
	check(run.result.run_badges.size() == 5 and int(run.result.run_badges.score) == 1 and int(run.result.run_badges.survival) == 1 and int(run.result.run_badges.kills) == 1 and int(run.result.run_badges.boss) == 1 and int(run.result.run_badges.combo) == Badges.tier_for(Badges.EVENT_BADGES[3],run.state.max_combo),"badge grades follow the event thresholds (user decision 2026-10-13)")
	run._unhandled_input(action("switch_report"))
	var groups: Node = run.modal_column.find_child("StatGroups",true,false)
	check(run.result.tab == 1 and groups != null and groups.get_child_count() == 4 and all_text(groups.get_child(0)).contains("최종 점수") and all_text(groups.get_child(0)).contains("34,210"),"TAB switches to four statistic groups")
	run._unhandled_input(action("ui_left"))
	check(run.result.tab == 0,"arrow keys switch back")
	check(not FileAccess.file_exists(app.score_store_path),"nothing is written before the participant confirms")
	enter(run)
	check(run.result.page == "identity" and run.result.input_stage == "id" and is_instance_valid(run.result_input) and run.result_input.max_length == 5,"ENTER opens the five-digit ID field")
	type_text(run,"12a4-5x6789")
	check(run.result_input.text == "12456" and run.result.student_id == "12456","the ID field keeps digits only, at most five")
	type_text(run,"1234")
	enter(run)
	check(run.result.input_stage == "id" and run.result_message.text == "학번은 숫자 5자리로 입력해주세요." and run.result_input.text == "1234","a short ID is refused with a message and kept in the field")
	type_text(run,"12345"); enter(run)
	check(run.result.input_stage == "name" and run.result_input.max_length == 12 and run.result_input.text == "" and run.result_message.text == "","a full ID moves on to the name field")
	enter(run)
	check(not run.result.saved and run.result_message.text == "이름을 입력해주세요.","an empty name is refused")
	type_text(run,"   "); enter(run)
	check(not run.result.saved and run.result_message.text == "이름을 입력해주세요.","a blank name is refused")
	type_text(run,"홍길동")
	run.result.last_submit = Time.get_ticks_msec()/1000.0
	run.result_input.text_submitted.emit("홍길동")
	check(not run.result.saved and not FileAccess.file_exists(app.score_store_path),"a second ENTER within 0.25 s is ignored")
	enter(run)
	check(run.result.saved and run.result.page == "stats" and run.result.rank == 1 and run.result_message.text == "기록 저장 완료 · 현재 1위","the name saves the record and shows the rank")
	var rows := stored()
	check(rows.size() == 1 and rows[0].name == "12345 홍길동" and rows[0].id == run.state.run_id and rows[0].score == 34210 and rows[0].level == 21 and is_equal_approx(rows[0].time,305.25),"the saved row holds this participant's result")
	check(rows[0].badges == run.result.run_badges and rows[0].kills == 260 and is_equal_approx(rows[0].mid_boss_time,41.5) and rows[0].final_boss_time == null and rows[0].chests_opened == 3 and String(rows[0].started_at).length() == 19 and String(rows[0].ended_at).length() == 19,"badges, boss times and play times are stored")
	run.result.last_submit = -1000.0; run.result.save(run.state,Store.new(app.score_store_path),app.source_catalog)
	check(stored().size() == 1,"saving the same run again adds nothing")
	var first_id: String = run.state.run_id
	run.queue_free(); await process_frame

	# --- Second participant right after: no leakage, ranking by score.
	run = new_run(); await process_frame
	check(run.result.student_id == "" and run.result.player_name == "" and not run.result.saved and run.result.message == "" and run.state.run_id != first_id and run.state.kills == 0,"the next run starts with empty entry fields and its own run id")
	finish_run(run,91000,612.0,34,700)
	enter(run); type_text(run,"54321"); enter(run); type_text(run,"김철수"); enter(run)
	rows = stored()
	check(run.result.saved and run.result.rank == 1 and rows.size() == 2 and rows[0].name == "54321 김철수" and rows[1].name == "12345 홍길동" and rows[1].score == 34210,"the second participant ranks first and the first record is unchanged")
	check(rows[0].mid_boss_time == null and int(rows[0].chests_opened) == 0 and rows[0].badges != rows[1].badges,"the second record carries none of the first run's details")
	run.queue_free(); await process_frame

	# --- A failed save is visible, keeps the entry and can be retried.
	run = new_run(); await process_frame
	finish_run(run,500,40.0,3,12)
	enter(run); type_text(run,"11111"); enter(run); type_text(run,"실패후재시도")
	FileAccess.set_read_only_attribute(app.score_store_path,true)
	enter(run)
	check(not run.result.saved and run.result.page == "identity" and run.result.input_stage == "name" and run.result_message.text.begins_with("저장 실패") and run.result_input.text == "실패후재시도","a failed save shows a message and keeps the typed name")
	check(stored().size() == 2,"the existing records survive the failed save")
	FileAccess.set_read_only_attribute(app.score_store_path,false)
	enter(run)
	check(run.result.saved and run.result.rank == 3 and stored().size() == 3,"the same ENTER saves once the file is writable")
	var buttons: Array = run.modal_column.find_children("*","Button",true,false)
	check(buttons.any(func(b: Button) -> bool: return b.text == "메인 메뉴 / ENTER") and buttons.any(func(b: Button) -> bool: return b.text == "다시 출격"),"after saving the report offers the menu and another run")
	run.queue_free(); await process_frame

	# --- Ranking screen.
	var ranking := Ranking.new()
	root.add_child(ranking); ranking.setup(app.score_store_path,app.source_catalog); await process_frame
	check(ranking.row_buttons.size() == 3 and ranking.row_buttons[0].text.begins_with("1위   54321 김철수") and ranking.row_buttons[0].text.contains("91,000   [은]") and ranking.row_buttons[2].text.contains("11111 실패후재시도"),"ranking lists records by score")
	ranking._unhandled_input(key(KEY_2))
	check(ranking.tab == 1 and ranking.row_buttons[0].text.contains("612.0초   [금]") and ranking.row_buttons[0].text.contains("·   91,000점") and ranking.row_buttons[2].text.contains("40.0초   [미획득]"),"key 2 sorts by survival time and shows the grade")
	ranking._unhandled_input(key(KEY_3))
	var kills_order: Array = ranking.ranked().map(func(row: Dictionary) -> int: return int(row.get("kills",0)))
	var kills_sorted := kills_order.duplicate(); kills_sorted.sort(); kills_sorted.reverse()
	check(ranking.tab == 2 and kills_order == kills_sorted and ranking.row_buttons.any(func(b: Button) -> bool: return b.text.contains("12345 홍길동   260   [동]")),"key 3 sorts by destroyed meteors")
	ranking._unhandled_input(key(KEY_4))
	var combo_order: Array = ranking.ranked().map(func(row: Dictionary) -> int: return int(row.get("max_combo",0)))
	var combo_sorted := combo_order.duplicate(); combo_sorted.sort(); combo_sorted.reverse()
	check(ranking.tab == 3 and combo_order == combo_sorted,"key 4 sorts by best combo")
	ranking._unhandled_input(key(KEY_5))
	check(ranking.tab == 4 and ranking.row_buttons[0].text.begins_with("1위   12345 홍길동   중간 보스 격파   [동]") and ranking.row_buttons[1].text.contains("미격파   [미획득]"),"key 5 ranks by boss stage")
	check(ranking.find_children("*","Button",true,false).filter(func(b: Button) -> bool: return b.text.contains("배지")).is_empty(),"there is no separate badge tab or badge picker")
	ranking._unhandled_input(key(KEY_1))
	ranking.open_detail(ranking.ranked()[1])
	var lines := ranking.detail_lines()
	check(ranking.detail_row.name == "12345 홍길동" and lines.size() == 5 and lines[0] == "[동] 최고 점수   34,210" and lines[4] == "[동] 보스 격파   중간 보스 격파","a record opens with its five badges")
	ranking._unhandled_input(key(KEY_TAB))
	lines = ranking.detail_lines()
	check(ranking.detail_tab == 1 and lines.any(func(line: String) -> bool: return line.contains("처치   260")) and lines.any(func(line: String) -> bool: return line.contains("중간 보스   41.5초")),"TAB shows the record's statistics")
	ranking._unhandled_input(key(KEY_ESCAPE))
	check(ranking.detail_row == null and ranking.is_inside_tree(),"ESC closes the detail, not the ranking")

	# --- Admin flow.
	check(ranking.admin_state == "" and ranking.find_children("*","LineEdit",true,false).is_empty(),"no admin controls by default")
	ranking._unhandled_input(key(KEY_E))
	check(ranking.admin_state == "","E without Shift does nothing")
	ranking._unhandled_input(key(KEY_E,true))
	check(ranking.admin_state == "pin" and is_instance_valid(ranking.field) and ranking.field.secret and ranking.field.max_length == 4,"Shift+E asks for the PIN")
	ranking.field.text_submitted.emit("0000")
	check(ranking.admin_state == "pin" and ranking.message == "PIN이 올바르지 않습니다.","a wrong PIN is refused")
	ranking.field.text_submitted.emit(Ranking.ADMIN_PIN)
	check(ranking.admin_state == "active" and ranking.message == "" and ranking.find_children("*","Button",true,false).any(func(b: Button) -> bool: return b.text == "삭제"),"the right PIN shows rename and delete buttons")
	var target: Dictionary = ranking.ranked()[2]
	ranking.begin_edit(target)
	check(ranking.admin_state == "edit" and ranking.field.text == "11111 실패후재시도" and ranking.field.max_length == 24,"rename starts with the current name")
	ranking.field.text_submitted.emit("   ")
	check(ranking.admin_state == "edit" and ranking.message == "이름을 입력해주세요." and stored()[2].name == "11111 실패후재시도","an empty new name is refused")
	ranking.field.text_submitted.emit("11111 고친이름")
	check(ranking.admin_state == "active" and stored()[2].name == "11111 고친이름" and stored()[2].score == 500 and ranking.row_buttons[2].text.contains("고친이름"),"the rename is stored and shown")
	ranking.begin_delete(ranking.ranked()[2])
	ranking._unhandled_input(key(KEY_ESCAPE))
	check(ranking.admin_state == "" and stored().size() == 3,"ESC cancels the delete and leaves admin mode")
	ranking.begin_delete(ranking.ranked()[2])
	check(ranking.admin_state == "" and stored().size() == 3,"delete is impossible outside admin mode")
	ranking.request_admin(); ranking.submit_pin(Ranking.ADMIN_PIN); ranking.begin_delete(ranking.ranked()[2])
	ranking._unhandled_input(key(KEY_ENTER))
	check(ranking.admin_state == "active" and stored().size() == 2 and ranking.row_buttons.size() == 2 and not stored().any(func(r: Dictionary) -> bool: return String(r.name).contains("고친이름")),"ENTER deletes exactly the chosen record")
	ranking.cancel_admin()
	var closed := [0]
	ranking.closed.connect(func() -> void: closed[0] += 1)
	ranking._unhandled_input(key(KEY_ESCAPE))
	check(closed[0] == 1,"ESC on the list closes the ranking")
	ranking.queue_free(); await process_frame

	# --- Damaged file: visible warning, new record still saved, original kept.
	var file := FileAccess.open(app.score_store_path,FileAccess.WRITE); file.store_string("[{\"name\": 7}]"); file.close()
	ranking = Ranking.new(); root.add_child(ranking); ranking.setup(app.score_store_path,app.source_catalog)
	var labels: Array = ranking.find_children("*","Label",true,false)
	check(ranking.row_buttons.is_empty() and labels.any(func(l: Label) -> bool: return l.text == Store.CORRUPT_WARNING) and labels.any(func(l: Label) -> bool: return l.text == "저장된 기록이 없습니다."),"the ranking reports a damaged file instead of crashing")
	ranking.queue_free(); await process_frame
	run = new_run(); await process_frame
	finish_run(run,700,60.0,5,20)
	enter(run); type_text(run,"22222"); enter(run); type_text(run,"복구"); enter(run)
	var backups := 0
	for name: String in DirAccess.open(work).get_files():
		if name.begins_with("scores-corrupt-"): backups += 1
	check(run.result.saved and stored().size() == 1 and backups == 1,"a run after the damage saves normally and the damaged file is preserved")
	run.queue_free(); await process_frame

	# --- Main menu entry.
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu); await process_frame
	check(menu.find_children("*","Button",true,false).any(func(b: Button) -> bool: return b.text.begins_with("랭킹")),"the main menu has a ranking button")
	menu._unhandled_input(action("leaderboard"))
	check(menu.ranking != null and menu.ranking.row_buttons.size() == 1,"R opens the ranking with the stored records")
	menu._unhandled_input(action("leaderboard"))
	check(menu.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Ranking")).size() == 1,"a second R does not stack another ranking")
	menu.ranking.close(); await process_frame
	check(menu.ranking == null,"closing returns to the menu")
	menu.queue_free(); await process_frame

	app.score_store_path = Store.DEFAULT_PATH
	var real_after := FileAccess.get_file_as_bytes(real) if FileAccess.file_exists(real) else PackedByteArray()
	check(FileAccess.file_exists(real) == real_existed and real_after == real_before,"the project's real user:// score file is unchanged")
	remove_tree(work)
	check(not DirAccess.dir_exists_absolute(work),"temporary test directory removed")
	print("EVENT_FLOW checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
