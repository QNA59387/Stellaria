extends SceneTree
## P5-01 checkpoint B: local score storage edge cases. Source parity is checked in
## compare_arcade_store.py; this suite covers recovery, failure and admin paths.
## Works only in a fresh directory under the OS temp folder and removes it at the end.
const Store = preload("res://scripts/meta/score_store.gd")
var checks := 0
var failures := 0
var work := ""
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_string(text); file.close()

func fresh(name: String) -> Store:
	return Store.new(work.path_join(name).path_join("scores.json"))

func remove_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for file: String in dir.get_files():
		FileAccess.set_read_only_attribute(path.path_join(file),false)
		dir.remove(file)
	for sub: String in dir.get_directories(): remove_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)

func verify() -> void:
	work = OS.get_temp_dir().path_join("stellaria-godot-store-%08x%08x" % [randi(),randi()])
	DirAccess.make_dir_recursive_absolute(work)
	var real := ProjectSettings.globalize_path(Store.DEFAULT_PATH)
	var real_before := FileAccess.get_file_as_bytes(real) if FileAccess.file_exists(real) else PackedByteArray()
	var real_existed := FileAccess.file_exists(real)
	check(Store.new().path == "user://scores.json" and not work.begins_with(ProjectSettings.globalize_path("user://")),"tests run outside the real save directory")

	# --- Empty start, first save, reload.
	var store := fresh("basic")
	check(store.load_rows().is_empty() and store.warning == "","a missing file is an empty ranking without a warning")
	var saved: Dictionary = store.save("12345 홍길동",1500,95.1234,"run-a",{"level":6,"badges":{"score":0},"mid_boss_time":null})
	check(saved.ok and saved.rows.size() == 1 and saved.error == "","first save succeeds")
	var row: Dictionary = fresh("basic").load_rows()[0]
	check(row.id == "run-a" and row.name == "12345 홍길동" and row.score == 1500 and row.score is int and is_equal_approx(row.time,95.123) and row.level == 6 and row.level is int,"a new store object reads the saved row with its types")
	check(row.date is String and String(row.date).length() == 19 and String(row.date)[10] == "T" and row.mid_boss_time == null and row.badges == {"score":0},"date, null boss time and nested details survive the round trip")
	check(not FileAccess.file_exists(store.temp_path()),"no temp file is left after a save")

	# --- Run id guards against double submission.
	saved = store.save("12345 홍길동",1500,95.1234,"run-a",{"level":6})
	check(saved.ok and saved.rows.size() == 1,"saving the same run id again adds nothing")
	saved = store.save("99999 다른사람",999999,1.0,"run-a",{"level":50})
	check(saved.rows.size() == 1 and fresh("basic").load_rows()[0].name == "12345 홍길동","a retry with the same run id cannot overwrite the record")

	# --- Order: score descending, then time ascending, then date.
	store.save("b",1500,80.0,"run-b",{"level":1}); store.save("c",9000,500.0,"run-c",{"level":1}); store.save("d",10,1.0,"run-d",{"level":1})
	var order: Array = []
	for r: Dictionary in fresh("basic").load_rows(): order.append(r.id)
	check(order == ["run-c","run-b","run-a","run-d"],"rows are ordered by score, then shorter time")

	# --- Names: trimmed, limited to 24 characters, never empty.
	store = fresh("names")
	store.save("   ",1,1.0,"n1"); store.save("가".repeat(40),2,1.0,"n2"); store.save("  A  B  ",3,1.0,"n3")
	var names := {}
	for r: Dictionary in store.load_rows(): names[r.id] = r.name
	check(names.n1 == "PLAYER" and String(names.n2).length() == 24 and names.n3 == "A  B","names are trimmed, capped at 24 and fall back to PLAYER")

	# --- Two participants in a row do not leak into each other.
	store = fresh("pair")
	store.save("11111 첫째",100,10.0,"p1",{"level":2,"badges":{"score":1},"kills":5})
	store.save("22222 둘째",200,20.0,"p2",{"level":3,"badges":{"kills":2}})
	var pair := fresh("pair").load_rows()
	check(pair.size() == 2 and pair[0].id == "p2" and pair[0].badges == {"kills":2} and not pair[0].has("kills") and pair[1].badges == {"score":1} and pair[1].kills == 5,"each record keeps only its own details")

	# --- Damaged file: kept as a backup, new record still saved.
	store = fresh("corrupt")
	write_text(store.path,"[{\"name\": \"x\", \"score\": 1.5, \"time\": 1}]")
	check(store.load_rows().is_empty() and store.warning == Store.CORRUPT_WARNING,"a damaged file loads as empty with a visible warning")
	check(FileAccess.get_file_as_string(store.path).contains("1.5"),"loading never rewrites the damaged file")
	saved = store.save("33333 새기록",50,5.0,"c1",{"level":1})
	var backups: Array = []
	for file: String in DirAccess.open(store.path.get_base_dir()).get_files():
		if file.begins_with("scores-corrupt-"): backups.append(file)
	check(saved.ok and saved.rows.size() == 1 and backups.size() == 1 and FileAccess.get_file_as_string(store.path.get_base_dir().path_join(backups[0])).contains("1.5"),"the damaged original is preserved next to the new file")
	check(store.warning == "" and fresh("corrupt").load_rows().size() == 1 and fresh("corrupt").warning == "","after the save the ranking is healthy again")
	saved = store.save("44444 다음",60,6.0,"c2",{"level":1})
	backups.clear()
	for file: String in DirAccess.open(store.path.get_base_dir()).get_files():
		if file.begins_with("scores-corrupt-"): backups.append(file)
	check(saved.rows.size() == 2 and backups.size() == 1,"a healthy file is not backed up again")
	for text: String in ["","null","{\"schema\": 2, \"rows\": []}","[1, 2]","[{\"name\": \"a\", \"score\": 1, \"time\": 1, \"level\": \"x\"}]"]:
		store = fresh("shape-%d" % text.length())
		write_text(store.path,text)
		check(store.load_rows().is_empty() and store.warning != "","unusable content is reported: %s" % text.left(24))

	# --- Interrupted replace: only the finished temp file exists.
	store = fresh("interrupted")
	store.save("55555 복구",70,7.0,"i1",{"level":4})
	DirAccess.rename_absolute(store.path,store.temp_path())
	check(not FileAccess.file_exists(store.path) and FileAccess.file_exists(store.temp_path()),"fixture: main file gone, temp present")
	var recovered := fresh("interrupted").load_rows()
	check(recovered.size() == 1 and recovered[0].id == "i1" and FileAccess.file_exists(store.path) and not FileAccess.file_exists(store.temp_path()),"a complete temp file is adopted on the next load")
	store = fresh("halfwritten")
	store.save("66666 원본",80,8.0,"h1",{"level":4})
	write_text(store.temp_path(),"[{\"name\": \"half")
	check(fresh("halfwritten").load_rows().size() == 1 and fresh("halfwritten").load_rows()[0].id == "h1","a half-written temp file next to a good file is ignored")
	saved = store.save("77777 추가",90,9.0,"h2",{"level":4})
	check(saved.ok and fresh("halfwritten").load_rows().size() == 2 and not FileAccess.file_exists(store.temp_path()),"the next save replaces the stale temp file")
	store = fresh("onlybadtemp")
	write_text(store.temp_path(),"garbage")
	check(store.load_rows().is_empty() and store.warning == "" and FileAccess.file_exists(store.temp_path()),"a useless temp file alone is not adopted")

	# --- Write failures leave the existing record intact and can be retried.
	store = fresh("readonly")
	store.save("88888 보존",100,10.0,"r1",{"level":5})
	var original := FileAccess.get_file_as_string(store.path)
	check(FileAccess.set_read_only_attribute(store.path,true) == OK,"fixture: file made read-only")
	saved = store.save("99999 실패",110,11.0,"r2",{"level":5})
	check(not saved.ok and saved.error != "" and store.last_error == saved.error,"saving over a read-only file fails visibly")
	check(saved.rows.size() == 1 and saved.rows[0].id == "r1" and FileAccess.get_file_as_string(store.path) == original,"the existing record is untouched after the failure")
	FileAccess.set_read_only_attribute(store.path,false)
	saved = store.save("99999 실패",110,11.0,"r2",{"level":5})
	check(saved.ok and fresh("readonly").load_rows().size() == 2,"the same save succeeds on retry once the file is writable")
	write_text(work.path_join("blocked"),"a file where a folder is needed")
	store = Store.new(work.path_join("blocked").path_join("scores.json"))
	saved = store.save("00000 폴더없음",1,1.0,"x1",{})
	check(not saved.ok and saved.error != "" and saved.rows.is_empty(),"a save into an impossible folder fails visibly")

	# --- Admin rename and delete (local half of shared_scores.admin_update).
	store = fresh("admin")
	store.save("11111 원래이름",100,10.0,"a1",{"level":2,"badges":{"score":1}}); store.save("22222 지울사람",200,20.0,"a2",{"level":3})
	var renamed: Dictionary = store.admin_rename("a1","  11111 고친이름  ")
	check(renamed.ok and fresh("admin").load_rows()[1].name == "11111 고친이름" and fresh("admin").load_rows()[1].badges == {"score":1},"rename changes only the name")
	check(not store.admin_rename("a1","   ").ok and store.last_error == "이름을 입력해주세요." and fresh("admin").load_rows()[1].name == "11111 고친이름","an empty name is refused")
	check(String(store.admin_rename("a1","나".repeat(40)).rows[1].name).length() == 24,"a renamed name is capped at 24 characters")
	check(not store.admin_rename("nope","x").ok and not store.admin_delete("nope").ok,"unknown record ids are reported")
	var deleted: Dictionary = store.admin_delete("a2")
	check(deleted.ok and deleted.rows.size() == 1 and fresh("admin").load_rows().size() == 1 and fresh("admin").load_rows()[0].id == "a1","delete removes exactly that record")
	check(store.admin_delete("a1").ok and fresh("admin").load_rows().is_empty() and FileAccess.file_exists(store.path),"deleting the last record leaves an empty, valid ranking")
	store = fresh("admin-corrupt")
	write_text(store.path,"oops")
	check(not store.admin_rename("a1","x").ok and not store.admin_delete("a1").ok and FileAccess.get_file_as_string(store.path) == "oops","admin actions refuse to touch a damaged file")

	# --- The real save file was never involved.
	var real_after := FileAccess.get_file_as_bytes(real) if FileAccess.file_exists(real) else PackedByteArray()
	check(FileAccess.file_exists(real) == real_existed and real_after == real_before,"the project's real user:// score file is unchanged")
	remove_tree(work)
	check(not DirAccess.dir_exists_absolute(work),"temporary test directory removed")
	print("SCORE_STORE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
