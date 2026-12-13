extends SceneTree
## P8-02 save v2 (MASTER_PLAN_V2 A2): the profile envelope, its hash, the three backups, a save cut off halfway, the revision, and
## the move of guide_seen / unlocked_difficulties / ship out of settings.json (fixture tests/fixtures/settings_v1.json). Runs on
## temp files under user://save_v2_test only.

const ProfileStore = preload("res://scripts/meta/profile_store.gd")
const WORK := "user://save_v2_test"
const FIXTURE := "res://tests/fixtures/settings_v1.json"

var checks := 0
var failures := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(WORK)
	_store_rules()
	_backups_and_recovery()
	_cut_off_saves()
	await process_frame
	_migration_through_app()
	_cleanup()
	print("SAVE_V2 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _path(name: String) -> String:
	return WORK.path_join(name)

static func _same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a, "", true, true) == JSON.stringify(b, "", true, true)

func _store_rules() -> void:
	var path := _path("rules.json")
	ProfileStore.remove_all(path)
	var data := {"guide_seen": true, "unlocked_difficulties": ["easy", "normal", "hard"], "ship": "titan", "coins": 12, "rate": 0.1 + 0.2,
		"nested": {"b": [1, 2.5, "x"], "a": false}}
	check(ProfileStore.save_to(path, data, 1, "dev-a"), "a first save writes the profile")
	var raw: Variant = ProfileStore.read_envelope(path)
	check(raw is Dictionary and int(raw.schema) == 2 and int(raw.revision) == 1 and String(raw.device_id) == "dev-a", "the envelope: schema 2, revision 1, device id")
	check(raw is Dictionary and int(raw.get("updated_at", 0)) > 1700000000, "the envelope has the time of the save")
	check(raw is Dictionary and String(raw.sha256).length() == 64, "and a sha256 of the data")
	var found := ProfileStore.load_from(path)
	check(bool(found.ok) and found.source == "main", "it loads from the profile itself")
	check(bool(found.ok) and _same(found.data, ProfileStore.normalized(data)), "round trip: the same data comes back")
	check(bool(found.ok) and float(found.data.rate) == 0.1 + 0.2, "floats keep full precision")
	check(not FileAccess.file_exists(path + ".tmp"), "no temp file is left")
	check(not FileAccess.file_exists(ProfileStore.backup_path(path, 1)), "the first save has nothing to back up")
	check(ProfileStore.digest({"a": 1, "b": 2}) == ProfileStore.digest({"b": 2.0, "a": 1.0}), "the hash ignores key order and int / float")
	# The revision goes up with each save; the device id stays.
	for revision in range(2, 6): ProfileStore.save_to(path, data.merged({"coins": revision}, true), revision, "dev-a")
	found = ProfileStore.load_from(path)
	check(int(found.revision) == 5 and int(found.data.coins) == 5, "the newest save is read (revision 5)")
	var kept: Array = []
	for k in range(1, ProfileStore.BACKUPS + 1):
		var backup: Variant = ProfileStore.read_envelope(ProfileStore.backup_path(path, k))
		kept.append(int(backup.revision) if ProfileStore.valid(backup) else -1)
	check(kept == [4, 3, 2], "three backups rotate: revisions 4, 3, 2 (got %s)" % [kept])
	check(not FileAccess.file_exists(ProfileStore.backup_path(path, 4)), "never a fourth")
	ProfileStore.remove_all(path)

func _backups_and_recovery() -> void:
	var path := _path("recover.json")
	ProfileStore.remove_all(path)
	for revision in range(1, 5): ProfileStore.save_to(path, {"ship": "ship-%d" % revision}, revision, "dev-b")
	# A hand edit (the data changed, the hash not): the newest good backup is taken.
	var env: Dictionary = ProfileStore.read_envelope(path)
	env.data.ship = "cheat"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(env, "  "))
	file.close()
	check(not ProfileStore.valid(ProfileStore.read_envelope(path)), "an edited profile fails its hash")
	var found := ProfileStore.load_from(path)
	check(bool(found.ok) and found.source == "backup 1" and found.data.ship == "ship-3" and int(found.revision) == 3, "the hash broke -> backup 1 (revision 3) is read")
	# A save over a damaged profile does not push a good backup out.
	check(ProfileStore.save_to(path, found.data, int(found.revision) + 1, "dev-b"), "saving the recovered data works")
	var first: Variant = ProfileStore.read_envelope(ProfileStore.backup_path(path, 1))
	check(ProfileStore.valid(first) and int(first.revision) == 3, "the damaged file was not kept as a backup")
	# Cut-off JSON and a missing schema both fall through to the backups; with every file bad there is nothing to load.
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{\"schema\": 2, \"revision\": 9, \"da")
	file.close()
	check(ProfileStore.load_from(path).source == "backup 1", "a cut-off profile -> backup 1")
	for k in range(1, ProfileStore.BACKUPS + 1):
		file = FileAccess.open(ProfileStore.backup_path(path, k), FileAccess.WRITE)
		file.store_string(JSON.stringify({"revision": 1, "data": {}}))
		file.close()
	check(not bool(ProfileStore.load_from(path).ok), "nothing good on disk -> nothing loaded (no crash)")
	check(not bool(ProfileStore.load_from(_path("missing.json")).ok), "no file at all -> nothing loaded")
	ProfileStore.remove_all(path)

