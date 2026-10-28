extends SceneTree
## Real HTTPRequest/TCP loopback contract; no external endpoint or real records.
const Client = preload("res://scripts/meta/shared_leaderboard_client.gd")
var server := TCPServer.new()
var peers: Array = []
var rows := {}
var work := ""
var checks := 0
var failures := 0
var post_count := 0

func _initialize() -> void: call_deferred("verify")

func _process(_dt: float) -> bool:
	if server.is_connection_available():
		peers.append({"peer":server.take_connection(), "bytes":PackedByteArray()})
	for item: Dictionary in peers.duplicate():
		var peer: StreamPeerTCP = item.peer
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			peers.erase(item)
			continue
		var available := peer.get_available_bytes()
		if available > 0:
			var received := peer.get_data(available)
			if received[0] == OK: item.bytes.append_array(received[1])
		var text: String = item.bytes.get_string_from_utf8()
		var end := text.find("\r\n\r\n")
		if end < 0: continue
		var headers := text.left(end).to_lower()
		var length := 0
		for line: String in headers.split("\r\n"):
			if line.begins_with("content-length:"): length = int(line.substr(15).strip_edges())
		var body_start := end + 4
		if item.bytes.size() < body_start + length: continue
		var payload := {}
		if headers.begins_with("post "):
			var row: Variant = JSON.parse_string(item.bytes.slice(body_start).get_string_from_utf8())
			if not row is Dictionary: continue
			post_count += 1
			if not rows.has(row.id): rows[row.id] = row
			payload = {"id":row.id, "saved":true}
		else:
			payload = {"rows":rows.values()}
		var body := JSON.stringify(payload).to_utf8_buffer()
		peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % body.size()).to_utf8_buffer())
		peer.put_data(body)
		# Keep a reference until the client has consumed the response.
		item.bytes = PackedByteArray()
	return false

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func until(predicate: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline:
		if predicate.call(): return true
		await process_frame
	return false

func create_client(folder: String, port: int) -> Node:
	var dir := work.path_join(folder)
	DirAccess.make_dir_recursive_absolute(dir)
	var config := dir.path_join("leaderboard.json")
	var file := FileAccess.open(config, FileAccess.WRITE)
	file.store_string(JSON.stringify({"url":"http://127.0.0.1:%d" % port, "event":"synthetic-test", "token":"synthetic-token"}))
	file.close()
	var client := Client.new()
	root.add_child(client)
	client.setup(config)
	return client

func cleanup(path: String) -> void:
	var dir := DirAccess.open(path)
	for file: String in dir.get_files(): dir.remove(file)
	for folder: String in dir.get_directories(): cleanup(path.path_join(folder))
	DirAccess.remove_absolute(path)

func verify() -> void:
	var error := server.listen(0, "127.0.0.1")
	check(error == OK, "loopback listener starts")
	if error != OK: quit(1); return
	work = OS.get_temp_dir().path_join("stellaria-http-%08x%08x" % [randi(),randi()])
	DirAccess.make_dir_recursive_absolute(work)
	var a: Variant = create_client("a", server.get_local_port())
	var b: Variant = create_client("b", server.get_local_port())
	check(await until(func() -> bool: return a.status.begins_with("공유 연결됨") and b.status.begins_with("공유 연결됨")), "both real HTTP clients fetch")
	var full := {"id":"synthetic-run","name":"12345 TEST","score":100,"time":2.0,"orbs_collected":23,
		"report_version":1,"report_groups":[["성장 기록",[["수집 오브","23"]]]]}
	check(a.queue_score(full), "actual queue_score accepts record")
	check(await until(func() -> bool: return a.pending_count() == 0 and rows.size() == 1 and not a.busy), "real POST is acknowledged and queue drains")
	b.refresh()
	check(await until(func() -> bool: return b.merged_rows([]).size() == 1), "second client sees first client record")
	var received: Dictionary = b.merged_rows([])[0]
	check(received.name == full.name and received.report_groups == full.report_groups and received.orbs_collected == 23, "full identity and report reach a second HTTP client unchanged")
	check(a.merged_rows([{"id":full.id,"damage":9999}]) == b.merged_rows([]), "same server snapshot stays identical despite different local histories")
	b.watching = true
	rows[full.id].name = "서버 수정"
	b._poll_left = 0.0
	check(await until(func() -> bool: return b.merged_rows([])[0].name == "서버 수정"), "open ranking automatically receives remote edits")
	a.free()
	a = create_client("a", server.get_local_port())
	check(await until(func() -> bool: return a.status.begins_with("공유 연결됨")), "restarted client reconnects")
	check(post_count == 1 and a.merged_rows([]).size() == 1, "restart keeps cache without reposting acknowledged run")
	rows.clear()
	b._poll_left = 0.0
	check(await until(func() -> bool: return b.merged_rows([]).is_empty()), "automatic refresh removes remotely deleted records")
	a.free(); b.free()
	for item: Dictionary in peers: item.peer.disconnect_from_host()
	peers.clear()
	server.stop()
	cleanup(work)
	print("SHARED_HTTP checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
