extends RefCounted
## Local score records. Port of reference/arcade/storage.py (Scores) plus the local
## half of shared_scores.admin_update. The shared (online) leaderboard is P5-03.
##
## The file is a JSON list of rows: id, name, score, time, date and the run details
## from Badges.record_meta. The default path lives under Godot's user:// directory
## of this project; it never reads or writes the Arcade game's own scores.json.
const DEFAULT_PATH := "user://scores.json"
const NAME_LIMIT := 24
const FALLBACK_NAME := "PLAYER"
const CORRUPT_WARNING := "랭킹 파일 손상: 원본 보존 후 새 기록을 저장합니다."
# JSON has one number type; these stay fractional, every other whole number is an integer again.
const FLOAT_KEYS := ["time", "mid_boss_time", "final_boss_time"]

var path: String
var warning := ""
var last_error := ""

func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path

func temp_path() -> String:
	return path.get_basename() + ".tmp"

func load_rows() -> Array:
	# storage.py load(): a missing file is an empty ranking; a damaged one is kept on
	# disk, reported through `warning`, and treated as empty.
	warning = ""
	if not FileAccess.file_exists(path):
		# An interrupted replace can leave only the finished temp file; adopt it.
		if FileAccess.file_exists(temp_path()) and not _read_valid(temp_path()).is_empty() and DirAccess.rename_absolute(temp_path(), path) == OK:
			return load_rows()
		return []
	var text := FileAccess.get_file_as_string(path)
	var rows: Variant = _parse(text)
	if rows == null:
		warning = CORRUPT_WARNING
		return []
	return rows

func save(player_name: String, score: int, elapsed: float, run_id: String, meta: Dictionary = {}) -> Dictionary:
	# storage.py save(). Returns {"ok", "rows", "error"}; on failure the file on disk is untouched.
	last_error = ""
	var rows := load_rows()
	for row: Dictionary in rows:
		if _has_id(row, run_id): return {"ok": true, "rows": rows, "error": ""}
	if warning != "" and FileAccess.file_exists(path):
		var backup := path.get_base_dir().path_join("scores-corrupt-%s.json" % _stamp())
		if not _copy(path, backup): return _fail(rows, "손상된 랭킹 파일을 보존하지 못했습니다.")
	var trimmed := player_name.strip_edges().left(NAME_LIMIT)
	var row := {"id": run_id, "name": trimmed if trimmed != "" else FALLBACK_NAME, "score": int(score),
		"time": snappedf(elapsed, 0.001), "date": Time.get_datetime_string_from_system(false)}
	row.merge(meta)
	rows.append(row)
	_sort(rows)
	if not _write(rows): return _fail(load_rows(), last_error)
	warning = ""
	return {"ok": true, "rows": rows, "error": ""}

func admin_rename(run_id: String, new_name: String) -> Dictionary:
	# shared_scores.admin_update(row, name): the name is trimmed to 24 characters and may not be empty.
	var trimmed := new_name.strip_edges().left(NAME_LIMIT)
	if trimmed == "": return _fail(load_rows(), "이름을 입력해주세요.")
	return _admin(run_id, trimmed, false)

func admin_delete(run_id: String) -> Dictionary:
	return _admin(run_id, "", true)

func _admin(run_id: String, new_name: String, delete: bool) -> Dictionary:
	last_error = ""
	var rows := load_rows()
	if warning != "": return _fail(rows, warning)
	var found := false
	for row: Dictionary in rows.duplicate():
		if not _has_id(row, run_id): continue
		found = true
		if delete: rows.erase(row)
		else: row["name"] = new_name
	if not found: return _fail(rows, "기록을 찾을 수 없습니다.")
	if not _write(rows): return _fail(load_rows(), last_error)
	return {"ok": true, "rows": rows, "error": ""}

func _fail(rows: Array, message: String) -> Dictionary:
	last_error = message
	return {"ok": false, "rows": rows, "error": message}

static func _has_id(row: Dictionary, run_id: String) -> bool:
	# A row without an id (hand-edited or foreign file) never matches, not even an empty run id.
	return run_id != "" and row.get("id") is String and row.id == run_id

static func _sort(rows: Array) -> void:
	# Python's sort is stable: records tied on score, time and date keep the order they had.
	var keyed: Array = []
	for i in rows.size():
		var row: Dictionary = rows[i]
		keyed.append([[-int(row.score), float(row.time), String(row.get("date", "")), i], row])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in keyed.size(): rows[i] = keyed[i][1]

func _write(rows: Array) -> bool:
	# Write the whole list to a temp file, read it back, then replace the real file.
	# A failure at any step leaves the previous file as it was.
	var dir := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		last_error = "저장 실패: 폴더를 만들 수 없습니다."
		return false
	var file := FileAccess.open(temp_path(), FileAccess.WRITE)
	if file == null:
		last_error = "저장 실패: 폴더 쓰기 권한 확인 후 Enter로 재시도"
		return false
	file.store_string(JSON.stringify(rows, "  "))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK or _read_valid(temp_path()).size() != rows.size():
		DirAccess.remove_absolute(temp_path())
		last_error = "저장 실패: 폴더 쓰기 권한 확인 후 Enter로 재시도"
		return false
	if DirAccess.rename_absolute(temp_path(), path) != OK:
		# Drop the unused temp file, unless it is now the only copy (load_rows adopts it).
		if FileAccess.file_exists(path): DirAccess.remove_absolute(temp_path())
		last_error = "저장 실패: 폴더 쓰기 권한 확인 후 Enter로 재시도"
		return false
	return true

func _read_valid(file_path: String) -> Array:
	if not FileAccess.file_exists(file_path): return []
	var rows: Variant = _parse(FileAccess.get_file_as_string(file_path))
	return rows if rows != null else []

static func _parse(text: String) -> Variant:
	# Returns the validated, sorted rows, or null when the text is not a usable ranking.
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Array: return null
	var rows: Array = []
	for item: Variant in json.data:
		if not item is Dictionary or not item.get("name") is String: return null
		# id and date may be missing but never another type: the screens compare them as text
		# (the source fails its date sort on such a file and takes the same damaged-file path).
		if not item.get("id", "") is String or not item.get("date", "") is String: return null
		var row: Dictionary = _restore(item)
		if not row.get("score") is int or row.score < 0: return null
		var time: Variant = row.get("time")
		if not (time is int or time is float) or not is_finite(float(time)) or float(time) < 0: return null
		var level: Variant = row.get("level", 0)
		if not level is int or level < 0: return null
		row["level"] = level
		rows.append(row)
	_sort(rows)
	return rows

static func _restore(value: Variant, key: String = "") -> Variant:
	# Godot parses every JSON number as a float; give whole numbers their integer type back.
	if value is Dictionary:
		var out := {}
		for k: Variant in value: out[k] = _restore(value[k], String(k))
		return out
	if value is Array:
		var out: Array = []
		for v: Variant in value: out.append(_restore(v, key))
		return out
	if value is float and key not in FLOAT_KEYS and is_finite(value) and value == floorf(value) and absf(value) < 9.0e15: return int(value)
	return value

static func _copy(from: String, to: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(from)
	if FileAccess.get_open_error() != OK: return false
	var file := FileAccess.open(to, FileAccess.WRITE)
	if file == null: return false
	file.store_buffer(bytes)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok

static func _stamp() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%04d%02d%02d-%02d%02d%02d-%06d" % [now.year, now.month, now.day, now.hour, now.minute, now.second, Time.get_ticks_usec() % 1000000]
