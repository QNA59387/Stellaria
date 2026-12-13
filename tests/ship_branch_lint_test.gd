extends SceneTree
## P3-01 (MASTER_PLAN_V2): every ship's own rules live in its module under scripts/ships/, so no code outside that folder may ask
## which ship flies. This scans every scripts/**/*.gd outside scripts/ships/ and fails on:
##   - `ship_id` compared (== / !=) with a non-empty string literal (comparing with "" -- "no ship" -- is fine);
##   - any == / != against a ship id literal (Ships.ids());
##   - an `in [...]` list that holds a ship id literal;
##   - a `match` on `ship_id`, or on a local variable that was set from an expression with `ship_id` in the same function.
## Data keyed by ship id (stat tables, art and shot-style tables, perk tables, `match style:` in ship_shots.gd, `match id:` over an
## art design in ship_art.gd) is not a comparison of the flying ship and is not flagged. Comments and string contents are ignored.
## The allowlist is empty and must stay empty: a new ship rule goes into the ship's module (a hook or its KIT table).

const Ships = preload("res://scripts/core/ships.gd")
const ALLOWLIST: Array[String] = [] # "path:line" entries; the plan requires it to stay empty

var checks := 0
var failures := 0

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)

func _init() -> void:
	var ids: Array = Ships.ids()
	check(ids.size() >= 14, "the ship list is read (%d ships)" % ids.size())
	check(ALLOWLIST.is_empty(), "the allowlist is empty")
	var files: Array[String] = []
	_collect("res://scripts", files)
	check(files.size() > 50, "the scripts are found (%d files)" % files.size())
	var found: Array[String] = []
	for path: String in files:
		found.append_array(_scan(path, ids))
	for hit: String in found: print("  ", hit)
	check(found.is_empty(), "no ship-id branch outside scripts/ships (%d found)" % found.size())
	_self_test(ids)
	print("SHIP_BRANCH_LINT checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _collect(dir_path: String, out: Array[String]) -> void:
	if dir_path == "res://scripts/ships": return
	var dir := DirAccess.open(dir_path)
	if dir == null: return
	for sub: String in dir.get_directories(): _collect(dir_path.path_join(sub), out)
	for file: String in dir.get_files():
		if file.ends_with(".gd"): out.append(dir_path.path_join(file))

func _scan(path: String, ids: Array) -> Array[String]:
	return scan_text(path, FileAccess.get_file_as_string(path), ids)

## The rules over one file's text; returns "path:line: what" for each hit.
func scan_text(path: String, text: String, ids: Array) -> Array[String]:
	var hits: Array[String] = []
	var id_alt := "|".join(ids)
	var cmp_ship_id := RegEx.create_from_string("\\bship_id\\b[^\\n]*?(==|!=)\\s*\"[^\"]+\"|\"[^\"]+\"\\s*(==|!=)\\s*[^\\n]*?\\bship_id\\b")
	var cmp_literal := RegEx.create_from_string("(==|!=)\\s*\"(%s)\"|\"(%s)\"\\s*(==|!=)" % [id_alt, id_alt])
	var in_list := RegEx.create_from_string("\\bin\\s*\\[[^\\]]*\"(%s)\"" % id_alt)
	var match_line := RegEx.create_from_string("^\\s*match\\s+(.+?)\\s*:\\s*$")
	var assign := RegEx.create_from_string("^\\s*var\\s+(\\w+)[^=]*=(.*)$")
	var from_ship: Dictionary = {} # local names set from ship_id in the current function
	var number := 0
	for raw: String in text.split("\n"):
		number += 1
		var code := _code(raw)
		if code.strip_edges().begins_with("func ") or code.strip_edges().begins_with("static func "): from_ship.clear()
		var where := "%s:%d" % [path.trim_prefix("res://"), number]
		if ALLOWLIST.has(where): continue
		var set_from := assign.search(code)
		if set_from != null and _mentions_ship_id(set_from.get_string(2)): from_ship[set_from.get_string(1)] = true
		if cmp_ship_id.search(_literals_kept(raw)) != null and _code_has(code, "ship_id"): hits.append(where + ": ship_id compared with a ship")
		elif cmp_literal.search(_literals_kept(raw)) != null: hits.append(where + ": compared with a ship id")
		if in_list.search(_literals_kept(raw)) != null: hits.append(where + ": ship id in an `in` list")
		var matched := match_line.search(code)
		if matched != null:
			var subject := matched.get_string(1)
			if _mentions_ship_id(subject) or from_ship.has(subject.strip_edges()): hits.append(where + ": match on the ship id")
	return hits

static func _mentions_ship_id(expression: String) -> bool:
	return RegEx.create_from_string("\\bship_id\\b").search(expression) != null

static func _code_has(code: String, word: String) -> bool:
	return RegEx.create_from_string("\\b%s\\b" % word).search(code) != null

## The line without its comment and with every string literal emptied ("..." -> ""), for the name tests.
static func _code(raw: String) -> String:
	var out := ""
	var in_string := false
	var k := 0
	while k < raw.length():
		var c := raw[k]
		if in_string:
			if c == "\\": k += 1
			elif c == "\"":
				in_string = false
				out += c
		elif c == "\"":
			in_string = true
			out += c
		elif c == "#": break
		else: out += c
		k += 1
	return out

## The line without its comment but with its string literals kept, for the literal tests.
static func _literals_kept(raw: String) -> String:
	var in_string := false
	var k := 0
	while k < raw.length():
		var c := raw[k]
		if in_string:
			if c == "\\": k += 1
			elif c == "\"": in_string = false
		elif c == "\"": in_string = true
		elif c == "#": return raw.substr(0, k)
		k += 1
	return raw

## The rules catch what they should and leave the rest (so an empty result means something).
func _self_test(ids: Array) -> void:
	var cases := {
		"if String(s.ship_id) == \"flare\": pass": true,
		"if s.ship_id != \"titan\": return": true,
		"if \"orion\" == id: pass": true,
		"var on := ship in [\"swift\", \"lumen\"]": true,
		"\tmatch String(s.ship_id):": true,
		"func f() -> void:\n\tvar id: String = state.ship_id\n\tmatch id:": true,
		"if String(s.ship_id) == \"\": return": false,
		"var col: Color = COLOURS.get(String(state.ship_id), Color.WHITE)": false,
		"# if ship_id == \"flare\": an old note": false,
		"var text := \"ship_id == \\\"flare\\\" in a string\"": false,
		"\tmatch style:": false,
		"func f() -> void:\n\tvar id: String = state.ship_id\nfunc g(id: String) -> void:\n\tmatch id:": false,
	}
	for sample: String in cases:
		var hit := not scan_text("res://sample.gd", sample, ids).is_empty()
		check(hit == bool(cases[sample]), "self-test %s: %s" % ["caught" if cases[sample] else "left alone", sample.replace("\n", " / ")])
