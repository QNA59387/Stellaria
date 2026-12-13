extends SceneTree
## Stills of the 대결 screens (P11-02/03) for a layout look, not a suite:
##   xvfb-run -a godot --path . --resolution 1920x1080 --audio-driver Dummy -s tests/versus_capture.gd
## -> validation/versus/<name>.png (setup panel, board in play, sabotage card over a level-up, watching, result).

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	for i in 4: await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/versus"))
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/versus/%s.png" % name))

func capture() -> void:
	var App: Node = root.get_node("App")
	App.ask_start_upgrade = false
	var menu: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.open_versus()
	await shot("1-setup")
	menu.queue_free()
	App.versus = {"mode": "2v2", "bot_level": "normal"}
	App.selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	for i in 3: await process_frame
	var s: RefCounted = run.state
	run.versus_match.rules.bot_budget_ms = 60.0
	for i in 600:
		run._physics_process(1.0 / 60.0)
		if i % 30 == 0: await process_frame
		if run.modal_kind == "levelup" or run.modal_kind == "cards": break
	s.xp = s.next_xp
	run.versus_match.players[2].state.sabotage_sent.append("jam")
	run.versus_match.players[2].state.sabotage_sent.append("swarm")
	for i in 400:
		run._physics_process(1.0 / 60.0)
		if i % 20 == 0: await process_frame
		if run.modal_kind == "cards": break
	run.card_age = 2.0
	run._physics_process(1.0 / 60.0)
	await shot("2-cards-sabotage")
	run.versus_hud._take_sabotage()
	for i in 60: run._physics_process(1.0 / 60.0)
	await shot("3-board")
	s.start_death()
	for i in 400:
		run._physics_process(1.0 / 60.0)
		if s.over: break
	for i in 20: run._physics_process(1.0 / 60.0)
	await shot("4-watching")
	run.versus_match.rules.time_limit = run.versus_match.clock + 0.05
	for i in 20: run._physics_process(1.0 / 60.0)
	await shot("5-result")
	App.versus = {}
	quit(0)
