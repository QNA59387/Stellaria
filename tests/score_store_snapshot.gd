extends SceneTree
## Godot side of tests/compare_arcade_store.py (P5-01). Works only inside the temporary
## directory named by STELLARIA_STORE_TEST_DIR; never touches user://.
const Store = preload("res://scripts/meta/score_store.gd")
var result := {}
func _initialize() -> void: call_deferred("snapshot")

func strip(rows: Array) -> Array:
	var out: Array = []
	for row: Dictionary in rows:
		var has_date: bool = row.get("date") is String
		var fields: Array = []
		for key: Variant in row:
			if String(key) == "date": continue
			var value: Variant = row[key]
			if value is Dictionary:
				var pairs: Array = []
				for k: Variant in value: pairs.append([String(k),value[k]])
				pairs.sort_custom(func(a: Array,b: Array) -> bool: return String(a[0]) < String(b[0]))
				value = pairs
			fields.append([String(key),value])
		fields.sort_custom(func(a: Array,b: Array) -> bool: return String(a[0]) < String(b[0]))
		out.append([fields,has_date])
	return out

func snapshot() -> void:
	var work := OS.get_environment("STELLARIA_STORE_TEST_DIR")
	if work == "" or not DirAccess.dir_exists_absolute(work):
		push_error("STELLARIA_STORE_TEST_DIR is not set"); quit(1); return
	var samples := DirAccess.open(work.path_join("samples"))
	for file: String in samples.get_files():
		var store := Store.new(work.path_join("samples").path_join(file))
		var rows := store.load_rows()
		var brief: Array = []
		for row: Dictionary in rows: brief.append([row.name,row.score,row.time,row.level])
		result["sample_"+file.get_basename()] = [rows.size(),store.warning != "",brief]
	var saves: Array = JSON.parse_string(FileAccess.get_file_as_string(work.path_join("saves.json")))
	var store := Store.new(work.path_join("gd").path_join("scores.json"))
	var counts: Array = []
	for entry: Array in saves:
		# storage.py accepts a bare integer in place of the details and stores it as the level.
		var meta: Dictionary = entry[4] if entry[4] is Dictionary else {"level":int(entry[4])}
		var normalized: Dictionary = Store._restore(meta)
		counts.append(store.save(String(entry[0]),int(entry[1]),float(entry[2]),String(entry[3]),normalized).rows.size())
	result.save_counts = counts
	result.saved_rows = strip(store.load_rows())
	result.no_temp_left = [FileAccess.file_exists(store.temp_path())]
	var corrupt_dir := work.path_join("gd_corrupt")
	DirAccess.make_dir_recursive_absolute(corrupt_dir)
	var corrupt_path := corrupt_dir.path_join("scores.json")
	var file := FileAccess.open(corrupt_path,FileAccess.WRITE); file.store_string("{ broken"); file.close()
	var broken := Store.new(corrupt_path)
	var saved: Dictionary = broken.save("44444 Park",10,5.0,"run-c",{"level":2})
	var backups: Array = []
	for name: String in DirAccess.open(corrupt_dir).get_files():
		if name.begins_with("scores-corrupt-"): backups.append(name)
	result.save_over_corrupt = [saved.rows.size(),backups.size(),FileAccess.get_file_as_string(corrupt_dir.path_join(backups[0])) if not backups.is_empty() else "",Store.new(corrupt_path).load_rows().size()]
	result.godot_reads_python_file = strip(Store.new(work.path_join("py").path_join("scores.json")).load_rows())
	print("SCORE_STORE_SNAPSHOT:"+JSON.stringify(result))
	quit()