func _cut_off_saves() -> void:
	var path := _path("cut.json")
	ProfileStore.remove_all(path)
	ProfileStore.save_to(path, {"ship": "a"}, 1, "dev-c")
	ProfileStore.save_to(path, {"ship": "b"}, 2, "dev-c")
	# The power goes halfway through writing the temp file.
	check(not ProfileStore.save_to(path, {"ship": "c"}, 3, "dev-c", "temp"), "a save cut off in the temp file reports failure")
	var found := ProfileStore.load_from(path)
	check(found.source == "main" and found.data.ship == "b" and int(found.revision) == 2, "the profile is still the last good one")
	# The power goes after the backups moved, before the rename.
	check(not ProfileStore.save_to(path, {"ship": "c"}, 3, "dev-c", "rotate"), "a save cut off before the rename reports failure")
	found = ProfileStore.load_from(path)
	check(found.source == "main" and found.data.ship == "b", "the profile is still the last good one")
	# The next save goes through over the left-over temp file.
	check(ProfileStore.save_to(path, {"ship": "c"}, 3, "dev-c"), "the next save works")
	found = ProfileStore.load_from(path)
	check(found.data.ship == "c" and int(found.revision) == 3 and not FileAccess.file_exists(path + ".tmp"), "and is read, with no temp file left")
	ProfileStore.remove_all(path)

func _migration_through_app() -> void:
	var app: Node = root.get_node("App")
	var saved := {"settings": app.settings_path, "profile": app.profile_path, "ship": app.selected_ship,
		"unlocked": app.unlocked_difficulties.duplicate(), "guide": app.guide_seen, "difficulty": app.difficulty}
	var settings := _path("settings.json")
	var profile := _path("profile.json")
	ProfileStore.remove_all(profile)
	var fixture_text := FileAccess.get_file_as_string(FIXTURE)
	var file := FileAccess.open(settings, FileAccess.WRITE)
	file.store_string(fixture_text)
	file.close()
	app.settings_path = settings
	app.profile_path = profile
	app.load_settings()
	check(app.selected_ship == "titan" and app.guide_seen and "hard" in app.unlocked_difficulties, "the v1 keys come over from settings.json")
	check(app.difficulty == "hard", "the chosen difficulty (a device setting) is still read from settings.json")
	var env: Variant = ProfileStore.read_envelope(profile)
	check(ProfileStore.valid(env), "a valid profile.json is written at once")
	check(ProfileStore.valid(env) and int(env.revision) == 1 and env.data.get("migrated_from") == "settings.json", "revision 1, marked as migrated")
	check(ProfileStore.valid(env) and env.data.ship == "titan" and env.data.guide_seen == true, "with the ship and the guide flag")
	check(FileAccess.get_file_as_string(settings) == fixture_text, "settings.json is left untouched (the old keys stay for a version)")
	check(app.remember_ship("swift") and app.selected_ship == "swift", "a new ship choice")
	check(FileAccess.get_file_as_string(settings) == fixture_text, "goes to the profile, not settings.json")
	check(app.unlock_difficulty("impossible") and app.profile_revision == 3, "each change is a new revision (now 3)")
	app.selected_ship = "orion"
	app.unlocked_difficulties = ["easy", "normal"]
	app.load_settings()
	check(app.selected_ship == "swift" and "impossible" in app.unlocked_difficulties, "on the next start the profile wins over settings.json")
	check(app.profile_source == "main", "read from the profile itself")
	# A damaged profile: the app takes the backup and writes it back as the profile with the next revision.
	var broken := FileAccess.open(profile, FileAccess.WRITE)
	broken.store_string("{ not json")
	broken.close()
	app.load_settings()
	check(app.profile_source == "backup 1" and app.selected_ship == "swift" and "impossible" not in app.unlocked_difficulties, "a broken profile -> the backup before the last change")
	var again: Variant = ProfileStore.read_envelope(profile)
	check(ProfileStore.valid(again) and int(again.revision) == 3, "written back as the profile, revision 3 (the backup's 2, plus 1)")
	# An unknown ship or difficulty in the profile is checked as before.
	ProfileStore.save_to(profile, {"ship": "not-a-ship", "unlocked_difficulties": ["hard", "nightmare"], "guide_seen": "yes"}, 9, "dev-d")
	app.load_settings()
	check(app.selected_ship == "orion" and app.unlocked_difficulties == ["easy", "normal", "hard"], "an unknown ship or difficulty is dropped")
	ProfileStore.remove_all(profile)
	DirAccess.remove_absolute(settings)
	# Headless runs with no profile path keep the profile in memory only.
	app.settings_path = ""
	app.profile_path = ""
	app.load_settings()
	check(app.remember_ship("piercer") and not FileAccess.file_exists(profile), "no path: nothing is written")
	app.selected_ship = saved.ship
	app.unlocked_difficulties = saved.unlocked
	app.guide_seen = saved.guide
	app.difficulty = saved.difficulty
	app.remember_ship(saved.ship)
	app.settings_path = saved.settings
	app.profile_path = saved.profile

func _cleanup() -> void:
	for name: String in ["rules.json", "recover.json", "cut.json", "profile.json"]: ProfileStore.remove_all(_path(name))
	if FileAccess.file_exists(_path("settings.json")): DirAccess.remove_absolute(_path("settings.json"))
	DirAccess.remove_absolute(WORK)
