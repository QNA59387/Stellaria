extends SceneTree
## Load scripts only in a disposable process, after project Autoload initialization.
## Never register temporary scripts under paths owned by the interactive editor.
func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var failed := false
	for path: String in OS.get_cmdline_user_args():
		var script = load(path)
		if not script is Script or not script.can_instantiate():
			failed = true
			print("FUNPLAY_INVALID_SCRIPT:" + path)
	print("FUNPLAY_SCRIPT_CHECK_DONE")
	quit(1 if failed else 0)
