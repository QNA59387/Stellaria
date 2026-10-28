extends Node
## Optional non-blocking shared leaderboard transport. It never blocks or replaces
## local score saving. The administrator credential is never shipped: only a PC that holds the admin token file
## (user://leaderboard_admin.txt, or Documents/Stellaria_admin/ADMIN_TOKEN.txt) can rename or delete shared rows, and the
## token is never printed or written anywhere (2026-10-24: admin edits apply to every computer).

signal rows_changed
signal status_changed(text: String)
signal admin_finished(ok: bool, text: String)

const POLL_SECONDS := 5.0 # while a ranking is open, fresh rows every few seconds

const Outbox = preload("res://scripts/meta/leaderboard_outbox.gd")
const RETRY_SECONDS := [2.0, 5.0, 15.0, 30.0, 60.0]

var state
var status := "이 컴퓨터 기록 · 공유 서버 미설정"
var busy := false
var retry_attempt := 0
var next_retry_msec := 0
var refresh_after_upload := false
var _request_kind := ""
var _request_id := ""
var _http: HTTPRequest
var _retry_rng := RandomNumberGenerator.new()
var _admin_token := ""
var _admin_queue: Array[Dictionary] = []
var watching := false # a ranking screen is open: poll
var _poll_left := 0.0
var last_sync_at := ""

func setup(config_path: String = "user://leaderboard.json", state_folder: String = "") -> void:
	_retry_rng.randomize()
	state = Outbox.new(config_path, state_folder)
	if not state.enabled:
		_set_status(state.warning if state.warning != "" else "이 컴퓨터 기록 · 공유 서버 미설정")
		set_process(false)
		return
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	_http.use_threads = true # 2026-10-29: the TLS handshake ran on the main thread, a 40 ms frame mid-run for every upload
	_http.max_redirects = 0 # Never forward the event token to a redirected host.
	_http.body_size_limit = 8 * 1024 * 1024
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)
	_admin_token = _read_admin_token()
	set_process(true)
	_set_status("기록 보관 완료 · 공유 연결 확인 중" if not state.pending.is_empty() else "공유 서버 연결 중")
	if state.warning != "": _set_status(state.warning)
	call_deferred("refresh")

func queue_score(row: Dictionary) -> bool:
	if state == null or not state.enabled: return false
	if not state.enqueue(Outbox.upload_row(row)):
		_set_status("기록은 저장했지만 공유 전송 대기 파일을 쓰지 못했습니다.")
		return false
	_set_status("기록 보관 완료 · 공유 전송 대기")
	retry_attempt = 0
	next_retry_msec = 0
	call_deferred("_pump")
	rows_changed.emit()
	return true

func queue_performance(report: Dictionary) -> bool:
	if state == null or not state.enabled: return false
	if not state.enqueue_performance(report):
		_set_status("성능 기록은 로컬 저장됐지만 공유 전송 대기 파일을 쓰지 못했습니다.")
		return false
	_set_status("성능 기록 보관 완료 · Cloudflare 전송 대기")
	retry_attempt = 0
	next_retry_msec = 0
	call_deferred("_pump")
	return true

func merged_rows(local_rows: Array) -> Array:
	return state.merged(local_rows) if state != null and state.enabled else local_rows

func is_enabled() -> bool:
	return state != null and state.enabled

func pending_count() -> int:
	return state.pending.size() if state != null and state.enabled else 0

func refresh() -> void:
	if not is_enabled(): return
	retry_attempt = 0
	next_retry_msec = 0
	refresh_after_upload = true
	_pump()

## The admin token from this PC's file, or "" (then shared rows cannot be changed from here).
static func _read_admin_token() -> String:
	for path: String in ["user://leaderboard_admin.txt", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join("Stellaria_admin/ADMIN_TOKEN.txt")]:
		if FileAccess.file_exists(path):
			var text := FileAccess.get_file_as_string(path).strip_edges()
			if text.length() >= 32: return text
	return ""

