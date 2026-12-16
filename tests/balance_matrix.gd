extends SceneTree
## Balance matrix (MASTER_PLAN_V2 P7-01): every ship x difficulty x seed flown by scripts/sim/autopilot.gd, headless,
## one worker process per ship+difficulty, `jobs` at a time. Writes validation/balance/<stamp>/ :
##   runs/<ship>_<difficulty>.json (every run), summary.json (averages, power ratios) and table.md (the tables).
##
## godot --headless --audio-driver Dummy --path . --script res://tests/balance_matrix.gd -- \
##     seeds=4 seconds=720 jobs=4 ships=all difficulties=all out=validation/balance/<stamp>
## ships / difficulties take comma lists (ships=orion,flare). Exit code 1 when a worker gave no result or a draw stuck.
## su= picks the start upgrades (2026-12-15): "none" (default, the plain ship), "all" (none + every slot 1..5 of each ship)
## or a comma list of slots (su=0,1,3; 0 = none). Each slot runs as its own job, runs/<ship>_<difficulty>_su<slot>.json
## (slot 0 keeps the old name runs/<ship>_<difficulty>.json). The summary and power ratios use slot 0 only; the start upgrade
## tables come from tools/balance_report.py. mech=0 turns the ship-button use of the autopilot off (the 2026-12-13 bot).
## resume=1 skips the jobs whose run file is already there (a matrix stopped halfway picks up where it was).
## tweak=<ship>:<damage|hp>:<factor>[,...] multiplies a ship's damage or max HP for a what-if run (game data unchanged).
##
## Power (P7-03, written in docs/ai/BALANCE_MATRIX.md): per difficulty
##   power = 0.35 * survival / mean_survival + 0.30 * dps / mean_dps + 0.20 * (final_kill + 0.1) / (mean_final_kill + 0.1)
##         + 0.15 * score / mean_score
## where the means are over the ships that are not gem ships; the ship's power ratio is the average over the
## difficulties that were run. Gem ships (spectre, phantom, graviton) aim at 1.05-1.10, the rest at 0.95-1.05.

const Autopilot = preload("res://scripts/sim/autopilot.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")

const GEM_SHIPS := ["spectre", "phantom", "graviton", "chronos"]
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const WEIGHTS := {"survival": 0.35, "dps": 0.30, "final": 0.20, "score": 0.15}
const FINAL_SMOOTH := 0.1
const POLL_MS := 200

var options := {}

func _initialize() -> void: call_deferred("main")

func _parse() -> void:
	options = {"seeds": "4", "seconds": "720", "jobs": "4", "ships": "all", "difficulties": "all", "out": "", "worker": "0", "policy": "value", "su": "none", "mech": "1", "seed_base": "1", "tweak": "", "resume": "0"}
	for arg: String in OS.get_cmdline_user_args():
		var at := arg.find("=")
		if at > 0: options[arg.substr(0, at)] = arg.substr(at + 1)

func _list(key: String, all: Array) -> Array:
	var raw := String(options[key])
	if raw == "all": return all.duplicate()
	var result := []
	for part: String in raw.split(",", false):
		if part.strip_edges() in all: result.append(part.strip_edges())
	return result

func main() -> void:
	_parse()
	if options.worker == "1":
		quit(_worker())
		return
	quit(_coordinate())

## Worker: plays seeds 1..N of one ship on one difficulty and writes the runs as JSON.
func _worker() -> int:
	var catalog: Dictionary = root.get_node("App").source_catalog
	var runs := []
	var slot := int(options.get("slot", "0"))
	var upgrades: Array = StartUpgrades.of(String(options.ship))
	var su_id: String = String(upgrades[slot - 1].id) if slot >= 1 and slot <= upgrades.size() else ""
	var first := int(options.seed_base)
	for seed_value in range(first, first + int(options.seeds)):
		var r: Dictionary = Autopilot.play(catalog, String(options.ship), String(options.difficulty), seed_value, float(options.seconds), String(options.policy), su_id, options.mech != "0", _tweak(String(options.ship)))
		r.slot = slot
		runs.append(r)
	var file := FileAccess.open(String(options.out), FileAccess.WRITE)
	if file == null: return 1
	file.store_string(JSON.stringify(runs, "  "))
	file.close()
	return 0

