extends SceneTree
## Special-card visual check (2026-10-29, user request): every special card in a real draw, three at a time, face up; then the first
## card's later stages through right clicks, and a left click turning it back (it must flip back and not be picked). Saved to
## validation/special/<trio>_<step>.png. Prints a line per trio with what the left click did.
var run: Node
var s: RefCounted
var frame := 0
var trio := 0
var step := 0
var wait := 0
var specials: Array = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/special"))
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)

func save(name: String) -> void:
	root.get_texture().get_image().save_png("res://validation/special/%d_%s.png" % [trio, name])

func click(button: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	run._card_gui_input(e, 0)

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 5:
		var app := root.get_node("App")
		app.show_fps = false; app.fps_mode = "off"
		s = run.state
		s.spawning = false; s.hp = 1e6; s.max_hp = 1e6
		for card: Dictionary in s.special_pool: specials.append(card)
	if frame < 10: return false
	if wait > 0:
		wait -= 1
		return false
	if trio * 3 >= specials.size():
		print("SPECIAL_PREVIEW done trios=%d" % trio)
		return true
	match step:
		0:
			s.owned.clear()
			s._open_special_chest()
			var three: Array = specials.slice(trio * 3, trio * 3 + 3)
			s.cards.assign(three)
			s.cards_requested.emit()
			wait = 260; step = 1
		1:
			run.reveal_all_cards()
			for i in run.manual_reveals.size(): run.reveal_card(i)
			wait = 120; step = 2
		2:
			save("a_face"); click(MOUSE_BUTTON_RIGHT, true); wait = 60; step = 3
		3:
			save("b_stage%d" % run.special_preview_stage)
			if int(s.cards[0].cap) >= 2: click(MOUSE_BUTTON_RIGHT, true)
			wait = 60; step = 4
		4:
			save("c_stage%d" % run.special_preview_stage)
			var picks_before := int(s.special_picks)
			click(MOUSE_BUTTON_LEFT, true); click(MOUSE_BUTTON_LEFT, false)
			print("SPECIAL_PREVIEW trio=%d %s back_to_current=%s picked=%s" % [trio, ", ".join(PackedStringArray(s.cards.map(func(c: Dictionary) -> String: return String(c.name)))), str(run.special_preview_index == -1), str(int(s.special_picks) != picks_before)])
			wait = 12; step = 5
		5:
			save("d_flipping"); wait = 60; step = 6
		6:
			save("e_back")
			s._close_draw(); run._resume() if run.modal_kind != "" else null
			trio += 1; step = 0; wait = 30
	return false
