extends SceneTree
## The guide's own special draw (2026-10-29): opens the guide on its 스페셜 카드 page; real clicks: right click on a card with levels
## previews, left click on it turns back without picking, left click picks; a one-level card does not turn over. Saves pictures.
var menu: Node
var frame := 0
var fails := 0
var draw: Control
func _initialize() -> void:
	menu = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
func click(at: Vector2, button: int) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		var w: Vector2 = root.get_final_transform() * at # viewport -> window pixels (the window may be scaled up)
		e.button_index = button; e.pressed = pressed; e.position = w; e.global_position = w
		Input.parse_input_event(e)
func centre(i: int) -> Vector2:
	var v: Control = draw._views[i]
	return v.get_screen_position() + v.size * 0.5 * v.get_global_transform_with_canvas().get_scale()
func index_with(levels_more_than_one: bool) -> int:
	for i in draw.state.cards.size():
		if (int(draw.state.cards[i].cap) > 1) == levels_more_than_one: return i
	return -1
func _process(_dt: float) -> bool:
	frame += 1
	if frame == 10:
		var app := root.get_node("App"); app.show_fps = false; app.fps_mode = "off"
		menu.start_game()
	if frame == 20:
		for p in menu.guide.PAGES.size(): if String(menu.guide.PAGES[p][1]) == "special_draw": menu.guide.page = p
		menu.guide._show_page()
		draw = menu.guide._stage
	if frame == 200:
		root.get_texture().get_image().save_png("res://validation/guide/special_live.png")
		var k := index_with(true)
		var m := InputEventMouseMotion.new(); m.position = root.get_final_transform() * centre(k); m.global_position = m.position; Input.parse_input_event(m)
		click(centre(k), MOUSE_BUTTON_RIGHT)
	if frame == 260:
		if draw.special_preview_index < 0: fails += 1; push_error("right click previews a card with levels")
		root.get_texture().get_image().save_png("res://validation/guide/special_live_preview.png")
		click(centre(index_with(true)), MOUSE_BUTTON_LEFT)
	if frame == 300:
		if draw.special_preview_index != -1 or int(draw.state.special_picks) != 0: fails += 1; push_error("left click on the preview turns it back without picking")
		var one := index_with(false)
		if one >= 0:
			var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_RIGHT; e.pressed = true
			draw._card_input(e, one)
	if frame == 330:
		if index_with(false) >= 0 and draw.special_preview_index != -1: fails += 1; push_error("a one-level card does not turn over")
		click(centre(0), MOUSE_BUTTON_LEFT)
	if frame == 380:
		if int(draw.state.special_picks) != 1: fails += 1; push_error("left click picks (picks=%d)" % int(draw.state.special_picks))
		root.get_texture().get_image().save_png("res://validation/guide/special_live_picked.png")
		print("GUIDE_SPECIAL failures=%d" % fails)
		return true
	return false
