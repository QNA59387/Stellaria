extends SceneTree
## P5-02 event-meta integration gate #2: cases the P5-01 suites do not cover.
## Record identity, ties, hostile file contents, write failure, badge boundaries taken
## from reference/arcade/badges.py, two participants in a row, and the real keyboard
## path (events pushed into the viewport instead of calling handlers directly).
## Works only in a fresh folder under the OS temp directory and removes it at the end.
const Store = preload("res://scripts/meta/score_store.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const Report = preload("res://scripts/meta/report.gd")
const ResultFlow = preload("res://scripts/meta/result_flow.gd")
const Ranking = preload("res://scripts/ui/ranking.gd")
# reference/arcade/badges.py BADGES, typed in again here so the catalog is checked against it.
const SOURCE_BADGES := [
	["score","score",[10000,30000,70000,140000,280000],false],
	["survival","elapsed",[180,300,450,600,780],false],
	["kills","kills",[100,250,500,900,1500],false],
	["damage","damage",[25000,80000,200000,500000,1000000],false],
	["combo","max_combo",[50,125,300,700,1500],false],
	["mid_speed","mid_boss_time",[120,90,65,45,30],true],
	["final_speed","final_boss_time",[240,180,135,95,65],true],
	["rush","rush_kills",[1,2,4,8,15],false],
	["chests","chests_opened",[1,3,6,10,18],false],
	["cards","high_cards",[1,3,6,10,18],false],
	["powers","powers_collected",[2,5,10,16,25],false],
	["level","level",[10,20,30,45,60],false],
]

class FakeRun extends RefCounted:
	var score := 0
	var elapsed := 0.0
	var kills := 0
	var total_damage := 0.0
	var max_combo := 0
	var mid_boss_time: Variant = null
	var final_boss_time: Variant = null
	var rush_kills := 0
	var chests_opened := 0
	var high_cards := 0
	var powers_collected := 0
	var level := 1
	var healed := 0.0
	var owned := {}
	var started_at := "2026-10-12T10:00:00"
	var ended_at := "2026-10-12T10:05:00"
	var run_id := ""
	var ship_id := "" # RunState before apply_ship; record_meta falls back to Orion.

var checks := 0
var failures := 0
var work := ""
var app: Node
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_string(text); file.close()

func fresh(name: String) -> Store:
	return Store.new(work.path_join(name).path_join("scores.json"))

func ids(rows: Array) -> Array:
	var out: Array = []
	for row: Dictionary in rows: out.append(row.get("id"))
	return out

func remove_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for file: String in dir.get_files():
		FileAccess.set_read_only_attribute(path.path_join(file),false)
		dir.remove(file)
	for sub: String in dir.get_directories(): remove_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)

func press(code: Key, unicode: int = 0, shift: bool = false) -> void:
	# A real key press and release through the viewport: focused control first, then _unhandled_input.
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code; event.physical_keycode = code; event.pressed = down; event.shift_pressed = shift
		if down: event.unicode = unicode
		root.push_input(event)

func type_keys(text: String) -> void:
	for character: String in text: press(KEY_NONE,character.unicode_at(0))

func new_run() -> Node:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	return run

func participant(run_id: String, score: int, elapsed: float) -> FakeRun:
	var s := FakeRun.new()
	s.run_id = run_id; s.score = score; s.elapsed = elapsed
	return s

