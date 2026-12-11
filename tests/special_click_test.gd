extends SceneTree
## Real clicks on a special draw (2026-10-29): right click previews the next stage, a left click on the previewed card turns it back
## without picking it, and a left click on a card that is not previewed picks it.
var run: Node
var s: RefCounted
var frame := 0
var fails := 0
func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func click(at: Vector2, button: int) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button; e.pressed = pressed; e.position = at; e.global_position = at
		Input.parse_input_event(e)
func centre() -> Vector2:
	var b: Control = run.card_buttons[0]
	return b.get_screen_position() + b.size * 0.5 * b.get_global_transform_with_canvas().get_scale()
func _process(_dt: float) -> bool:
	frame += 1
	if frame == 5:
		s = run.state
		s.spawning = false
		s._open_special_chest()
		# The first card must have a next stage to preview (a one-stage card refuses the preview, 2026-12-11).
		for card: Dictionary in s.special_pool:
			if int(card.cap) >= 3 and not s.cards.any(func(c: Dictionary) -> bool: return String(c.id) == String(card.id)):
				s.cards[0] = card.duplicate()
				break
		s.cards_requested.emit()
	if frame == 300: run.reveal_all_cards()
	if frame == 420:
		var m := InputEventMouseMotion.new(); m.position = centre(); m.global_position = centre(); Input.parse_input_event(m)
	if frame == 440: click(centre(), MOUSE_BUTTON_RIGHT)
	if frame == 470:
		if run.special_preview_index != 0: fails += 1; push_error("right click previews card 1")
		click(centre(), MOUSE_BUTTON_LEFT)
	if frame == 500:
		if run.special_preview_index != -1: fails += 1; push_error("left click on the previewed card turns it back")
		if int(s.special_picks) != 0: fails += 1; push_error("that left click does not pick it")
		click(centre(), MOUSE_BUTTON_LEFT)
	if frame == 540:
		if int(s.special_picks) != 1: fails += 1; push_error("a left click on a card not previewed picks it (picks=%d)" % int(s.special_picks))
		print("SPECIAL_CLICK failures=%d" % fails)
		return true
	return false
