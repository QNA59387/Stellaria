extends SceneTree

var failures: int = 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var app := root.get_node("App")
	check(app.source_catalog.get("meteors", []).size() == 27, "meteor catalog")
	check(app.source_catalog.get("upgrades", []).size() == 157, "card catalog (no chest cards, ten more specials, two attack cards, thirteen synergy cards, three element/seeker source cards, one more bullet-count stage)")
	check(app.source_catalog.get("badges", []).size() == 12, "badge catalog")
	check(app.arcade_position(Vector2(20, 625)) == Vector2(20, 95), "position conversion")
	check(app.arcade_vector(Vector2(10, 30)) == Vector2(10, -30), "vector conversion")
	for action: String in ["move_left", "move_right", "move_up", "move_down", "move_to_pointer", "reroll_card", "pause_codex", "toggle_fullscreen"]:
		check(InputMap.has_action(action), "missing action: " + action)
	check(ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items", "stretch mode")
	var scene := load("res://scenes/main.tscn") as PackedScene
	var menu := scene.instantiate()
	root.add_child(menu)
	await process_frame
	check(menu.open_button.text.begins_with("게임 시작"), "menu offers playable Run")
	check(ResourceLoader.exists("res://scenes/run.tscn"), "Run scene exists")
	print("FOUNDATION_CHECKS: ", "PASS" if failures == 0 else "FAIL", " (", failures, " failures)")
	quit(0 if failures == 0 else 1)
