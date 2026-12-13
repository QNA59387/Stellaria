extends SceneTree
## P0-03 (MASTER_PLAN_V2): rankings split by difficulty, nickname-only records, and the one-time resend of new-ship records
## the old worker refused. Offline only: the shared client is driven with a mock transport, no server receives anything.
const Outbox = preload("res://scripts/meta/leaderboard_outbox.gd")
const Client = preload("res://scripts/meta/shared_leaderboard_client.gd")
const Store = preload("res://scripts/meta/score_store.gd")
const Report = preload("res://scripts/meta/report.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const Ranking = preload("res://scripts/ui/ranking.gd")
const State = preload("res://scripts/core/run_state.gd")

class MockClient extends Client:
	var requests: Array = []
	func _send(method: int, route: String, body: String = "") -> void:
		busy = true
		requests.append({"method": method, "route": route, "body": body})
	func reply(code: int, payload: Variant) -> void:
		_on_request_completed(HTTPRequest.RESULT_SUCCESS, code, PackedStringArray(), JSON.stringify(payload).to_utf8_buffer())

class BareRun extends RefCounted: # an old run object with no difficulty_id at all
	var score := 10
	var elapsed := 5.0
	var kills := 1
	var total_damage := 3.0
	var max_combo := 1
	var mid_boss_time: Variant = null
	var final_boss_time: Variant = null
	var rush_kills := 0
	var chests_opened := 0
	var high_cards := 0
	var powers_collected := 0
	var level := 2
	var ship_id := "orion"
	var started_at := "2026-12-13 10:00:00"
	var ended_at := "2026-12-13 10:01:00"
	var owned := {}
	var combo_breaks := 0
	var hits_taken := 0
	var damage_taken := 0
	var shield_absorbed := 0
	var phase_blocks := 0
	var healed := 0
	var xp_gained := 0
	var orbs_collected := 0

var checks := 0
var failures := 0
var work := ""

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func write_json(path: String, value: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(value, "  "))
	file.close()

func remove_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for file: String in dir.get_files(): dir.remove(file)
	for child: String in dir.get_directories(): remove_tree(path.path_join(child))
	DirAccess.remove_absolute(path)

func row(id: String, name: String, score: int, date: String, difficulty: Variant = null, ship: String = "orion") -> Dictionary:
	var out := {"id": id, "name": name, "score": score, "time": 60.0, "date": date, "level": 3, "kills": 5, "ship": ship}
	if difficulty != null: out["difficulty"] = difficulty
	return out

func names(buttons: Array) -> Array:
	var out: Array = []
	for button: Button in buttons: out.append(button.text)
	return out

func verify() -> void:
	work = OS.get_temp_dir().path_join("stellaria-rankdiff-%08x%08x" % [randi(), randi()])
	DirAccess.make_dir_recursive_absolute(work)
	verify_report()
	verify_record_meta()
	await verify_ranking()
	verify_outbox()
	verify_client()
	remove_tree(work)
	print("RANK_DIFFICULTY checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)

func verify_report() -> void:
	var rows := [row("a", "가가", 10, "2026-12-01", null), row("b", "나나", 20, "2026-12-02", "hard"), row("c", "다다", 30, "2026-12-03", "normal"),
		row("d", "라라", 40, "2026-12-04", "bogus"), row("e", "마마", 50, "2026-12-05", 7)]
	var normal: Array = Report.rows_of_difficulty(rows, "normal").map(func(r: Dictionary) -> String: return r.id)
	check(normal == ["a", "c", "d", "e"], "a record without a known difficulty counts as 보통 (old records): %s" % [normal])
	check(Report.rows_of_difficulty(rows, "hard").size() == 1 and Report.rows_of_difficulty(rows, "impossible").is_empty(), "each difficulty keeps only its own records")
	check(Report.row_difficulty({}) == "normal" and Report.row_difficulty({"difficulty": "easy"}) == "easy", "row_difficulty reads the field with 보통 as default")
	var groups: Array = Report.ranking_detail_groups({"name": "별사냥", "difficulty": "impossible", "report_version": 1, "report_groups": [["전투", [["점수", "1"]]]]})
	var first: Array = groups[0]
	check(first[0] == "기록" and first[1][0] == ["닉네임", "별사냥"] and first[1].has(["난이도", "불가능"]), "the record group uses release wording and shows the difficulty: %s" % [first])
	check(String(Report.ranking_detail_groups({"report_version": 1, "report_groups": [["전투", [["점수", "1"]]]]})[0][1][0][1]) == "플레이어", "a record without a name shows 플레이어")

func verify_record_meta() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	var s: RefCounted = State.new()
	s.setup(catalog, 5)
	s.difficulty_id = "hard"
	check(Badges.record_meta(s, {}, {}, {}).get("difficulty") == "hard", "the record carries the run's difficulty")
	check(Badges.record_meta(BareRun.new(), {}, {}, {}).get("difficulty") == "normal", "a run object without a difficulty records 보통")

func verify_ranking() -> void:
	var path := work.path_join("ui").path_join("scores.json")
	write_json(path, [
		row("n1", "별사냥", 500, "2026-12-01T10:00:00", null),
		row("e1", "별사냥", 900, "2026-12-05T10:00:00", "easy"),
		row("n2", "달토끼", 700, "2026-12-02T10:00:00", "normal"),
		row("h1", "달토끼", 300, "2026-12-03T10:00:00", "hard"),
	])
	var app: Node = root.get_node_or_null("App")
	var before: Variant = app.get("difficulty") if app != null else null
	if app != null: app.set("difficulty", "easy")
	var ranking: Control = Ranking.new()
	root.add_child(ranking)
	ranking.setup(path, {})
	await process_frame
	check(ranking.difficulty == ("easy" if app != null else "normal"), "the ranking opens on the difficulty last chosen for a sortie")
	if app != null: app.set("difficulty", before)
	ranking.set_difficulty("normal")
	var chips: Node = ranking.find_child("DifficultyTabs", true, false)
	check(chips != null and chips.get_child_count() == 4 and (chips.get_child(1) as Button).button_pressed and (chips.get_child(1) as Button).text == "보통", "four difficulty chips with 보통 lit")
	var listed: Array = names(ranking.row_buttons)
	check(listed.size() == 2 and String(listed[0]).contains("달토끼") and String(listed[1]).contains("별사냥") and String(listed[1]).contains("500"),
		"보통 lists each player's newest 보통 record; a newer 쉬움 run does not replace it: %s" % [listed])
	ranking.set_difficulty("easy")
	listed = names(ranking.row_buttons)
	check(listed.size() == 1 and String(listed[0]).contains("900"), "쉬움 lists only the 쉬움 record")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_D
	ranking._unhandled_input(key)
	check(ranking.difficulty == "normal", "D moves to the next difficulty (쉬움 -> 보통)")
	ranking.set_difficulty("impossible")
	var labels: Array = ranking.find_children("*", "Label", true, false)
	check(ranking.row_buttons.is_empty() and labels.any(func(l: Label) -> bool: return l.text == "불가능 난이도에 저장된 기록이 없습니다."), "an empty difficulty says so by name")
	ranking._unhandled_input(key)
	check(ranking.difficulty == "easy", "D wraps from 불가능 to 쉬움")
	ranking.set_difficulty("hard")
	ranking.open_detail(ranking.ranked()[0])
	var history: Array = ranking.history_of(ranking.detail_row)
	check(history.size() == 2 and ranking.history_text(history[0]).ends_with("· 어려움") and ranking.history_text(history[1]).ends_with("· 보통"), "a player's past records name their difficulty")
	var text := "\n".join(ranking.detail_lines())
	check(not text.contains("참가") and not text.contains("학번"), "no school-event wording in a record")
	ranking.free()

func verify_outbox() -> void:
	var config := work.path_join("box").path_join("leaderboard.json")
	write_json(config, {"url": "https://scores.example.test/", "event": "release", "token": "test-token"})
	var box: Variant = Outbox.new(config)
	check(not box.enqueue(row("bad", "가가", 1, "2026-12-01", "extreme")), "an unknown difficulty never enters the queue")
	check(box.enqueue(row("ok", "가가", 1, "2026-12-01", "hard")) and box.acknowledge("ok"), "a known difficulty does")
	# Records the old worker refused (400): one of a new ship, one of an old ship, and a new ship refused for size (413).
	for item: Dictionary in [row("swarm-run", "가가", 10, "2026-12-01", "normal", "swarm"), row("orion-run", "나나", 20, "2026-12-02", "normal", "orion"),
			row("big-run", "다다", 30, "2026-12-03", "normal", "lumen")]:
		check(box.enqueue(item), "fixture: queued %s" % item.id)
	check(box.quarantine("swarm-run", 400) and box.quarantine("orion-run", 400) and box.quarantine("big-run", 413), "fixture: three refused records")
	check(box.requeue_refused_ships(["orion", "flare"]) == 0 and box.pending.is_empty(), "an old server's ship list sends nothing back")
	var reopened: Variant = Outbox.new(config)
	check(reopened.requeue_refused_ships(Array(["orion", "swarm", "lumen"])) == 1 and reopened.pending.has("swarm-run") and reopened.rejected.size() == 2,
		"a server that takes the ship gets the refused new-ship record back; the old-ship and size refusals stay held")
	check(reopened.resent.has("swarm-run") and Outbox.new(config).resent.has("swarm-run") and Outbox.new(config).pending.has("swarm-run"), "the second try is remembered across a restart")
	check(reopened.quarantine("swarm-run", 400) and reopened.requeue_refused_ships(["swarm"]) == 0 and reopened.rejected.has("swarm-run"), "a record refused again is not sent a third time")
	check(not reopened.enqueue(row("swarm-run", "가가", 10, "2026-12-01", "normal", "swarm")), "a held record is not queued again from the result screen")

func verify_client() -> void:
	var config := work.path_join("client").path_join("leaderboard.json")
	write_json(config, {"url": "https://scores.example.test/", "event": "release", "token": "test-token"})
	var transport := MockClient.new()
	root.add_child(transport)
	transport.state = Outbox.new(config)
	check(not transport.has_method("admin_change") and not transport.has_method("can_admin") and not transport.has_signal("admin_finished"), "the client has no admin helpers any more")
	transport.queue_score(row("phantom-run", "라라", 40, "2026-12-04", "easy", "phantom"))
	transport._pump()
	var sent: Variant = JSON.parse_string(String(transport.requests.back().body))
	check(sent is Dictionary and sent.get("difficulty") == "easy", "the uploaded record carries its difficulty")
	transport.reply(400, {"error": "Invalid score"})
	check(transport.state.rejected.has("phantom-run"), "fixture: the old worker refused the phantom record")
	transport.reply(200, {"rows": []})
	check(transport.state.rejected.has("phantom-run") and transport.pending_count() == 0, "an old server's answer (no ship list) changes nothing")
	transport.refresh()
	transport.reply(200, {"rows": [], "ships": ["orion", "phantom"], "difficulties": ["easy", "normal", "hard", "impossible"]})
	check(transport.state.pending.has("phantom-run") and transport.status.contains("다시 전송"), "a newer server's ship list puts the record back and says so")
	check(transport.requests.back().method == HTTPClient.METHOD_POST and String(transport.requests.back().body).contains("phantom-run"), "and the record goes out at once")
	transport.reply(200, {"id": "phantom-run", "saved": true})
	check(transport.pending_count() == 0 and not transport.state.rejected.has("phantom-run"), "accepted on the second try")
	transport.free()
