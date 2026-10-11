extends SceneTree
const Core = preload("res://addons/funplay_mcp/core/funplay_core_tools.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func verify() -> void:
	var core = Core.new(null,null)
	var target := "res://scripts/core/run.gd"
	var script = load(target)
	var first: Dictionary = JSON.parse_string(core.validate_gdscript_file({"path":target}))
	if not first.ok: print("VALIDATION_FAILURE ",JSON.stringify(first))
	check(bool(first.ok) and first.diagnostic_count == 0,"Autoload references compile in isolated process")
	check(script == load(target) and script.resource_path == target,"validation preserves parent's cached script identity and path")
	# Unique disposable fixture, never a user source or editor tab.
	var invalid_path := "res://validation/funplay-invalid-%s.gd" % OS.get_process_id()
	var file := FileAccess.open(invalid_path,FileAccess.WRITE)
	if file == null:
		check(false,"temporary diagnostic fixture can be written")
		quit(1)
		return
	file.store_string("extends Node\nfunc broken(:\n")
	file.close()
	var invalid: Dictionary = JSON.parse_string(core.validate_gdscript_file({"path":invalid_path}))
	check(not invalid.ok and invalid.diagnostic_count > 0,"invalid script cannot report success")
	check(invalid.diagnostics.any(func(d): return d.path == invalid_path and d.line == 2),"invalid script diagnostic preserves path and line")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(invalid_path))
	var repeated: Dictionary = JSON.parse_string(core.validate_gdscript_file({"path":target}))
	check(repeated.ok and script.resource_path == target,"repeated check leaves valid scripts intact")
	print("ISOLATED_DIAGNOSTICS checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
