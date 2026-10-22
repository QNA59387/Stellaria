extends SceneTree
func _initialize() -> void: call_deferred("probe")
func probe() -> void:
	var app: Node = root.get_node("App")
	print("USER_DATA_DIRECTORY=", OS.get_user_data_dir())
	# Isolated workspace target; never writes user settings or records.
	app.settings_path = "res://validation/sfx-storage-probe.json"
	app.set_volume("ambient", .65)
	print("WORKSPACE_EXISTS=",FileAccess.file_exists(app.settings_path), " OPEN_ERROR=",FileAccess.get_open_error())
	app.volumes["ambient"] = 1.0
	app.load_settings()
	print("WORKSPACE_RELOADED=",app.volume("ambient"))
	app.settings_path = ""
	quit()