func verify() -> void:
	app = root.get_node("App")
	var catalog: Dictionary = app.source_catalog
	var badges: Array = catalog.badges
	var real := ProjectSettings.globalize_path(Store.DEFAULT_PATH)
	var real_existed := FileAccess.file_exists(real)
	var real_before := FileAccess.get_file_as_bytes(real) if real_existed else PackedByteArray()
	work = OS.get_temp_dir().path_join("stellaria-godot-gate-%08x%08x" % [randi(),randi()])
	DirAccess.make_dir_recursive_absolute(work)
	check(not work.begins_with(ProjectSettings.globalize_path("user://")),"the gate runs outside the real save directory")

	verify_badges(badges)
	verify_store()
	verify_hostile_rows()
	verify_flow(catalog)
	verify_ranking_order(badges)
	await verify_result_keys()
	await verify_ranking_keys(catalog)

	app.score_store_path = Store.DEFAULT_PATH
	var real_after := FileAccess.get_file_as_bytes(real) if FileAccess.file_exists(real) else PackedByteArray()
	check(FileAccess.file_exists(real) == real_existed and real_after == real_before,"the project's real user:// score file is unchanged")
	remove_tree(work)
	check(not DirAccess.dir_exists_absolute(work),"temporary test directory removed")
	print("EVENT_META_GATE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)

# ---------------------------------------------------------------- badges
func verify_badges(badges: Array) -> void:
	check(badges.size() == SOURCE_BADGES.size(),"twelve badge families")
	for i in mini(badges.size(),SOURCE_BADGES.size()):
		var badge: Dictionary = badges[i]
		var want: Array = SOURCE_BADGES[i]
		var same: bool = String(badge.id) == want[0] and String(badge.metric) == want[1] and bool(badge.lower_is_better) == want[3] and badge.thresholds.size() == 5
		for t in 5: same = same and float(badge.thresholds[t]) == float(want[2][t])
		check(same,"badge %d matches badges.py: %s" % [i,want[0]])
		# Every threshold: just short, exactly on it, just past it.
		var ok: bool = Badges.tier_for(badge,null) == 0
		for t in 5:
			var need := float(want[2][t])
			if want[3]:
				ok = ok and Badges.tier_for(badge,need+0.001) == t and Badges.tier_for(badge,need) == t+1 and Badges.tier_for(badge,need-0.001) == t+1
			else:
				ok = ok and Badges.tier_for(badge,need-0.5) == t and Badges.tier_for(badge,need) == t+1 and Badges.tier_for(badge,need+0.5) == t+1
		check(ok,"badge boundaries: %s" % want[0])
	# The run's own numbers: elapsed is rounded to 0.01 before the comparison (badges.run_metrics).
	var s := FakeRun.new()
	s.elapsed = 179.994; s.score = 9999; s.level = 9; s.powers_collected = 1
	var tiers := Badges.evaluate(badges,Badges.run_metrics(s))
	check(tiers.survival == 0 and tiers.score == 0 and tiers.level == 0 and tiers.powers == 0 and tiers.mid_speed == 0 and tiers.final_speed == 0 and tiers.rush == 0,"one short of every first threshold earns nothing; unbeaten bosses earn nothing")
	s.elapsed = 179.996; s.score = 10000; s.level = 10; s.powers_collected = 2; s.mid_boss_time = 120.0; s.final_boss_time = 240.0001
	tiers = Badges.evaluate(badges,Badges.run_metrics(s))
	check(tiers.survival == 1 and tiers.score == 1 and tiers.level == 1 and tiers.powers == 1 and tiers.mid_speed == 1 and tiers.final_speed == 0,"exact thresholds earn bronze; a boss kill 0.0001 s late does not")
	s.elapsed = 780.0; s.total_damage = 999999.9; s.mid_boss_time = 30.0; s.final_boss_time = 65.0
	tiers = Badges.evaluate(badges,Badges.run_metrics(s))
	check(tiers.survival == 5 and tiers.damage == 4 and tiers.mid_speed == 5 and tiers.final_speed == 5,"special tier at the exact top threshold; damage is truncated, not rounded up")
	s.mid_boss_time = 0.0
	check(Badges.evaluate(badges,Badges.run_metrics(s)).mid_speed == 5,"a zero-second boss time is a time, not a missing value")
	# Special-badge order: acquisition order by date, one slot per participant.
	var rows := [
		{"id":"r2","name":"22222 나","date":"2026-01-02T10:00:00","badges":{"score":5}},
		{"id":"r1","name":"11111 가","date":"2026-01-01T10:00:00","badges":{"score":5,"level":4}},
		{"id":"r3","name":"11111 가","date":"2026-01-03T10:00:00","badges":{"score":5}},
		{"id":"r4","name":"33333 다","date":"2026-01-04T10:00:00"},
	]
	var current := {"score":5,"level":5,"kills":4}
	check(Badges.assign_red_orders(badges,current,rows,"99999 새") == {"score":3,"level":1},"a new special holder takes the next free number; lower tiers get none")
	check(Badges.assign_red_orders(badges,current,rows,"22222 나") == {"score":2,"level":1} and Badges.assign_red_orders(badges,current,rows,"11111 가").score == 1,"a returning participant keeps the earlier number")
	check(Badges.participant_name("12345","  홍길동  ") == "12345 홍길동" and Badges.participant_name("","  홍  ") == "홍","participant name joins ID and trimmed name")

# ---------------------------------------------------------------- storage
func verify_store() -> void:
	# --- Complete ties keep the order they had (Python sorted() is stable).
	var store := fresh("ties")
	var tied: Array = []
	var want: Array = []
	for i in 40:
		tied.append({"id":"t%02d" % i,"name":"n%02d" % i,"score":500,"time":12.5,"date":"2026-01-01T10:00:00","level":3})
		want.append("t%02d" % i)
	write_text(store.path,JSON.stringify(tied))
	check(ids(store.load_rows()) == want,"forty fully tied records load in file order")
	var saved: Dictionary = store.save("99999 새",500,12.5,"t-new",{"level":3})
	want.append("t-new")
	check(saved.ok and ids(saved.rows) == want and ids(fresh("ties").load_rows()) == want,"a new record tied on score and time ranks after the earlier ones")
	var top: Dictionary = store.save("88888 위",501,99.0,"t-top",{"level":1})
	check(ids(top.rows)[0] == "t-top" and ids(top.rows).slice(1) == want,"a higher score goes first without disturbing the tie order")

	# --- Score first, then the shorter time, whatever the save order.
	store = fresh("order")
	store.save("a",100,50.0,"o1"); store.save("b",100,49.999,"o2"); store.save("c",100,50.001,"o3"); store.save("d",101,900.0,"o4"); store.save("e",0,0.0,"o5")
	check(ids(fresh("order").load_rows()) == ["o4","o2","o1","o3","o5"],"score descending, then time ascending to the millisecond")

	# --- Unicode names survive, byte for byte.
	store = fresh("unicode")
	var names := ["12345 홍길동","54321 남궁민수아","00000 José Ñandú","77777 山田太郎","99999 🚀별","11111 \"따옴표\"\\역슬래시"]
	for i in names.size(): store.save(names[i],i+1,1.0,"u%d" % i)
	var back := {}
	for row: Dictionary in fresh("unicode").load_rows(): back[row.id] = row.name
	var same: bool = back.size() == names.size()
	for i in names.size(): same = same and back.get("u%d" % i) == names[i]
	check(same,"Korean, accented, CJK, emoji and quoted names round-trip")
	check(FileAccess.get_file_as_bytes(store.path).get_string_from_utf8().contains("홍길동"),"the file is UTF-8 text")
	# A file written by the source (json.dump ensure_ascii=False, indent=2) and one with \u escapes or a BOM.
	store = fresh("foreign")
	write_text(store.path,"[\n  {\n    \"id\": \"py-1\",\n    \"name\": \"20509 김은찬\",\n    \"score\": 4200,\n    \"time\": 133.337,\n    \"date\": \"2026-09-01T12:00:00\",\n    \"level\": 12,\n    \"mid_boss_time\": null,\n    \"badges\": {\"score\": 0, \"kills\": 1}\n  }\n]")
	var foreign := store.load_rows()
	check(store.warning == "" and foreign.size() == 1 and foreign[0].name == "20509 김은찬" and foreign[0].score == 4200 and foreign[0].badges.kills == 1 and foreign[0].badges.kills is int and foreign[0].mid_boss_time == null,"a file in the source's format loads")
	write_text(store.path,"[{\"id\": \"e1\", \"name\": \"\\ud64d\\uae38\\ub3d9\", \"score\": 1, \"time\": 1}]")
	check(store.load_rows().size() == 1 and store.load_rows()[0].name == "홍길동" and store.load_rows()[0].level == 0,"escaped Korean loads; a missing level becomes 0")
	var bom := FileAccess.open(store.path,FileAccess.WRITE)
	bom.store_buffer(PackedByteArray([0xEF,0xBB,0xBF])); bom.store_string("[{\"id\": \"b1\", \"name\": \"가\", \"score\": 1, \"time\": 1}]"); bom.close()
	var bom_rows := store.load_rows()
	check(bom_rows.size() == 1 and store.warning == "","a UTF-8 file with a byte-order mark still loads")

	# --- Fields this build does not know are kept when another record is saved or renamed.
	store = fresh("future")
	write_text(store.path,"[{\"id\": \"f1\", \"name\": \"old\", \"score\": 9, \"time\": 2.5, \"future_field\": {\"a\": [1, 2.5, \"x\"]}, \"note\": \"keep\"}]")
	store.save("new",1,1.0,"f2",{"level":1})
	store.admin_rename("f2","renamed")
	var kept: Dictionary = fresh("future").load_rows()[0]
	check(kept.id == "f1" and kept.note == "keep" and kept.future_field == {"a":[1,2.5,"x"]},"unknown fields of other records survive a save and a rename")

	# --- Values the source refuses.
	for text: String in ["[{\"name\": \"a\", \"score\": -1, \"time\": 1}]","[{\"name\": \"a\", \"score\": 1, \"time\": -0.5}]","[{\"name\": \"a\", \"score\": 1, \"time\": 1, \"level\": -1}]",
			"[{\"name\": \"a\", \"score\": \"7\", \"time\": 1}]","[{\"name\": \"a\", \"score\": 1}]","[{\"score\": 1, \"time\": 1}]","[{\"name\": \"a\", \"score\": true, \"time\": 1}]",
			"[{\"name\": \"a\", \"score\": 1, \"time\": NaN}]","[{\"name\": \"a\", \"score\": 1, \"time\": 1}, 5]","[{\"name\": \"a\", \"score\": 1, \"time\": 1}","\"text\"","12"]:
		store = fresh("refused-%d" % text.hash())
		write_text(store.path,text)
		var rows := store.load_rows()
		check(rows.is_empty() and store.warning == Store.CORRUPT_WARNING and FileAccess.get_file_as_string(store.path) == text,"refused and left on disk: %s" % text.left(40))

	# --- Damaged file whose backup cannot be written: nothing is replaced.
	store = fresh("nobackup")
	write_text(store.path,"damaged")
	FileAccess.set_read_only_attribute(store.path,true)
	saved = store.save("a",1,1.0,"nb1")
	check(not saved.ok and FileAccess.get_file_as_string(store.path) == "damaged","a damaged read-only file is never replaced")
	FileAccess.set_read_only_attribute(store.path,false)
	saved = store.save("a",1,1.0,"nb1")
	check(saved.ok and fresh("nobackup").load_rows().size() == 1,"once writable the save goes through")

	# --- The temp file cannot be created (a folder sits on its name): old record stays, retry works.
	store = fresh("tempblocked")
	store.save("11111 원본",10,1.0,"tb1",{"level":2})
	var before := FileAccess.get_file_as_bytes(store.path)
	DirAccess.make_dir_recursive_absolute(store.temp_path())
	saved = store.save("22222 실패",20,2.0,"tb2")
	check(not saved.ok and saved.error != "" and ids(saved.rows) == ["tb1"] and FileAccess.get_file_as_bytes(store.path) == before,"a blocked temp file fails the save and keeps the old file byte for byte")
	check(not store.admin_delete("tb1").ok and FileAccess.get_file_as_bytes(store.path) == before,"a failed admin delete keeps the record")
	DirAccess.remove_absolute(store.temp_path())
	saved = store.save("22222 실패",20,2.0,"tb2")
	check(saved.ok and ids(fresh("tempblocked").load_rows()) == ["tb2","tb1"],"the retry with the same run id saves exactly once")

	# --- A failed replace leaves a temp file behind; it must not come back as the ranking later.
	store = fresh("staletemp")
	store.save("11111 가",10,1.0,"st1")
	FileAccess.set_read_only_attribute(store.path,true)
	check(not store.save("22222 나",20,2.0,"st2").ok,"fixture: replace refused")
	check(not FileAccess.file_exists(store.temp_path()),"a failed replace does not leave its temp file behind")
	FileAccess.set_read_only_attribute(store.path,false)

func verify_hostile_rows() -> void:
	# Rows without an id (hand-edited or foreign files) must not swallow a save or be wiped together.
	var store := fresh("noid")
	write_text(store.path,"[{\"name\": \"x\", \"score\": 5, \"time\": 1}, {\"name\": \"y\", \"score\": 4, \"time\": 1}]")
	var saved: Dictionary = store.save("z",3,1.0,"")
	check(saved.ok and saved.rows.size() == 3 and fresh("noid").load_rows().size() == 3,"an empty run id is not mistaken for a row without an id")
	var deleted: Dictionary = store.admin_delete("")
	check(not deleted.ok and fresh("noid").load_rows().size() == 3,"deleting by an empty id removes nothing")
	check(not store.admin_rename("","w").ok and fresh("noid").load_rows()[0].name == "x","renaming by an empty id changes nothing")
	# The rest of the meta code tolerates rows that have no id and no date.
	var loose := fresh("noid").load_rows()
	var badges: Array = app.source_catalog.badges
	var orders: Variant = loose_orders(badges,loose)
	check(orders is Dictionary and orders.get("score") == 1,"special-badge numbering tolerates rows without id and date")
	var sorted_ok := true
	for tab in 4:
		var listed: Variant = loose_ranked(badges,loose,tab)
		sorted_ok = sorted_ok and listed is Array and listed.size() == loose.size()
	check(sorted_ok,"every ranking tab tolerates such rows")
	var flow := ResultFlow.new()
	var s := participant("loose-run",7,1.0)
	flow.prepare(s,badges); flow.set_student_id("12345"); flow.set_player_name("이름")
	var flow_saved: Variant = flow.save(s,fresh("noid"),app.source_catalog)
	check(flow_saved == true and flow.rank == 1 and fresh("noid").load_rows().size() == 4,"the result flow saves and ranks next to such rows")
	var ranking := Ranking.new()
	root.add_child(ranking); ranking.setup(fresh("noid").path,app.source_catalog)
	check(ranking.row_buttons.size() == 4,"the ranking screen lists such rows")
	ranking.request_admin(); ranking.submit_pin(Ranking.ADMIN_PIN)
	for row: Dictionary in ranking.ranked():
		if row.has("id"): continue
		ranking.begin_delete(row); ranking.confirm_admin()
		ranking.cancel_admin(); ranking.request_admin(); ranking.submit_pin(Ranking.ADMIN_PIN)
	check(fresh("noid").load_rows().size() == 4,"rows without an id cannot be wiped together through the admin screen")
	ranking.queue_free()
	# id or date of another type: a damaged file (set aside on the next save), never a script error.
	for text: String in ["[{\"id\": null, \"name\": \"x\", \"score\": 5, \"time\": 1}]","[{\"id\": 12345, \"name\": \"y\", \"score\": 4, \"time\": 1}]",
			"[{\"id\": \"a\", \"name\": \"x\", \"score\": 5, \"time\": 1, \"date\": null}]","[{\"id\": \"a\", \"name\": \"x\", \"score\": 5, \"time\": 1, \"date\": 20260101}]"]:
		store = fresh("oddtypes-%d" % text.hash())
		write_text(store.path,text)
		var rows: Variant = store.load_rows()
		var result: Variant = store.save("z",3,1.0,"12345")
		var backups := 0
		for file: String in DirAccess.open(store.path.get_base_dir()).get_files():
			if file.begins_with("scores-corrupt-") and FileAccess.get_file_as_string(store.path.get_base_dir().path_join(file)) == text: backups += 1
		check(rows is Array and rows.is_empty() and result is Dictionary and bool(result.get("ok",false)) and backups == 1 and ids(fresh("oddtypes-%d" % text.hash()).load_rows()) == ["12345"],"wrong-typed id or date is a damaged file, kept as a backup: %s" % text.left(30))

func loose_orders(badges: Array, rows: Array) -> Variant:
	return Badges.assign_red_orders(badges,{"score":5},rows,"nobody")

func loose_ranked(badges: Array, rows: Array, tab: int) -> Variant:
	return Report.ranking_rows(rows,tab,badges,0)

# ---------------------------------------------------------------- result flow
func verify_flow(catalog: Dictionary) -> void:
	var store := fresh("flow")
	var s := participant("run-1",50000,400.0)
	var flow := ResultFlow.new()
	flow.prepare(s,catalog.badges)
	check(flow.page == "stats" and flow.tab == 0 and flow.input_stage == "id" and not flow.saved and flow.student_id == "" and flow.player_name == "" and flow.message == "" and flow.badge_orders.is_empty(),"a new flow starts empty on the report")
	check(flow.action(10.0,s,store,catalog) == "" and flow.page == "identity","ENTER opens the entry page")
	check(flow.action(10.1,s,store,catalog) == "" and flow.message == "","a press inside the 0.25 s guard does nothing (no error message either)")
	flow.switch_tab()
	check(flow.tab == 0,"the tab key does nothing on the entry page")
	check(flow.set_student_id("１２３４５") == "" and flow.set_student_id("12 345\n") == "12345" and flow.set_student_id("123456789") == "12345","ID: ASCII digits only, five at most")
	flow.set_student_id("1234")
	flow.action(11.0,s,store,catalog)
	check(flow.input_stage == "id" and flow.message != "","four digits are refused")
	flow.set_student_id("12345")
	flow.action(12.0,s,store,catalog)
	check(flow.input_stage == "name" and flow.message == "","five digits move on")
	check(flow.set_player_name("가나다라마바") == "가나다라" and flow.set_player_name("  홍길동 ") == "홍길동","name: four characters at most, spaces trimmed (2026-10-29)")
	check(ResultFlow.valid_name("김은찬") and ResultFlow.valid_name("") and not ResultFlow.valid_name("ㄱ은찬") and not ResultFlow.valid_name("김a") and not ResultFlow.valid_name("김"),"names are two to four whole Korean syllables, or empty")
	check(ResultFlow.valid_student_id("20514") and not ResultFlow.valid_student_id("40514") and not ResultFlow.valid_student_id("20014") and not ResultFlow.valid_student_id("20500") and not ResultFlow.valid_student_id("23114"),"student IDs are grade 1-3, class 01-30, number 01-50")
	# Write failure: entry kept, retry saves once.
	flow.set_player_name("홍길동")
	DirAccess.make_dir_recursive_absolute(store.temp_path())
	flow.action(14.0,s,store,catalog)
	check(not flow.saved and flow.page == "identity" and flow.input_stage == "name" and flow.message.begins_with("저장 실패") and flow.student_id == "12345" and flow.player_name == "홍길동","a failed save keeps the page, the ID and the name")
	DirAccess.remove_absolute(store.temp_path())
	flow.action(15.0,s,store,catalog)
	var rows := fresh("flow").load_rows()
	check(flow.saved and flow.page == "stats" and flow.rank == 1 and rows.size() == 1 and rows[0].name == "12345 홍길동" and rows[0].id == "run-1","the retry saves the trimmed name once")
	# After the save nothing can be edited or saved again.
	check(flow.set_student_id("99999") == "12345" and flow.set_player_name("다른이름") == "홍길동","a saved entry is locked")
	check(flow.save(s,store,catalog) and fresh("flow").load_rows().size() == 1,"saving again adds nothing")
	# Double click / second window: another flow object for the same run cannot add a second record.
	var twin := ResultFlow.new()
	twin.prepare(s,catalog.badges)
	twin.set_student_id("54321"); twin.set_player_name("복제")
	check(twin.save(s,Store.new(store.path),catalog) and twin.rank == 1 and fresh("flow").load_rows().size() == 1 and fresh("flow").load_rows()[0].name == "12345 홍길동","the run id keeps one record per run even from a second flow")
	check(flow.action(16.0,s,store,catalog) == "menu","ENTER on the saved report leaves to the menu")

	# The name is optional (user 2026-10-29): ENTER on an empty name saves the ID alone.
	var anon_store := fresh("anon")
	var anon := ResultFlow.new()
	var s_anon := participant("run-anon",1000,10.0)
	anon.prepare(s_anon,catalog.badges); anon.action(200.0,s_anon,anon_store,catalog); anon.set_student_id("30303"); anon.action(201.0,s_anon,anon_store,catalog)
	anon.set_player_name("  "); anon.action(202.0,s_anon,anon_store,catalog)
	check(anon.saved and fresh("anon").load_rows().size() == 1 and fresh("anon").load_rows()[0].name == "30303","an empty name saves the ID alone")

	# Next participant: a fresh flow shares nothing with the previous one.
	var s2 := participant("run-2",280000,100.0)
	var flow2 := ResultFlow.new()
	flow2.prepare(s2,catalog.badges)
	check(flow2.student_id == "" and flow2.player_name == "" and flow2.message == "" and not flow2.saved and flow2.rank == 0 and flow2.rows.is_empty() and flow2.input_stage == "id" and flow2.run_badges != flow.run_badges,"the next participant starts clean")
	flow2.action(100.0,s2,store,catalog); flow2.set_student_id("22222"); flow2.action(101.0,s2,store,catalog); flow2.set_player_name("둘째"); flow2.action(102.0,s2,store,catalog)
	rows = fresh("flow").load_rows()
	check(flow2.saved and flow2.rank == 1 and rows.size() == 2 and rows[0].name == "22222 둘째" and rows[1].name == "12345 홍길동" and int(rows[0].badges.score) == 3 and int(rows[0].badge_orders.score) == 1 and rows[1].badge_orders.is_empty(),"second record saved first in rank with gold order 1; the first is unchanged")
	check(flow.rank == 1 and flow.message == "기록 저장 완료 · 현재 1위" and flow.student_id == "12345","the first flow object was not touched by the second")
	# Third participant with the same special badge gets the next number; the same person again keeps theirs.
	var s3 := participant("run-3",300000,90.0)
	var flow3 := ResultFlow.new()
	flow3.prepare(s3,catalog.badges); flow3.set_student_id("33333"); flow3.set_player_name("셋째"); flow3.save(s3,store,catalog)
	var s4 := participant("run-4",290000,95.0)
	var flow4 := ResultFlow.new()
	flow4.prepare(s4,catalog.badges); flow4.set_student_id("22222"); flow4.set_player_name("둘째"); flow4.save(s4,store,catalog)
	check(int(flow3.badge_orders.score) == 2 and flow3.rank == 1 and int(flow4.badge_orders.score) == 1 and flow4.rank == 2 and fresh("flow").load_rows().size() == 4,"special-badge numbers follow who earned it first, not the score")
	# Damaged file between two participants.
	write_text(store.path,"{broken")
	var s5 := participant("run-5",10,1.0)
	var flow5 := ResultFlow.new()
	flow5.prepare(s5,catalog.badges); flow5.set_student_id("55555"); flow5.set_player_name("복구"); flow5.save(s5,store,catalog)
	var backups := 0
	for file: String in DirAccess.open(store.path.get_base_dir()).get_files():
		if file.begins_with("scores-corrupt-") and FileAccess.get_file_as_string(store.path.get_base_dir().path_join(file)) == "{broken": backups += 1
	check(flow5.saved and flow5.rank == 1 and backups == 1 and fresh("flow").load_rows().size() == 1,"a damaged file is set aside and the participant's record is saved")

# ---------------------------------------------------------------- ranking order
func verify_ranking_order(badges: Array) -> void:
	var rows := [
		{"id":"a","name":"a","score":100,"time":50.0,"level":5,"date":"2026-01-02T00:00:00","mid_boss_time":40.0,"badges":{"mid_speed":4}},
		{"id":"b","name":"b","score":100,"time":50.0,"level":5,"date":"2026-01-01T00:00:00","mid_boss_time":44.0,"badges":{"mid_speed":4}},
		{"id":"c","name":"c","score":100,"time":40.0,"level":7,"date":"2026-01-03T00:00:00","mid_boss_time":null,"badges":{"score":1}},
		{"id":"d","name":"d","score":300,"time":10.0,"level":5,"date":"2026-01-04T00:00:00","mid_boss_time":29.0,"badges":{"mid_speed":5}},
		{"id":"e","name":"e","score":100,"time":50.0,"level":5,"date":"2026-01-01T00:00:00","mid_boss_time":44.0,"badges":{"mid_speed":4}},
		{"id":"f","name":"legacy","score":50,"time":50.0},
	]
	check(ids(Report.ranking_rows(rows,0,badges)) == ["d","c","b","e","a","f"],"score tab: score, shorter time, earlier date, then incoming order")
	check(ids(Report.ranking_rows(rows,1,badges)) == ["b","e","a","f","c","d"],"time tab: longer time, higher score, earlier date")
	check(ids(Report.ranking_rows(rows,2,badges)) == ["c","d","a","b","e","f"],"level tab: level, score, shorter time; full ties keep the incoming order")
	check(ids(Report.ranking_rows(rows,3,badges,5)) == ["d","a","b","e","f","c"],"badge tab: tier, then the faster boss time, then date; no time goes last")
	check(ids(Report.ranking_rows(rows,3,badges,0)) == ["c","d","b","e","a","f"],"badge tab uses the stored tiers of the chosen badge")
	check(ids(rows) == ["a","b","c","d","e","f"],"sorting for display does not reorder the loaded rows")
	check(Report.ranking_rows([],0,badges).is_empty() and Report.ranking_rows([],3,badges,11).is_empty(),"an empty ranking sorts to nothing")
	# A record without stored badges is graded from its own numbers.
	var legacy := {"id":"g","name":"g","score":70000,"time":450.0,"level":30,"kills":500}
	var tiers := Badges.row_badges(badges,legacy)
	check(tiers.score == 3 and tiers.survival == 3 and tiers.level == 3 and tiers.kills == 3 and tiers.mid_speed == 0 and not Badges.row_has_special(badges,legacy),"records without stored badges are graded from score, time, level and kills")

# ---------------------------------------------------------------- real keyboard path
func verify_result_keys() -> void:
	app.score_store_path = work.path_join("keys").path_join("scores.json")
	var run := new_run(); await process_frame
	run.state.score = 1234; run.state.elapsed = 61.0; run.state.level = 4; run.state.kills = 30
	run.state.finish()
	check(run.modal_kind == "result" and run.result.page == "stats","fixture: report open")
	press(KEY_TAB)
	check(run.result.tab == 1,"TAB switches the report tab even though a button holds focus")
	press(KEY_RIGHT)
	check(run.result.tab == 0,"an arrow key switches it back")
	press(KEY_TAB); press(KEY_TAB)
	press(KEY_ENTER)
	check(run.is_inside_tree() and run.state.over and not run.result.saved,"TAB then ENTER never presses the leave-without-record buttons")
	check(run.result.page == "identity" and run.result.input_stage == "id" and run.result.message == "" and is_instance_valid(run.result_input) and run.result_input.has_focus(),"one ENTER on the report opens the ID field with focus, and only that")
	type_keys("1a2b3"); await process_frame # LineEdit reports typed text at the end of the frame.
	check(run.result_input.text == "123" and run.result.student_id == "123","typed letters never enter the ID field")
	run.result.last_submit = -1000.0
	press(KEY_ENTER)
	check(run.result.input_stage == "id" and run.result_message.text == "학번은 숫자 5자리로 입력해주세요." and run.result_input.text == "123" and run.result_input.has_focus(),"ENTER with three digits: refused, digits kept, field focused again")
	type_keys("456"); await process_frame
	check(run.result_input.text == "12345","a sixth digit is not accepted")
	run.result.last_submit = -1000.0
	press(KEY_ENTER)
	check(run.result.input_stage == "name" and run.result_message.text == "" and run.result_input.text == "" and run.result_input.has_focus(),"one ENTER moves to an empty name field without also submitting it")
	type_keys("홍길동")
	check(run.result_input.text == "홍길동","Korean characters arrive in the name field")
	press(KEY_LEFT); press(KEY_TAB)
	check(run.result.page == "identity" and run.result.tab == 0 and run.result_input.text == "홍길동","arrow and TAB keys do not switch report tabs while typing")
	run.result.last_submit = -1000.0
	press(KEY_ENTER)
	var rows := Store.new(app.score_store_path).load_rows()
	check(run.result.saved and run.result.page == "stats" and run.modal_kind == "result" and run.is_inside_tree() and rows.size() == 1 and rows[0].name == "12345 홍길동","one ENTER saves once and stays on the report (it does not also leave to the menu)")
	press(KEY_TAB)
	check(run.result.tab == 1 and run.result.saved,"TAB switches report tabs after the save")
	var first_id: String = run.state.run_id
	run.queue_free(); await process_frame
	# Next participant on the same machine.
	run = new_run(); await process_frame
	check(run.state.run_id != first_id and run.state.run_id != "" and run.result.student_id == "" and run.result.player_name == "" and not run.result.saved and run.result.page == "stats" and run.modal_kind == "" and not is_instance_valid(run.result_input),"a new run has a new id, no draft and no open modal")
	run.state.score = 99; run.state.elapsed = 5.0
	run.state.finish(); run.state.finish()
	run._show_result()
	press(KEY_ENTER)
	check(is_instance_valid(run.result_input) and run.result_input.text == "" and run.result.input_stage == "id","the next participant's ID field is empty")
	run.queue_free(); await process_frame
	check(Store.new(app.score_store_path).load_rows().size() == 1,"a participant who never confirms leaves no record")

func verify_ranking_keys(catalog: Dictionary) -> void:
	var path := work.path_join("rankkeys").path_join("scores.json")
	var store := Store.new(path)
	store.save("11111 가",300,30.0,"k1",{"level":3}); store.save("22222 나",200,20.0,"k2",{"level":2}); store.save("33333 다",100,10.0,"k3",{"level":1})
	var ranking := Ranking.new()
	root.add_child(ranking); ranking.setup(path,catalog); await process_frame
	var closed := [0]
	ranking.closed.connect(func() -> void: closed[0] += 1)
	press(KEY_E,69,true)
	check(ranking.admin_state == "pin" and is_instance_valid(ranking.field) and ranking.field.has_focus() and ranking.field.text == "","Shift+E opens an empty PIN field (the E itself is not typed into it)")
	type_keys("9999"); press(KEY_ENTER)
	check(ranking.admin_state == "pin" and ranking.message == "PIN이 올바르지 않습니다." and closed[0] == 0 and ranking.field.text == "","a wrong PIN is refused and the field is cleared")
	type_keys("11289")
	check(ranking.field.text == "1128","the PIN field holds four characters")
	press(KEY_ENTER)
	check(ranking.admin_state == "active" and closed[0] == 0,"the ENTER that confirms the PIN does not also close the ranking")
	ranking.begin_edit(ranking.ranked()[1])
	check(ranking.admin_state == "edit" and ranking.field.has_focus() and ranking.field.text == "22222 나","rename field focused with the current name")
	type_keys("라")
	press(KEY_ENTER)
	check(ranking.admin_state == "active" and closed[0] == 0 and Store.new(path).load_rows()[1].name == "22222 나라" and ranking.detail_row == null,"the ENTER that confirms a rename does not also close the ranking")
	ranking.begin_edit(ranking.ranked()[1])
	press(KEY_ESCAPE)
	check(ranking.admin_state == "" and closed[0] == 0 and Store.new(path).load_rows()[1].name == "22222 나라","one ESC leaves the rename without changing or closing anything")
	ranking.request_admin()
	press(KEY_ESCAPE)
	check(ranking.admin_state == "" and closed[0] == 0,"one ESC leaves the PIN prompt without closing the ranking")
	ranking.request_admin(); ranking.submit_pin(Ranking.ADMIN_PIN)
	ranking.begin_delete(ranking.ranked()[2])
	press(KEY_ENTER)
	check(ranking.admin_state == "active" and closed[0] == 0 and ids(Store.new(path).load_rows()) == ["k1","k2"],"ENTER deletes one record and does not also close the ranking")
	press(KEY_ENTER)
	check(ids(Store.new(path).load_rows()) == ["k1","k2"],"a second ENTER deletes nothing more")
	# A record removed behind the screen's back (second admin, edited file).
	if closed[0] == 0:
		ranking.request_admin(); ranking.submit_pin(Ranking.ADMIN_PIN)
	ranking.begin_delete(ranking.ranked()[1])
	Store.new(path).admin_delete("k2")
	ranking.confirm_admin()
	check(ranking.message == "기록을 찾을 수 없습니다." and ids(Store.new(path).load_rows()) == ["k1"],"deleting an already deleted record reports it and harms nothing")
	ranking.queue_free(); await process_frame
