extends RefCounted
## Disk-backed state for the optional shared leaderboard. Local scores remain the
## source of truth; this object only owns the upload queue and a remote cache.

const CONFIG_NAME := "leaderboard.json"
const MAX_PENDING := 2000
const MAX_CACHE := 2000
const MAX_PERF_PENDING := 32
## P0-03: the ships the worker accepted before the 14-ship list (07d60e4). A record of any other ship that the old worker
## refused (400) is sent once more when a server says it now takes that ship; a refusal of one of these six was not about the ship.
const OLD_SERVER_SHIPS := ["orion", "flare", "splitter", "titan", "swift", "piercer"]

var config_path: String
var storage_dir: String
var enabled := false
var url := ""
var event_id := ""
var token := ""
var outbox_path := ""
var cache_path := ""
var perf_outbox_path := ""
var pending: Dictionary = {}
var perf_pending: Dictionary = {}
var rejected: Dictionary = {}
var resent: Dictionary = {} # run id -> true: already given its one second try (P0-03)
var cached_rows: Array = []
var warning := ""
var queue_writable := true

func _init(path: String = "user://" + CONFIG_NAME, state_folder: String = "") -> void:
	config_path = path
	storage_dir = state_folder if state_folder != "" else path.get_base_dir()
	_load_config()
	if enabled:
		_load_state()

func _load_config() -> void:
	if not FileAccess.file_exists(config_path): return
	var parsed: Variant = _read_json(config_path)
	if not parsed is Dictionary:
		warning = "공유 랭킹 설정 파일을 읽을 수 없습니다."
		return
	for key: String in ["url", "event", "token"]:
		if not parsed.get(key) is String:
			warning = "공유 랭킹 설정이 올바르지 않습니다."
			return
	url = String(parsed.get("url", "")).strip_edges().trim_suffix("/")
	event_id = String(parsed.get("event", "")).strip_edges()
	token = String(parsed.get("token", "")).strip_edges()
	if not _valid_url(url) or event_id == "" or event_id.length() > 80 or token == "":
		warning = "공유 랭킹 설정이 올바르지 않습니다."
		url = ""; event_id = ""; token = ""
		return
	for c: String in event_id:
		if c.unicode_at(0) < 33 or c.unicode_at(0) > 126:
			warning = "공유 랭킹 이벤트 이름은 영문/숫자로 설정해주세요."
			url = ""; event_id = ""; token = ""
			return
	for c: String in token:
		if c.unicode_at(0) < 33 or c.unicode_at(0) > 126:
			warning = "공유 랭킹 인증 설정이 올바르지 않습니다."
			return
	enabled = true
	var namespace_id := _sha256(url + "|" + event_id).left(16)
	outbox_path = storage_dir.path_join("score-outbox-%s.json" % namespace_id)
	cache_path = storage_dir.path_join("score-cache-%s.json" % namespace_id)
	perf_outbox_path = storage_dir.path_join("performance-outbox-%s.json" % namespace_id)

func _load_state() -> void:
	# Recover the last complete generation if interrupted between the two renames.
	for path: String in [outbox_path, cache_path]:
		if not FileAccess.file_exists(path) and FileAccess.file_exists(path + ".bak"):
			if DirAccess.rename_absolute(path + ".bak", path) != OK and path == outbox_path:
				queue_writable = false
		elif not FileAccess.file_exists(path) and FileAccess.file_exists(path + ".tmp"):
			if _read_json(path + ".tmp") != null:
				if DirAccess.rename_absolute(path + ".tmp", path) != OK and path == outbox_path: queue_writable = false
			elif path == outbox_path: queue_writable = false
	var queue: Variant = _read_json(outbox_path) if FileAccess.file_exists(outbox_path) else {}
	if queue is Dictionary:
		var stored_rejected: Variant = queue.get("rejected", {})
		if stored_rejected is Dictionary:
			rejected = stored_rejected.duplicate(true)
		else: queue_writable = false
		var stored_resent: Variant = queue.get("resent", {})
		if stored_resent is Dictionary: resent = stored_resent.duplicate(true)
		else: queue_writable = false
		var raw: Variant = queue.get("pending", queue)
		if raw is Dictionary:
			for key: Variant in raw:
				if not key is String or not _valid_row(raw[key]) or raw[key].id != key:
					queue_writable = false
					break
				pending[key] = raw[key]
		else: queue_writable = false
	else: queue_writable = false
	if not queue_writable:
		pending.clear()
		warning = "전송 대기 파일이 손상되어 원본을 보존했습니다."
	var cache: Variant = _read_json(cache_path) if FileAccess.file_exists(cache_path) else []
	if cache is Dictionary: cache = cache.get("rows", [])
	if cache is Array:
		for row: Variant in cache:
			if _valid_row(row): cached_rows.append(row)
	elif FileAccess.file_exists(cache_path): warning = "공유 랭킹 캐시가 손상되어 다시 받습니다."
	var perf_queue: Variant = _read_json(perf_outbox_path) if FileAccess.file_exists(perf_outbox_path) else {}
	if perf_queue is Dictionary:
		var raw_perf: Variant = perf_queue.get("pending", perf_queue)
		if raw_perf is Dictionary:
			for key: Variant in raw_perf:
				if key is String and raw_perf[key] is Dictionary and String(raw_perf[key].get("id", "")) == key:
					perf_pending[key] = raw_perf[key]
				else: warning = "성능 기록 전송 대기 파일 일부를 읽지 못했습니다."
	elif FileAccess.file_exists(perf_outbox_path): warning = "성능 기록 전송 대기 파일을 읽을 수 없습니다."

