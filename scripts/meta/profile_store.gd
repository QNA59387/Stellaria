extends RefCounted
## Save v2 (MASTER_PLAN_V2 A2 / P8-02, 2026-12-13): the player's progress in user://profile.json, apart from the device settings in
## settings.json. The file is an envelope {schema, revision, updated_at, device_id, data, sha256}:
##   - `data` is the progress itself (P8-02 moves guide_seen, unlocked_difficulties and ship into it; the meta phase adds coins,
##     levels and the rest); `sha256` is the hash of `data` written as sorted JSON, so a damaged or hand-edited file is noticed.
##   - `revision` goes up by one on every save (the cloud save compares it, A3); `device_id` is made once and kept.
## A save writes a temp file, reads it back, keeps the last three good files as .bak1 / .bak2 / .bak3 and only then renames the temp
## file over the profile, so a save cut off at any point leaves a good profile or a good backup. A load takes the profile, else the
## newest backup whose hash holds. With nothing good on disk the progress comes from settings.json's old keys (the migration chain:
## settings.json = v1). This module only reads and writes files: App decides when, and RunState never touches the profile.

const SCHEMA := 2
const BACKUPS := 3
## The progress keys that lived in settings.json before save v2. App reads them from there only when no profile exists (for one
## version; settings.json keeps them untouched until a later version drops them).
const V1_KEYS := ["guide_seen", "unlocked_difficulties", "ship"]

## `value` as it will read back from the file (JSON has no integers: whole numbers come back as floats), so the hash taken before
## the write matches the one taken after the read.
static func normalized(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value, "", true, true))

## The hash of `data`: sorted keys, full float precision.
static func digest(data: Dictionary) -> String:
	return JSON.stringify(normalized(data), "", true, true).sha256_text()

static func new_device_id() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()

static func envelope(data: Dictionary, revision: int, device_id: String, updated_at: int = -1) -> Dictionary:
	var clean: Dictionary = normalized(data)
	return {"schema": SCHEMA, "revision": revision, "updated_at": updated_at if updated_at >= 0 else int(Time.get_unix_time_from_system()),
		"device_id": device_id, "data": clean, "sha256": digest(clean)}

## Whether a parsed envelope is a save v2 whose hash holds.
static func valid(found: Variant) -> bool:
	if found is not Dictionary: return false
	var env: Dictionary = found
	if int(env.get("schema", 0)) != SCHEMA or env.get("data") is not Dictionary: return false
	if not (env.get("sha256") is String) or not (env.get("device_id") is String): return false
	if not (env.get("revision") is float or env.get("revision") is int): return false
	return String(env.sha256) == digest(env.data)

static func read_envelope(path: String) -> Variant:
	if path == "" or not FileAccess.file_exists(path): return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK: return null
	return json.data

static func backup_path(path: String, k: int) -> String:
	return "%s.bak%d" % [path, k]

## The profile at `path`, else its newest good backup: {ok, data, revision, device_id, updated_at, source ("main", "backup 1" ...)};
## {ok: false} when nothing on disk holds.
static func load_from(path: String) -> Dictionary:
	var candidates: Array = [[path, "main"]]
	for k in range(1, BACKUPS + 1): candidates.append([backup_path(path, k), "backup %d" % k])
	for candidate: Array in candidates:
		var found: Variant = read_envelope(candidate[0])
		if not valid(found): continue
		return {"ok": true, "data": found.data, "revision": int(found.revision), "device_id": String(found.device_id),
			"updated_at": int(found.get("updated_at", 0)), "source": candidate[1]}
	return {"ok": false}

## The progress from a v1 settings.json (its V1_KEYS as they were; App checks the values as it always did).
static func from_settings(settings: Dictionary) -> Dictionary:
	var data := {}
	for key: String in V1_KEYS:
		if settings.has(key): data[key] = settings[key]
	data["migrated_from"] = "settings.json"
	return data

## Writes `data` as revision `revision`. False when the file could not be written (the old profile and backups stay as they were).
## `crash_at` is for tests only: "temp" stops halfway through the temp file, "rotate" after the backups moved, as a power cut would.
static func save_to(path: String, data: Dictionary, revision: int, device_id: String, crash_at: String = "") -> bool:
	if path == "": return false
	var text := JSON.stringify(envelope(data, revision, device_id), "  ", true, true)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return false
	if crash_at == "temp":
		file.store_string(text.substr(0, text.length() / 2))
		file.close()
		return false
	file.store_string(text)
	file.close()
	if not valid(read_envelope(temp)): # a short or failed write: keep what is there
		DirAccess.remove_absolute(temp)
		return false
	var folder := DirAccess.open(path.get_base_dir())
	if folder == null:
		DirAccess.remove_absolute(temp)
		return false
	# The good profile becomes .bak1 (the older ones move down, the oldest goes); a damaged one is not kept over a good backup.
	if valid(read_envelope(path)):
		if FileAccess.file_exists(backup_path(path, BACKUPS)): DirAccess.remove_absolute(backup_path(path, BACKUPS))
		for k in range(BACKUPS - 1, 0, -1):
			if FileAccess.file_exists(backup_path(path, k)): folder.rename(backup_path(path, k), backup_path(path, k + 1))
		folder.copy(path, backup_path(path, 1))
	if crash_at == "rotate": return false
	if folder.rename(temp, path) != OK:
		DirAccess.remove_absolute(temp)
		return false
	return true

## Removes the profile, its backups and a left-over temp file (tests).
static func remove_all(path: String) -> void:
	for file: String in [path, path + ".tmp"] + range(1, BACKUPS + 1).map(func(k: int) -> String: return backup_path(path, k)):
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