## The PIN typed into the ranking (2026-10-28 user: anyone who knows it may administer, on any computer). Kept in memory only.
var admin_pin := ""

func can_admin() -> bool:
	return is_enabled() and (_admin_token != "" or admin_pin != "")

## Rename (name != "") or delete a shared row for every computer; the answer comes as admin_finished.
func admin_change(run_id: String, new_name: String = "") -> bool:
	if not can_admin(): return false
	_admin_queue.append({"id": run_id, "name": new_name})
	call_deferred("_pump")
	return true

var _perf_waiting := false
func _in_run() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == "res://scenes/run.tscn"

func _process(delta: float) -> void:
	if _perf_waiting and not busy and not _in_run():
		_perf_waiting = false
		_pump()
	if watching and not busy and next_retry_msec == 0:
		_poll_left -= delta
		if _poll_left <= 0.0:
			_poll_left = POLL_SECONDS
			refresh()
	if not busy and next_retry_msec > 0 and Time.get_ticks_msec() >= next_retry_msec:
		next_retry_msec = 0
		_pump()

func _pump() -> void:
	if not is_enabled() or busy or (next_retry_msec > 0 and Time.get_ticks_msec() < next_retry_msec): return
	if not _admin_queue.is_empty():
		var change: Dictionary = _admin_queue[0]
		_request_kind = "admin"
		_request_id = String(change.id)
		var body := {"id": _request_id}
		if String(change.name) != "": body.name = String(change.name)
		_send(HTTPClient.METHOD_PATCH if String(change.name) != "" else HTTPClient.METHOD_DELETE, "/scores", JSON.stringify(body))
	elif not state.pending.is_empty():
		var row: Dictionary = state.first_pending()
		_request_kind = "post"
		_request_id = String(row.get("id", ""))
		_send(HTTPClient.METHOD_POST, "/scores", JSON.stringify(row))
	elif not state.perf_pending.is_empty() and _in_run():
		# 2026-10-29: a performance report is megabytes of JSON -- built and sent mid-run it cost a 50-80 ms frame. Wait for the menu.
		_perf_waiting = true
	elif not state.perf_pending.is_empty():
		var report: Dictionary = state.first_performance()
		_request_kind = "performance_post"
		_request_id = String(report.get("id", ""))
		_send(HTTPClient.METHOD_POST, "/performance", JSON.stringify(report))
	elif refresh_after_upload and _in_run():
		# 2026-10-29: the whole ranking (about 600 KB) was fetched, parsed and cached mid-run -- a 40 ms frame early in each run.
		# Nothing in a run shows it; it is fetched back in the menu.
		_perf_waiting = true
	elif refresh_after_upload:
		refresh_after_upload = false
		_request_kind = "get"
		_request_id = ""
		_send(HTTPClient.METHOD_GET, "/scores")

