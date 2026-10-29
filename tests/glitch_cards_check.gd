extends SceneTree
## Five cards as they look with a glitch on them (not in the suite): validation/glitch_cards.png.
func _initialize() -> void: call_deferred("go")
func frames(n: int) -> void:
	for i in n: await process_frame
func go() -> void:
	var Glitch = load("res://scripts/core/glitch.gd")
	var host: Control = load("res://scripts/ui/guide_special_draw.gd").new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await frames(5)
	var s = host.state
	s.special_draw = false
	s.stats["glitch"] = 1.0
	var picked: Array = []
	var ups := 0
	for c: Dictionary in s.pool:
		if picked.size() >= 5: break
		if not Glitch.eligible(s, c): continue
		var want_up := ups < 3
		for tries in 40:
			var g: Dictionary = Glitch.make(s, c)
			if g.has("glitch") and bool(g.glitch.up) == want_up:
				picked.append(g)
				if want_up: ups += 1
				break
	var shots: Array = []
	for card: Dictionary in picked:
		s.cards.assign([card])
		host.manual_reveals.clear()
		host._build()
		for i in host.manual_reveals.size(): host.manual_reveals[i] = 0.0
		host.card_age = 50.0
		await frames(4)
		var image := root.get_texture().get_image()
		var view: Control = host._views[0]
		var scale := float(image.get_width()) / float(root.get_visible_rect().size.x)
		var box := Vector2(270, 400)
		shots.append(image.get_region(Rect2i(Vector2i((view.get_global_rect().get_center() - box * 0.5) * scale), Vector2i(box * scale))))
	var cell: Vector2i = (shots[0] as Image).get_size()
	var sheet := Image.create_empty(cell.x * shots.size(), cell.y, false, Image.FORMAT_RGBA8)
	for i in shots.size():
		var img: Image = shots[i]; img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i * cell.x, 0))
	sheet.resize(sheet.get_width() * 2 / 3, sheet.get_height() * 2 / 3, Image.INTERPOLATE_LANCZOS)
	sheet.save_png("res://validation/glitch_cards.png")
	print("GLITCHCARDS ", shots.size())
	quit()