func enqueue_performance(report: Dictionary) -> bool:
	if not enabled or not report.get("id") is String or String(report.id).is_empty(): return false
	var id := String(report.id)
	if perf_pending.has(id): return true
	var next := perf_pending.duplicate(true)
	# Full: the oldest report gives way to the newest (2026-10-28: a full queue silently dropped every new run).
	while next.size() >= MAX_PERF_PENDING:
		var keys := next.keys()
		keys.sort()
		next.erase(keys[0])
	next[id] = report.duplicate(true)
	if not _write_json(perf_outbox_path, {"version": 1, "pending": next}): return false
	perf_pending = next
	return true

func first_performance() -> Dictionary:
	if perf_pending.is_empty(): return {}
	var keys := perf_pending.keys()
	keys.sort()
	return perf_pending[keys[0]]

func acknowledge_performance(id: String) -> bool:
	if not perf_pending.has(id): return true
	var next := perf_pending.duplicate(true)
	next.erase(id)
	if not _write_json(perf_outbox_path, {"version": 1, "pending": next}): return false
	perf_pending = next
	return true

func enqueue(row: Dictionary) -> bool:
	if not enabled or not queue_writable or not _valid_row(row): return false
	var run_id := String(row.get("id", ""))
	if run_id == "": return false
	if pending.has(run_id): return true
	if rejected.has(run_id): return false
	# Never evict an unsent record to make room for a new one.
	if pending.size() >= MAX_PENDING: return false
	var next := pending.duplicate(true)
	next[run_id] = row.duplicate(true)
	if not _write_queue(next, rejected, resent): return false
	pending = next
	return true

func acknowledge(run_id: String) -> bool:
	if not pending.has(run_id): return true
	var next := pending.duplicate(true)
	next.erase(run_id)
	if not _write_queue(next, rejected, resent): return false
	pending = next
	return true

func quarantine(run_id: String, response_code: int) -> bool:
	if not queue_writable or not pending.has(run_id): return false
	var next := pending.duplicate(true)
	var held := rejected.duplicate(true)
	held[run_id] = {"row": next[run_id], "http_status": response_code}
	next.erase(run_id)
	if not _write_queue(next, held, resent): return false
	pending = next
	rejected = held
	return true

## P0-03: puts back into the queue, once, each refused record of a ship the server now names in `server_ships` (the newer
## worker lists them in its GET /scores answer) when the old worker could not take that ship. Returns how many went back.
func requeue_refused_ships(server_ships: Array) -> int:
	if not enabled or not queue_writable or rejected.is_empty(): return 0
	var next := pending.duplicate(true)
	var held := rejected.duplicate(true)
	var tried := resent.duplicate(true)
	var count := 0
	for run_id: Variant in rejected:
		var entry: Variant = rejected[run_id]
		if not run_id is String or tried.has(run_id) or not entry is Dictionary or not entry.get("row") is Dictionary: continue
		var row: Dictionary = entry.row
		var ship := String(row.get("ship", "orion"))
		if int(entry.get("http_status", 0)) != 400 or ship in OLD_SERVER_SHIPS or not ship in server_ships: continue
		if not _valid_row(row) or String(row.get("id", "")) != run_id or next.size() >= MAX_PENDING: continue
		next[run_id] = row.duplicate(true)
		held.erase(run_id)
		tried[run_id] = true
		count += 1
	if count == 0: return 0
	if not _write_queue(next, held, tried): return 0
	pending = next
	rejected = held
	resent = tried
	return count

func _write_queue(next_pending: Dictionary, next_rejected: Dictionary, next_resent: Dictionary) -> bool:
	return _write_json(outbox_path, {"version": 2, "pending": next_pending, "rejected": next_rejected, "resent": next_resent})

func replace_cache(rows: Array) -> bool:
	if rows.size() > MAX_CACHE: return false
	var clean: Array = []
	var ids := {}
	for row: Variant in rows:
		if not _valid_row(row) or ids.has(row.id): return false
		ids[row.id] = true
		clean.append(row.duplicate(true))
	if not _write_json(cache_path, {"version": 1, "rows": clean}): return false
	cached_rows = clean
	return true

func first_pending() -> Dictionary:
	if pending.is_empty(): return {}
	var keys := pending.keys()
	keys.sort()
	return pending[keys[0]]

