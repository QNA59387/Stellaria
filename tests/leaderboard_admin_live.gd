extends SceneTree
## Live check (2026-10-24, not part of the suite): the game client deletes one shared row with this PC's admin token.
##   godot --headless -s tests/leaderboard_admin_live.gd -- <run id>
const Client = preload("res://scripts/meta/shared_leaderboard_client.gd")

func _initialize() -> void:
	var id := String(OS.get_cmdline_user_args()[0])
	var client: Node = Client.new()
	root.add_child(client)
	client.setup(ProjectSettings.globalize_path("res://leaderboard.json"), OS.get_user_data_dir().path_join("admin-live-check"))
	await process_frame
	print("ADMIN_READY ", client.can_admin())
	client.admin_change(id)
	var result: Array = await client.admin_finished
	print("ADMIN_RESULT ", result[0], " ", result[1])
	quit()
