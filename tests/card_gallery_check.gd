extends SceneTree
## Every card as a picture (user request 2026-10-29), one per ability: cards that differ only in rarity are one picture (the
## highest rarity). Ordinary cards, line cards (their top step) and special cards. Saves validation/cards/<n>_<name>.png and
## contact sheets validation/cards_sheet_<k>.png. Run with a window (it draws):
##   godot --path . --position 9000,9000 --audio-driver Dummy -s res://tests/card_gallery_check.gd
const Lines = preload("res://scripts/core/card_lines.gd")
const PER := 1
var host: Control
var shots: Array = [] # [name, Image]
func _initialize() -> void: call_deferred("go")
func frames(n: int) -> void:
	for i in n: await process_frame
func go() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/cards"))
	host = load("res://scripts/ui/guide_special_draw.gd").new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await frames(5)
	var s = host.state
	# One card per name, the highest rarity.
	var best := {}
	for c: Dictionary in s.pool:
		var key := String(c.name)
		if not best.has(key) or int(c.tier) > int(best[key].tier): best[key] = c
	var ordinary: Array = best.values()
	ordinary.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.tier) > int(b.tier) if int(a.tier) != int(b.tier) else String(a.name) < String(b.name))
	var line_cards: Array = []
	for line: Dictionary in Lines.LINES:
		var card: Dictionary = Lines.make_card(line, line.values.size() - 1, 0.0)
		if not card.is_empty(): line_cards.append(card)
	await shoot(ordinary, false)
	await shoot(line_cards, false)
	await shoot(s.special_pool, true)
	_sheets()
	print("GALLERY cards=%d" % shots.size())
	quit()
func shoot(cards: Array, special: bool) -> void:
	for start in range(0, cards.size(), PER):
		var batch: Array = cards.slice(start, start + PER)
		host.state.special_draw = special
		host.state.cards.assign(batch)
		host.state.owned.clear()
		host.special_preview_index = -1
		host.manual_reveals.clear()
		host._build()
		for i in host.manual_reveals.size(): host.manual_reveals[i] = 0.0
		host.card_age = 50.0
		await frames(4)
		var image := root.get_texture().get_image()
		for i in host._views.size():
			var view: Control = host._views[i]
			var r := view.get_global_rect()
			var scale := float(image.get_width()) / float(root.get_visible_rect().size.x)
			var box := Vector2(270, 372) # the card box with its glow
			var centre := r.get_center()
			var cut := Rect2i(Vector2i((centre - box * 0.5) * scale), Vector2i(box * scale)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
			var piece := image.get_region(cut)
			var name := String(batch[i].get("name", "card")).replace("/", "_").replace(" ", "_")
			piece.save_png("res://validation/cards/%03d_%s.png" % [shots.size(), name])
			shots.append([name, piece])
func _sheets() -> void:
	if shots.is_empty(): return
	var cell: Vector2i = (shots[0][1] as Image).get_size()
	var cols := 8
	var per_sheet := cols * 4
	for k in range(0, shots.size(), per_sheet):
		var part := shots.slice(k, k + per_sheet)
		var rows := ceili(float(part.size()) / float(cols))
		var sheet := Image.create_empty(cell.x * cols, cell.y * rows, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.02, 0.03, 0.07))
		for i in part.size():
			var img: Image = part[i][1]
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size().min(cell)), Vector2i((i % cols) * cell.x, (i / cols) * cell.y))
		sheet.resize(sheet.get_width() / 2, sheet.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		sheet.save_png("res://validation/cards_sheet_%d.png" % (k / per_sheet + 1))
