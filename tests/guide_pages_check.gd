extends SceneTree
## Visual check of the game guide's live pages (2026-10-29; not in the suite): move by keys, the dash page's death and return,
## the still boss with ? ? ? above it, the ultimate page.
var guide: Control
func _initialize() -> void: call_deferred("go")
func wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until: await process_frame
func shot(name: String) -> void:
	await process_frame; await process_frame
	root.get_texture().get_image().save_png("res://validation/guide_%s.png" % name)
func page_of(art: String) -> int:
	for i in guide.PAGES.size():
		if String(guide.PAGES[i][1]) == art: return i
	return 0
func open(art: String) -> void:
	guide.page = page_of(art)
	guide._show_page()
	await wait(0.4)
func go() -> void:
	guide = load("res://scripts/ui/tutorial_slides.gd").new()
	root.add_child(guide)
	await open("live:move")
	Input.action_press("move_right"); await wait(1.0); Input.action_release("move_right")
	Input.action_press("move_up"); await wait(0.6); Input.action_release("move_up")
	await shot("move")
	await open("live:dash")
	var st = guide._stage.state
	st.shield = 0.0
	st.player = Vector2(640, 380) # on the beam
	await wait(0.25)
	print("DASH hp=", st.hp, " max=", st.max_hp, " shield=", st.shield, " respawn=", guide._stage._respawn, " regen=", st.stat("regen"))
	await shot("dash_dead")
	await wait(1.4)
	await shot("dash_back")
	await open("live:boss")
	await wait(1.0)
	await shot("boss")
	await open("live:ult")
	await wait(1.0)
	await shot("ult")
	await open("level_draw")
	await wait(1.2)
	guide._stage.reveal_card(1)
	Input.action_press("move_left"); await wait(0.8); Input.action_release("move_left")
	await wait(0.4)
	await shot("cards")
	await open("zone:attribute")
	guide._stage.chosen_ship = "flare"; guide._stage.zone.choose("flare")
	await wait(1.5)
	await shot("attribute")
	await open("zone:upgrade")
	await wait(1.0)
	await shot("upgrade")
	await open("zone:perk")
	await wait(1.0)
	await shot("perk")
	print("GUIDE_PAGES done")
	quit()
