extends SceneTree
## The 기체 속성 grid open, and the 특전 gauge part-filled (not in the suite): validation/hud_panels.png.
func _initialize() -> void: call_deferred("go")
func go() -> void:
	root.get_node("App").ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	for i in 10: await process_frame
	run.state.spawning = false
	run.state.perk_gauge = float(run.state.PERK_COSTS[0]) * 0.45
	var attr: Node = run.find_child("AttributeHeader", true, false).get_parent()
	pass
	for i in 20: await process_frame
	root.get_texture().get_image().get_region(Rect2i(1300, 150, 620, 260)).save_png("res://validation/hud_perk.png")
	var perks: Node = run.find_child("PerkHeader", true, false).get_parent()
	if perks.has_method("toggle"): perks.toggle()
	for i in 20: await process_frame
	root.get_texture().get_image().get_region(Rect2i(1300, 150, 620, 520)).save_png("res://validation/hud_perk_open.png")
	print("HUDP done")
	quit()
