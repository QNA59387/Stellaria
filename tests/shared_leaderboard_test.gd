extends SceneTree
## Pure offline checks: configuration isolation, durable retry queue, idempotency,
## cache merge, and corrupt-file recovery. No real leaderboard receives test rows.

const Outbox = preload("res://scripts/meta/leaderboard_outbox.gd")
const Client = preload("res://scripts/meta/shared_leaderboard_client.gd")
class MockClient extends Client:
	var requests: Array = []
	func _send(method: int, route: String, body: String = "") -> void:
		busy = true
		requests.append({"method": method, "route": route, "body": body})
	func reply(code: int, payload: Variant) -> void:
		_on_request_completed(HTTPRequest.RESULT_SUCCESS, code, PackedStringArray(), JSON.stringify(payload).to_utf8_buffer())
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

func verify() -> void:
	work = OS.get_temp_dir().path_join("stellaria-shared-%08x%08x" % [randi(), randi()])
	DirAccess.make_dir_recursive_absolute(work)
	var missing: Variant = Outbox.new(work.path_join("missing.json"))
	check(not missing.enabled and missing.pending.is_empty(), "missing config is strictly local-only")

	var bad_path := work.path_join("bad.json")
	write_json(bad_path, {"url":"http://example.com", "event":"event", "token":"x"})
	var bad: Variant = Outbox.new(bad_path)
	check(not bad.enabled and bad.warning != "", "plain remote HTTP is refused")

	var config := work.path_join("leaderboard.json")
	write_json(config, {"url":"https://scores.example.test/", "event":"school-2026", "token":"test-token"})
	var box: Variant = Outbox.new(config)
	check(box.enabled and box.url == "https://scores.example.test", "valid HTTPS config is enabled and normalized")
	var row_a := {"id":"run-a", "name":"12345 가", "score":100, "time":20.0, "level":3, "kills":9}
	var row_b := {"id":"run-b", "name":"23456 나", "score":200, "time":30.0, "level":4}
	check(box.enqueue(row_a) and box.enqueue(row_a) and box.pending.size() == 1, "run id makes queued retries idempotent")
	var resumed: Variant = Outbox.new(config)
	check(resumed.pending.size() == 1 and resumed.first_pending().id == "run-a", "pending upload survives restart")
	check(resumed.acknowledge("run-a") and Outbox.new(config).pending.is_empty(), "acknowledged upload is removed durably")

	check(resumed.replace_cache([row_b]), "remote cache is written atomically")
	resumed.enqueue(row_a)
	var merged: Array = resumed.merged([{"id":"run-b", "name":"23456 나", "score":200, "time":30.0, "level":4, "damage":777}])
	check(merged.size() == 1 and merged[0].id == "run-b" and not merged[0].has("damage") and resumed.pending.has("run-a"), "shared rows use only server data; unsent records remain safely queued")
	check(resumed.merged([{"id":"old-event", "name":"OLD", "score":99999, "time":1}]).size() == 1, "unsubmitted local rows cannot pollute the event or resurrect a remote deletion")
	check(Outbox.new(config).cached_rows.size() == 1, "JSON-decoded cache survives restart")
	check(resumed.enqueue(Outbox.upload_row(row_b)), "real upload serialization is accepted by the queue")
	check(not resumed.replace_cache([{"id":"broken", "name":"x", "score":1, "time":0, "kills":[]}]) and resumed.cached_rows.size() == 1, "malformed row cannot clear a valid cache")
	for url: String in ["http://localhost.evil.test", "http://127.0.0.1.evil.test", "http://localhost@evil.test", "https://", "https://ok.test/#bad"]:
		check(not Outbox._valid_url(url), "reject credential-leaking URL: " + url)
	check(Outbox._valid_url("http://127.0.0.1:8123") and Outbox._valid_url("https://scores.example.test/api"), "valid exact loopback and HTTPS route accepted")
	var original_pending: int = resumed.pending.size()
	var original_path: String = resumed.outbox_path
	resumed.outbox_path = work.path_join("cannot-write")
	DirAccess.make_dir_recursive_absolute(resumed.outbox_path + ".tmp")
	check(not resumed.acknowledge("run-a") and resumed.pending.size() == original_pending, "failed acknowledgement write keeps pending record in memory")
	resumed.outbox_path = original_path
	DirAccess.rename_absolute(original_path, original_path + ".bak")
	check(Outbox.new(config).pending.size() == original_pending, "interrupted replace recovers backup before reading queue")

	write_json(resumed.cache_path, {"rows":"not-an-array"})
	var damaged: Variant = Outbox.new(config)
	check(damaged.warning != "" and damaged.cached_rows.is_empty() and damaged.pending.size() == original_pending, "damaged cache is ignored while upload queue is preserved")
	write_json(damaged.outbox_path, {"pending":{"bad":42}})
	var corrupt: Variant = Outbox.new(config)
	var corrupt_text := FileAccess.get_file_as_string(damaged.outbox_path)
	check(not corrupt.enqueue(row_a) and FileAccess.get_file_as_string(damaged.outbox_path) == corrupt_text, "corrupt queue is not silently overwritten by next save")
	write_json(damaged.outbox_path, {"pending":{}})
	var transport := MockClient.new()
	root.add_child(transport)
	transport.state = Outbox.new(config)
	transport.refresh()
	transport.reply(503, {})
	transport.next_retry_msec = 0
	transport._pump()
	check(transport.requests.size() == 2 and transport.requests[1].method == HTTPClient.METHOD_GET, "failed GET really retries the request")
	transport.reply(200, {"rows":[row_b]})
	check(transport.state.cached_rows.size() == 1, "wire JSON rows reach the visible cache")
	check(transport.queue_score(row_a), "public queue_score accepts an actual record")
	transport._pump()
	transport.reply(200, {"id":"run-a", "saved":"true"})
	check(transport.pending_count() == 1, "string true cannot acknowledge an upload")
	transport.next_retry_msec = 0
	transport._pump()
	transport.reply(200, {"id":"run-a", "saved":true})
	check(transport.pending_count() == 0 and transport.requests.back().method == HTTPClient.METHOD_GET, "upload acknowledgement is persisted and followed by refresh")
	transport.reply(200, {"rows":[row_b, row_a]})
	check(transport.merged_rows([]).size() == 2, "successful wire roundtrip displays both participants")
	var poison := row_a.duplicate(true)
	poison.id = "rejected-run"
	transport.queue_score(poison)
	transport._pump()
	transport.reply(400, {"error":"Invalid score"})
	check(transport.pending_count() == 0 and transport.state.rejected.has("rejected-run"), "permanent rejection is preserved without blocking the queue")
	check(Outbox.new(config).rejected.has("rejected-run"), "rejected record survives restart")
	transport.reply(200, {"rows":[row_b, row_a]})
	check(transport.status.contains("전송 거부 1개"), "rejection stays visible after a successful refresh")
	var ranking := preload("res://scripts/ui/ranking.gd").new()
	root.add_child(ranking)
	ranking.setup(work.path_join("ui-scores.json"), {}, transport)
	ranking.request_admin()
	var input: LineEdit = ranking.field
	input.text = "12"
	transport.status_changed.emit("공유 연결됨")
	transport.rows_changed.emit()
	check(ranking.field == input and input.text == "12", "network updates cannot destroy partially entered admin PIN")
	check(ranking.show_shared, "admin stays on the shared list: edits there apply to every computer (2026-10-24)")
	ranking.free()
	transport.free()

	var client := Client.new()
	get_root().add_child(client)
	client.setup(work.path_join("none.json"))
	check(not client.is_enabled() and client.status.contains("미설정"), "client stays inert without config")
	client.state = box
	client._retry("offline")
	var first_retry := client.next_retry_msec
	client._retry("offline again")
	check(client.retry_attempt == 2 and client.next_retry_msec > first_retry, "network failures use bounded increasing retry delays")
	client._on_request_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), "not-json".to_utf8_buffer())
	check(client.status.contains("응답") and client.retry_attempt == 3, "malformed success response is retried instead of dropping a score")
	client.queue_free()

	remove_tree(work)
	check(not DirAccess.dir_exists_absolute(work), "temporary test directory removed")
	print("SHARED_LEADERBOARD checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
