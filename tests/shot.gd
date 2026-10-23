extends SceneTree
var run: Node
var frames := 0
func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	root.get_node("App").show_fps = true
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); current_scene = run
func _save(name: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("user://shots_" + name)
func _process(dt: float) -> bool:
	frames += 1
	var s = run.state
	s.invincible = 99.0
	if not s.cards.is_empty(): s.choose_card(0)
	if frames == 10: root.get_node("App").show_fps = true
	if frames == 60: s.perk_gauge = float(s.PERK_COSTS[s.perk_tier])
	if frames == 90: _save("1_prompt.png")
	if frames == 95: run.perk_picker.set_open(true)
	if frames == 140: _save("2_picker.png")
	if frames == 142: run.perk_picker.hovered = 1
	if frames == 160: _save("3_hover.png")
	if frames == 165: run.perk_picker.set_open(false)
	if frames == 200:
		var app = root.get_node("App")
		print("DBG show=", app.show_fps, " text=", app.perf_text.replace("\n"," | "), " label=", app._fps_label.text.replace("\n"," | "), " vis=", app._fps_layer.visible)
		_save("4_diag.png"); quit()
	return false
