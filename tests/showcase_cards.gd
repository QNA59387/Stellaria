extends SceneTree
## Showcase (2026-10-28, user request): every card face, four to a page, saved to validation/showcase/cards/NNN.png.
##   godot --path . --no-window --resolution 1280x720 -s tests/showcase_cards.gd
const Glitch = preload("res://scripts/core/glitch.gd")
const Hack = preload("res://scripts/combat/hack.gd")

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/showcase/cards/%s.png" % name)

func page(run: Node, s: RefCounted, cards: Array, special: bool) -> void:
	s.cards.clear()
	s.special_draw = special
	s.cards.assign(cards)
	run.card_key = ""
	run._show_cards()
	if run.modal_kind == "pause": run._resume()
	run.card_age = 6.0
	run.special_card_age = 6.0
	for i in run.manual_reveals.size(): run.manual_reveals[i] = 0.0
	for i in 20: await process_frame

func capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://validation/showcase/cards"))
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false
	s.stats["glitch"] = 1.0; s.stats["hack"] = 1.0 # so their upgrade cards read as they do in play
	var all: Array = []
	for card: Dictionary in s.pool:
		if not bool(card.get("removed", false)): all.append(card)
	for line: Dictionary in s.CardLines.LINES:
		for index in (line.values as Array).size():
			all.append(s.CardLines.make_card(line, index, 0.0))
	var n := 0
	for i in range(0, all.size(), 4):
		await page(run, s, all.slice(i, i + 4), false)
		await shot("%03d" % n)
		n += 1
	var specials: Array = []
	for card: Dictionary in s.special_pool:
		if not bool(card.get("removed", false)): specials.append(card)
	for i in range(0, specials.size(), 3):
		await page(run, s, specials.slice(i, i + 3), true)
		await shot("special_%02d" % (i / 3))
	print("SHOWCASE_CARDS pages=%d specials=%d" % [n, ceili(specials.size() / 3.0)])
	quit()
