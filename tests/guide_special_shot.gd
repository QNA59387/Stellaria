extends SceneTree
## The game guide's 스페셜 카드 picture (2026-10-29): a special-card draw, all cards face up, saved to assets/guide/special.png.
var run: Node
var frame := 0
func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func _process(_dt: float) -> bool:
	frame += 1
	var s: RefCounted = run.state
	if frame == 5:
		var app := root.get_node("App")
		app.show_fps = false; app.fps_mode = "off"
		s.spawning = false; s.hp = 1e6; s.max_hp = 1e6
		s._open_special_chest(); s.cards_requested.emit()
	if frame == 400:
		run.reveal_all_cards()
		for i in run.manual_reveals.size(): run.reveal_card(i)
	if frame == 700:
		root.get_texture().get_image().save_png("res://assets/guide/special.png")
		print("SPECIAL_SHOT saved")
		return true
	return false