func _coordinate() -> int:
	var ships := _list("ships", Ships.ids())
	var difficulties := _list("difficulties", Difficulty.IDS)
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "").replace(" ", "-").replace("-", "")
	var out := String(options.out)
	if out == "": out = "validation/balance/" + stamp
	var root_dir := ProjectSettings.globalize_path("res://")
	var out_abs := out if out.begins_with("/") else root_dir.path_join(out)
	DirAccess.make_dir_recursive_absolute(out_abs.path_join("runs"))
	var slots: Array[int] = []
	match String(options.su):
		"none": slots = [0]
		"all": slots = [0, 1, 2, 3, 4, 5]
		_:
			for part: String in String(options.su).split(",", false): slots.append(int(part))
	var queue := []
	for slot: int in slots:
		for ship: String in ships:
			for difficulty: String in difficulties:
				# resume=1 keeps the run files a stopped matrix already wrote and plays only the missing ones.
				if options.resume == "1" and FileAccess.file_exists(out_abs.path_join(_run_file(ship, difficulty, slot))): continue
				queue.append([ship, difficulty, slot])
	var running := {} # pid -> job
	var started := Time.get_ticks_msec()
	var jobs := maxi(1, int(options.jobs))
	print("BALANCE_MATRIX ships=%d difficulties=%d seeds=%s seconds=%s jobs=%d -> %s" % [ships.size(), difficulties.size(), options.seeds, options.seconds, jobs, out_abs])
	while not queue.is_empty() or not running.is_empty():
		while not queue.is_empty() and running.size() < jobs:
			var job: Array = queue.pop_front()
			var path := out_abs.path_join(_run_file(job[0], job[1], job[2]))
			var args := ["--headless", "--audio-driver", "Dummy", "--path", root_dir, "--script", "res://tests/balance_matrix.gd", "--",
				"worker=1", "ship=" + String(job[0]), "difficulty=" + String(job[1]), "seeds=" + String(options.seeds),
				"seconds=" + String(options.seconds), "policy=" + String(options.policy), "out=" + path, "slot=" + str(job[2]),
				"mech=" + String(options.mech), "seed_base=" + String(options.seed_base), "tweak=" + String(options.tweak)]
			var pid := OS.create_process(OS.get_executable_path(), args)
			if pid <= 0:
				push_error("could not start a worker for %s %s" % job)
				continue
			running[pid] = job
		OS.delay_msec(POLL_MS)
		for pid: int in running.keys():
			if not OS.is_process_running(pid):
				print("  done %s %s su%d (%.0f s)" % [running[pid][0], running[pid][1], running[pid][2], (Time.get_ticks_msec() - started) / 1000.0])
				running.erase(pid)
	var runs := []
	var missing := []
	var all_runs := []
	for slot: int in slots:
		for ship: String in ships:
			for difficulty: String in difficulties:
				var path := out_abs.path_join(_run_file(ship, difficulty, slot))
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
				if parsed is Array:
					all_runs.append_array(parsed)
					if slot == 0: runs.append_array(parsed)
				else: missing.append(_run_file(ship, difficulty, slot))
	var summary := summarise(runs, ships, difficulties)
	summary.missing = missing
	summary.options = options
	summary.wall = (Time.get_ticks_msec() - started) / 1000.0
	var file := FileAccess.open(out_abs.path_join("summary.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(summary, "  "))
	file.close()
	var table := table_text(summary, ships, difficulties)
	file = FileAccess.open(out_abs.path_join("table.md"), FileAccess.WRITE)
	file.store_string(table)
	file.close()
	print(table)
	var stuck := all_runs.filter(func(r: Dictionary) -> bool: return bool(r.get("stuck", false))).size()
	print("BALANCE_MATRIX runs=%d missing=%d stuck=%d wall=%.0fs" % [all_runs.size(), missing.size(), stuck, summary.wall])
	return 1 if not missing.is_empty() or stuck > 0 else 0

## tweak=orion:damage:0.9,titan:hp:1.1 (what-if runs; see Autopilot.new_run) -> this ship's {"damage": 0.9}.
func _tweak(ship: String) -> Dictionary:
	var out := {}
	for part: String in String(options.get("tweak", "")).split(",", false):
		var bits := part.split(":")
		if bits.size() == 3 and bits[0] == ship: out[bits[1]] = float(bits[2])
	return out

static func _run_file(ship: String, difficulty: String, slot: int) -> String:
	return "runs/%s_%s.json" % [ship, difficulty] if slot == 0 else "runs/%s_%s_su%d.json" % [ship, difficulty, slot]

static func _mean(values: Array) -> float:
	if values.is_empty(): return 0.0
	var total := 0.0
	for v: Variant in values: total += float(v)
	return total / float(values.size())

static func _median(values: Array) -> float:
	if values.is_empty(): return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var mid := sorted.size() / 2
	return float(sorted[mid]) if sorted.size() % 2 == 1 else (float(sorted[mid - 1]) + float(sorted[mid])) / 2.0

## Averages per ship x difficulty, per difficulty, and the power ratios.
static func summarise(runs: Array, ships: Array, difficulties: Array) -> Dictionary:
	var cells := {}
	for ship: String in ships:
		for difficulty: String in difficulties:
			var own := runs.filter(func(r: Dictionary) -> bool: return r.ship == ship and r.difficulty == difficulty)
			if own.is_empty(): continue
			var pick := func(key: String) -> Array: return own.map(func(r: Dictionary) -> float: return float(r[key]))
			var rate := func(key: String) -> float: return float(own.filter(func(r: Dictionary) -> bool: return bool(r[key])).size()) / float(own.size())
			var final_times := own.filter(func(r: Dictionary) -> bool: return bool(r.final_killed)).map(func(r: Dictionary) -> float: return float(r.final_time))
			cells["%s|%s" % [ship, difficulty]] = {
				"ship": ship, "difficulty": difficulty, "runs": own.size(),
				"survival": _mean(pick.call("time")), "survival_median": _median(pick.call("time")),
				"final_kill": rate.call("final_killed"), "final_reach": rate.call("final_reached"), "mid_kill": rate.call("mid_killed"),
				"final_time": _mean(final_times), "dps": _mean(pick.call("dps")), "score": _mean(pick.call("score")),
				"damage_taken": _mean(pick.call("damage_taken")), "level": _mean(pick.call("level")), "kills": _mean(pick.call("kills")),
			}
	var by_difficulty := {}
	var power := {}
	for difficulty: String in difficulties:
		var row := cells.values().filter(func(c: Dictionary) -> bool: return c.difficulty == difficulty)
		if row.is_empty(): continue
		var base := row.filter(func(c: Dictionary) -> bool: return not (c.ship in GEM_SHIPS))
		if base.is_empty(): base = row
		var mean_of := func(list: Array, key: String) -> float: return _mean(list.map(func(c: Dictionary) -> float: return float(c[key])))
		var m := {"survival": mean_of.call(base, "survival"), "dps": mean_of.call(base, "dps"), "final": mean_of.call(base, "final_kill"), "score": mean_of.call(base, "score")}
		by_difficulty[difficulty] = {"survival": mean_of.call(row, "survival"), "final_kill": mean_of.call(row, "final_kill"),
			"dps": mean_of.call(row, "dps"), "score": mean_of.call(row, "score"), "damage_taken": mean_of.call(row, "damage_taken")}
		for c: Dictionary in row:
			var p: float = WEIGHTS.survival * float(c.survival) / maxf(0.001, m.survival) \
				+ WEIGHTS.dps * float(c.dps) / maxf(0.001, m.dps) \
				+ WEIGHTS.final * (float(c.final_kill) + FINAL_SMOOTH) / (m.final + FINAL_SMOOTH) \
				+ WEIGHTS.score * float(c.score) / maxf(0.001, m.score)
			c.power = p
			if not power.has(c.ship): power[c.ship] = []
			power[c.ship].append(p)
	var ratios := {}
	for ship: String in power: ratios[ship] = _mean(power[ship])
	return {"cells": cells, "by_difficulty": by_difficulty, "power": ratios, "weights": WEIGHTS, "gem_ships": GEM_SHIPS}

static func table_text(summary: Dictionary, ships: Array, difficulties: Array) -> String:
	var lines := ["# Balance matrix", "", "Autopilot runs (scripts/sim/autopilot.gd). Survival in seconds (capped at the run length), final = final boss kill rate.", ""]
	for difficulty: String in difficulties:
		if not summary.by_difficulty.has(difficulty): continue
		var d: Dictionary = summary.by_difficulty[difficulty]
		lines.append("## %s — mean survival %.0f s, final kill %.0f%%, DPS %.0f, score %.0f" % [difficulty, d.survival, 100.0 * d.final_kill, d.dps, d.score])
		lines.append("")
		lines.append("| ship | runs | survival | median | mid kill | final reach | final kill | DPS | score | damage taken | power |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|")
		for ship: String in ships:
			var key := "%s|%s" % [ship, difficulty]
			if not summary.cells.has(key): continue
			var c: Dictionary = summary.cells[key]
			lines.append("| %s | %d | %.0f | %.0f | %.0f%% | %.0f%% | %.0f%% | %.0f | %.0f | %.0f | %.2f |" % [ship, c.runs, c.survival, c.survival_median,
				100.0 * c.mid_kill, 100.0 * c.final_reach, 100.0 * c.final_kill, c.dps, c.score, c.damage_taken, float(c.get("power", 0.0))])
		lines.append("")
	lines.append("## Power ratio (mean over difficulties; gem ships aim at 1.05-1.10, the rest 0.95-1.05)")
	lines.append("")
	lines.append("| ship | power | target |")
	lines.append("|---|---|---|")
	for ship: String in ships:
		if not summary.power.has(ship): continue
		var p := float(summary.power[ship])
		var gem: bool = ship in GEM_SHIPS
		var ok := (p >= 1.05 and p <= 1.10) if gem else (p >= 0.95 and p <= 1.05)
		lines.append("| %s | %.3f | %s %s |" % [ship, p, "1.05-1.10" if gem else "0.95-1.05", "ok" if ok else "OUT"])
	return "\n".join(lines) + "\n"
