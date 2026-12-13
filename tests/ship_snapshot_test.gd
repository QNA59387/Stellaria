extends SceneTree
## P3-01 (MASTER_PLAN_V2): moving the six original ships into scripts/ships modules changes nothing. Every ship's
## selection-screen numbers, ultimate text, starting upgrades, perk pairs, excluded cards and seeded autopilot runs must
## match tests/fixtures/ship_snapshot_p3_01.json, taken before the move (tests/ship_snapshot.gd).
##
## godot --headless --audio-driver Dummy --path . --script res://tests/ship_snapshot_test.gd [-- write] [-- ships=a,b]
## `write` rewrites the fixture from the current game: only for a change that is meant to move the numbers.

const Snapshot = preload("res://tests/ship_snapshot.gd")
const FIXTURE := "res://tests/fixtures/ship_snapshot_p3_01.json"

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("main")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)

func main() -> void:
	var write := false
	var ships := []
	for arg: String in OS.get_cmdline_user_args():
		if arg == "write": write = true
		elif arg.begins_with("ships="): ships = Array(arg.substr(6).split(",", false))
	var catalog: Dictionary = root.get_node("App").source_catalog
	var now: Dictionary = Snapshot.take(catalog, ships)
	if write:
		if not ships.is_empty():
			print("SHIP_SNAPSHOT write needs every ship")
			quit(1)
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FIXTURE).get_base_dir())
		var file := FileAccess.open(FIXTURE, FileAccess.WRITE)
		file.store_string(JSON.stringify(now, "  ", true, true) + "\n")
		file.close()
		print("SHIP_SNAPSHOT wrote %d entries" % now.size())
		quit(0)
		return
	var raw := FileAccess.get_file_as_string(FIXTURE)
	check(raw != "", "fixture exists")
	var saved: Variant = JSON.parse_string(raw)
	check(saved is Dictionary, "fixture parses")
	if not saved is Dictionary:
		print("SHIP_SNAPSHOT checks=%d failures=%d" % [checks, failures])
		quit(1)
		return
	if ships.is_empty(): check(Array(saved.keys()).size() == now.size(), "same entries (%d saved, %d now)" % [saved.size(), now.size()])
	for key: String in now.keys():
		# Compare through the JSON text both ways, so int/float and key order cannot differ.
		var a := Snapshot.text(JSON.parse_string(Snapshot.text(now[key])))
		var b := Snapshot.text(saved.get(key))
		check(a == b, "%s unchanged" % key)
		if a != b: _show_diff(key, JSON.parse_string(a), JSON.parse_string(b))
	print("SHIP_SNAPSHOT checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _show_diff(key: String, now: Variant, saved: Variant) -> void:
	if now is Dictionary and saved is Dictionary:
		for k: String in now.keys():
			if Snapshot.text(now[k]) != Snapshot.text(saved.get(k)):
				print("  %s.%s now=%s saved=%s" % [key, k, Snapshot.text(now[k]).left(300), Snapshot.text(saved.get(k)).left(300)])
	else:
		print("  now=%s saved=%s" % [Snapshot.text(now).left(300), Snapshot.text(saved).left(300)])