func _send(method: int, route: String, body: String = "") -> void:
	busy = true
	var headers := ["Accept: application/json", "Authorization: Bearer " + state.token, "X-Event-ID: " + state.event_id]
	if _request_kind == "admin":
		if _admin_token != "": headers.append("X-Admin-Token: " + _admin_token)
		if admin_pin != "": headers.append("X-Admin-Pin: " + admin_pin)
	if body != "": headers.append("Content-Type: application/json")
	var error := _http.request(state.url + route, headers, method, body)
	if error != OK:
		busy = false
		_retry("공유 서버에 연결할 수 없습니다.")

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	if _request_kind == "admin":
		var change: Dictionary = _admin_queue.pop_front() if not _admin_queue.is_empty() else {}
		if result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300:
			admin_finished.emit(true, "모든 컴퓨터에 반영했습니다.")
			refresh()
		elif response_code == 403:
			admin_finished.emit(false, "관리자 인증에 실패했습니다.")
		elif response_code == 404:
			admin_finished.emit(false, "서버에 없는 기록입니다.")
		else:
			_admin_queue.push_front(change) # try again shortly
			_retry("공유 서버에 연결할 수 없습니다 · 관리자 변경 재시도 중")
			return
		_pump()
		return
	if result == HTTPRequest.RESULT_SUCCESS and _request_kind == "post" and response_code in [400, 413, 422]:
		if not state.quarantine(_request_id, response_code):
			_retry("거부된 기록을 별도 보관하지 못했습니다 · 다시 확인합니다")
			return
		refresh_after_upload = true
		retry_attempt = 0
		_set_status("서버가 거부한 기록은 별도 보관했습니다")
		rows_changed.emit()
		_pump()
		return
	# 2026-10-28: a performance report the server refuses for good (an empty ship from an old build) is dropped -- it blocked the
	# queue's head for days, and with the queue full every new report was lost. The local JSON/TXT stays on this PC.
	if result == HTTPRequest.RESULT_SUCCESS and _request_kind == "performance_post" and response_code in [400, 413, 422]:
		state.acknowledge_performance(_request_id)
		retry_attempt = 0
		_set_status("서버가 받지 않는 성능 기록 1개를 건너뛰었습니다 (로컬 파일은 보관)")
		_pump()
		return
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		var message := "공유 인증을 확인해주세요." if response_code in [401, 403] else "공유 연결 끊김 · 자동 재시도 중"
		_retry(message)
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or not json.data is Dictionary:
		_retry("공유 서버 응답이 올바르지 않습니다 · 자동 재시도 중")
		return
	if _request_kind in ["post", "performance_post"]:
		if not json.data.get("id") is String or json.data.id != _request_id or not json.data.get("saved") is bool or not json.data.saved:
			_retry("공유 서버 저장 확인 응답이 올바르지 않습니다 · 자동 재시도 중")
			return
		var acknowledged: bool = state.acknowledge(_request_id) if _request_kind == "post" else state.acknowledge_performance(_request_id)
		if not acknowledged:
			_retry("공유 저장 확인을 기록하지 못했습니다 · 다시 확인합니다")
			return
		if _request_kind == "post": refresh_after_upload = true
		retry_attempt = 0
		_set_status("Cloudflare 성능 기록 전송 완료" if _request_kind == "performance_post" else ("공유 전송 완료" if state.pending.is_empty() else "공유 전송 중 · %d개 남음" % state.pending.size()))
		rows_changed.emit()
		_pump()
	else:
		var received: Variant = json.data.get("rows")
		if not received is Array:
			_retry("공유 서버 응답이 올바르지 않습니다 · 자동 재시도 중")
			return
		if not state.replace_cache(received):
			_retry("공유 기록이 올바르지 않거나 저장할 수 없습니다 · 다시 확인합니다")
			return
		retry_attempt = 0
		next_retry_msec = 0
		last_sync_at = Time.get_time_string_from_system()
		_set_status("공유 연결됨")
		rows_changed.emit()
		_pump() # A new score may have been queued while GET was in flight.

func _retry(message: String) -> void:
	if _request_kind == "get": refresh_after_upload = true
	_set_status(message)
	var delay: float = RETRY_SECONDS[mini(retry_attempt, RETRY_SECONDS.size() - 1)]
	# Private RNG: clients in the same event do not retry in lockstep.
	delay *= _retry_rng.randf_range(0.9, 1.1)
	next_retry_msec = Time.get_ticks_msec() + roundi(delay * 1000.0)
	retry_attempt = mini(retry_attempt + 1, RETRY_SECONDS.size() - 1)

func _set_status(value: String) -> void:
	if state != null and state.enabled:
		value += " · 서버 기록 %d개" % state.cached_rows.size()
		if last_sync_at != "": value += " · 갱신 " + last_sync_at
		else: value += " · 저장된 목록 (연결 확인 중)"
		if not state.pending.is_empty(): value += " · 미전송 %d개 (랭킹 미반영)" % state.pending.size()
		if not state.perf_pending.is_empty(): value += " · 성능 기록 미전송 %d개" % state.perf_pending.size()
	if state != null and not state.rejected.is_empty():
		value += " · 전송 거부 %d개 별도 보관" % state.rejected.size()
	if status == value: return
	status = value
	status_changed.emit(status)