func merged(_local_rows: Array) -> Array:
	var by_id := {}
	for value: Variant in cached_rows:
		if value is Dictionary: by_id[String(value.get("id", ""))] = value.duplicate(true)
	# Shared rankings must be the same server snapshot on every PC. Pending rows
	# remain durable in the outbox, but never masquerade as server-confirmed ranks.
	# Do not enrich old server reports with details available on only one PC.
	var rows: Array = by_id.values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("score", 0)) != int(b.get("score", 0)): return int(a.get("score", 0)) > int(b.get("score", 0))
		if float(a.get("time", 0.0)) != float(b.get("time", 0.0)): return float(a.get("time", 0.0)) < float(b.get("time", 0.0))
		if String(a.get("date", "")) != String(b.get("date", "")): return String(a.get("date", "")) < String(b.get("date", ""))
		return String(a.get("id", "")) < String(b.get("id", "")))
	return rows

static func upload_row(row: Dictionary) -> Dictionary:
	# The server stores the complete report, but never accepts arbitrary top-level
	# transport fields. JSON round-tripping also strips Resource/Object values.
	var text := JSON.stringify(row)
	var clean: Variant = preload("res://scripts/meta/score_store.gd")._restore(JSON.parse_string(text))
	return clean if clean is Dictionary else {}

static func _valid_row(value: Variant) -> bool:
	if not value is Dictionary: return false
	var row: Dictionary = value
	if row.has("report_groups") and not preload("res://scripts/meta/shared_run_report.gd").valid_groups(row.report_groups): return false
	if row.has("report_groups") and row.get("report_version") != 1: return false
	if not row.get("id") is String or String(row.id).is_empty() or String(row.id).length() > 100: return false
	if not row.get("name", "") is String or String(row.get("name", "")).strip_edges() == "": return false
	var score: Variant = row.get("score")
	if not (score is int or score is float) or not is_finite(float(score)) or float(score) != floorf(float(score)) or float(score) < 0 or float(score) > 1e15: return false
	if not row.get("date", "") is String: return false
	for key: String in ["level", "kills", "max_combo", "damage", "healed", "legendary", "mythic", "divine", "damage_taken", "shield_absorbed", "hits_taken", "phase_blocks", "combo_breaks", "xp_gained", "orbs_collected", "high_cards", "powers_collected", "chests_opened", "rush_kills"]:
		var number: Variant = row.get(key, 0)
		if not (number is int or number is float) or not is_finite(float(number)) or float(number) < 0 or float(number) > 1e15 or float(number) != floorf(float(number)): return false
	for key: String in ["mid_boss_time", "final_boss_time"]:
		var number: Variant = row.get(key)
		if number != null and (not (number is int or number is float) or not is_finite(float(number)) or float(number) < 0 or float(number) > 86400): return false
	if not row.get("ship", "orion") is String: return false
	if row.has("difficulty") and not String(row.difficulty) in ["easy", "normal", "hard", "nightmare", "impossible"]: return false
	for key: String in ["badges", "badge_orders"]:
		if row.has(key) and not row[key] is Dictionary: return false
		for number: Variant in row.get(key, {}).values():
			if not (number is int or number is float) or not is_finite(float(number)) or float(number) < 0 or float(number) > 1e15: return false
	for key: String in ["started_at", "ended_at"]:
		if row.has(key) and not row[key] is String: return false
	var elapsed: Variant = row.get("time", 0.0)
	return (elapsed is int or elapsed is float) and is_finite(float(elapsed)) and float(elapsed) >= 0.0 and float(elapsed) <= 86400

static func _valid_url(value: String) -> bool:
	var pattern := RegEx.new()
	pattern.compile("^https?://([a-zA-Z0-9.-]+|\\[::1\\])(:[0-9]{1,5})?(/[-a-zA-Z0-9_./]*)?$")
	var found := pattern.search(value)
	if found == null: return false
	var port := found.get_string(2)
	if port != "" and (int(port.substr(1)) < 1 or int(port.substr(1)) > 65535): return false
	return value.begins_with("https://") or found.get_string(1).to_lower() in ["localhost", "127.0.0.1", "[::1]"]

static func _sha256(text: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(text.to_utf8_buffer())
	return context.finish().hex_encode()

static func _read_json(path: String) -> Variant:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK: return null
	return preload("res://scripts/meta/score_store.gd")._restore(json.data)

static func _write_json(path: String, value: Variant) -> bool:
	var folder := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(folder) and DirAccess.make_dir_recursive_absolute(folder) != OK: return false
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(value, "  "))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok: DirAccess.remove_absolute(temp); return false
	var check: Variant = _read_json(temp)
	if check == null: DirAccess.remove_absolute(temp); return false
	var backup := path + ".bak"
	if FileAccess.file_exists(backup): DirAccess.remove_absolute(backup)
	var had_original := FileAccess.file_exists(path)
	if had_original and DirAccess.rename_absolute(path, backup) != OK:
		DirAccess.remove_absolute(temp)
		return false
	if DirAccess.rename_absolute(temp, path) != OK:
		if had_original: DirAccess.rename_absolute(backup, path)
		return false
	if had_original: DirAccess.remove_absolute(backup)
	return true
