extends SceneTree
## P6-04 UI/input gate: cases the P6-01 suite does not cover.
## Every key and every click goes through the viewport (root.push_input), so the focused
## control sees it first and _unhandled_input second, as in a real window. Checks that one
## press acts once and only on the topmost modal, that covered controls cannot hold focus,
## that the buttons of every modal answer a real mouse click, that every modal fits the
## logical 1280x720 screen, and more cases of the settings file.
## Works only in a fresh folder under the OS temp directory and removes it at the end.
const Info = preload("res://scripts/ui/info_panel.gd")
const Store = preload("res://scripts/meta/score_store.gd")
const SCREEN := Rect2(0,0,1280,720)
var checks := 0
var failures := 0
var work := ""
var app: Node
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func key(code: Key, down: bool, echo: bool = false, unicode: int = 0) -> void:
	var event := InputEventKey.new()
	event.keycode = code; event.physical_keycode = code; event.pressed = down; event.echo = echo
	if down: event.unicode = unicode
	root.push_input(event)

func press(code: Key) -> void:
	key(code,true); key(code,false)

func hold(code: Key, repeats: int = 3) -> void:
	# A key that is still down from before: only its repeats arrive.
	for i in repeats: key(code,true,true)

func type_text(text: String) -> void:
	for character: String in text:
		key(KEY_NONE,true,false,character.unicode_at(0)); key(KEY_NONE,false)

func click_at(at: Vector2, index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	# Logical (1280x720) coordinates: the headless window itself is smaller.
	var motion := InputEventMouseMotion.new()
	motion.position = at; motion.global_position = at
	root.push_input(motion,true)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = index; event.pressed = down; event.position = at; event.global_position = at
		root.push_input(event,true)

func click(control: Control) -> void:
	click_at(control.get_global_rect().get_center())

func frames(count: int = 2) -> void:
	for i in count: await process_frame

func find_button(node: Node, prefix: String) -> Button:
	if node is Button and String(node.text).begins_with(prefix) and node.is_visible_in_tree(): return node
	for child: Node in node.get_children():
		var found := find_button(child,prefix)
		if found != null: return found
	return null

func buttons_of(node: Node) -> Array[Button]:
	var found: Array[Button] = []
	if node is Button: found.append(node)
	# What a scroll list holds is clipped to it, not meant to be inside the screen all at once.
	if node is ScrollContainer: return found
	for child: Node in node.get_children(): found.append_array(buttons_of(child))
	return found

func fits(node: Control) -> bool:
	# The column and every button in it are inside the logical screen.
	if not SCREEN.encloses(node.get_global_rect()): return false
	for button: Button in buttons_of(node):
		if button.is_visible_in_tree() and not SCREEN.encloses(button.get_global_rect()): return false
	return true

func focus_owner() -> Control:
	return root.gui_get_focus_owner()

func focus_within(node: Node) -> bool:
	# Nothing focused, or the focus is inside the given modal.
	var owner := focus_owner()
	return owner == null or node.is_ancestor_of(owner)

func new_run() -> Node:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	return run

func new_menu() -> Node:
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	return menu

func started_scene() -> String:
	# Name of the scene a change_scene_to_file call has installed, or "".
	return "" if current_scene == null else String(current_scene.name)

func drop_scene() -> void:
	if current_scene != null:
		current_scene.queue_free()
		current_scene = null

func file_text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "<none>"

func write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_string(text); file.close()

func verify() -> void:
	app = root.get_node("App")
	app.allow_skip_record = true # The two leave-without-record buttons are a test/trial option.
	var catalog: Dictionary = app.source_catalog
	work = OS.get_temp_dir().path_join("stellaria-godot-gate-%08x%08x" % [randi(),randi()])
	DirAccess.make_dir_recursive_absolute(work)
	var real_settings := file_text("user://settings.json")
	var real_scores := file_text("user://scores.json")
	check(app.settings_path == "","headless runs have no settings path")
	app.score_store_path = work.path_join("scores.json")
	check(root.get_visible_rect() == SCREEN,"the logical screen is 1280x720")

	# ---------------------------------------------------------------- Main menu
	var menu := new_menu(); await frames()
	var ranking_spot: Vector2 = find_button(menu,"랭킹").get_global_rect().get_center()
	check(fits(menu.entries.get_child(0)),"every menu entry is on screen")
	press(KEY_R)
	check(menu.ranking != null and not menu.entries.visible and focus_owner() == null,"the ranking covers the menu and no menu entry keeps focus")
	press(KEY_ENTER); await frames()
	check(menu.ranking == null and started_scene() == "" and menu.entries.visible and menu.open_button.has_focus(),"ENTER closes the ranking and does not also start the game")
	drop_scene()
	press(KEY_R)
	press(KEY_DOWN); press(KEY_DOWN); press(KEY_DOWN); hold(KEY_DOWN)
	check(focus_within(menu.ranking),"arrow keys cannot move focus to the covered menu")
	press(KEY_SPACE); await frames()
	check(menu.ranking != null and started_scene() == "","SPACE under the ranking presses nothing")
	click_at(ranking_spot); press(KEY_H); press(KEY_R)
	check(menu.ranking != null,"a click or key meant for the covered menu does nothing")
	press(KEY_ESCAPE); await frames()
	check(menu.ranking == null and menu.open_button.has_focus(),"ESC closes the ranking only")
	# Focus decides what ENTER does on the menu.
	press(KEY_DOWN) # the 튜토리얼 체험 entry is gone (2026-10-29): 랭킹 is next
	check(focus_owner() == find_button(menu,"랭킹"),"DOWN moves to the ranking entry")
	press(KEY_ENTER); await frames()
	check(menu.ranking != null and started_scene() == "","ENTER on the ranking entry opens the ranking, not the game")
	drop_scene()
	press(KEY_ESCAPE); await frames()
	press(KEY_H); press(KEY_T); press(KEY_ESCAPE)
	check(menu.ranking == null and menu.entries.visible and started_scene() == "","H, T and ESC are not menu keys any more")
	# Ranking with many records: list scrolls, footer stays on screen, detail is one layer.
	var store := Store.new(app.score_store_path)
	var stored_all := true
	for i in 40: stored_all = stored_all and bool(store.save("101%02d 참가자%d" % [i,i],1000+i*10,60.0+i,"gate-%d" % i,{}).ok)
	check(stored_all,"fixture: forty records stored in the temporary folder")
	await frames() # the menu needs a frame after the last ESC before it takes a click (tutorial entry, 2026-10-27)
	click(find_button(menu,"랭킹")); await frames()
	check(menu.ranking != null and menu.ranking.row_buttons.size() == 40,"the ranking entry answers a mouse click")
	var footer := find_button(menu.ranking,"메인 메뉴")
	check(footer != null and SCREEN.encloses(footer.get_global_rect()) and SCREEN.encloses(menu.ranking.column.get_global_rect()),"forty records keep the ranking footer on screen")
	press(KEY_3)
	check(menu.ranking.tab == 2 and menu.ranking != null,"number keys sort the ranking")
	await frames()
	click(menu.ranking.row_buttons[0]); await frames()
	check(menu.ranking.detail_row != null,"a record answers a mouse click")
	press(KEY_RIGHT)
	check(menu.ranking.detail_tab == 1,"RIGHT switches the detail tab")
	press(KEY_ENTER); await frames()
	check(menu.ranking != null and menu.ranking.detail_row == null and started_scene() == "","ENTER closes the detail only")
	drop_scene()
	click(menu.ranking.row_buttons[1]); await frames()
	press(KEY_ESCAPE); await frames()
	check(menu.ranking != null and menu.ranking.detail_row == null,"ESC closes the detail only")
	click(find_button(menu.ranking,"관리자")); await frames()
	check(menu.ranking.admin_state == "pin" and focus_owner() == menu.ranking.field,"the admin button answers a mouse click and the PIN field takes focus")
	type_text("1128"); press(KEY_ENTER); await frames()
	check(menu.ranking != null and menu.ranking.admin_state == "active","the PIN's ENTER does not close the ranking")
	click(find_button(menu.ranking,"삭제")); await frames()
	check(menu.ranking.admin_state == "delete","the delete button answers a mouse click")
	press(KEY_ESCAPE); await frames()
	check(menu.ranking != null and menu.ranking.admin_state == "" and menu.ranking.row_buttons.size() == 40,"ESC cancels the deletion and keeps the ranking open")
	click(find_button(menu.ranking,"메인 메뉴")); await frames()
	check(menu.ranking == null and menu.open_button.has_focus(),"the ranking's menu button answers a mouse click")
	# Starting the game: one ENTER, one new scene.
	current_scene = menu
	key(KEY_ENTER,true); await frames(); key(KEY_ENTER,false); await frames()
	if menu.guide != null: menu.guide.close(); await frames() # the game guide comes first (2026-10-29)
	check(started_scene() == "MainMenu" and menu.ship_select != null and not menu.entries.visible,"ENTER on the play entry opens the ship selection")
	click(menu.ship_select.back_button); await frames()
	check(menu.ship_select == null and menu.entries.visible and menu.open_button.has_focus(),"Back returns to the menu")
	key(KEY_ENTER,true); await frames(); key(KEY_ENTER,false); await frames()
	if menu.guide != null: menu.guide.close(); await frames()
	click(menu.ship_select.launch_button); await frames()
	check(started_scene() == "Run" and not is_instance_valid(menu),"Launch starts the game")
	drop_scene(); await frames()
	menu = new_menu(); await frames()
	current_scene = menu
	click(menu.open_button); await frames()
	if menu.guide != null: menu.guide.close(); await frames()
	check(started_scene() == "MainMenu" and menu.ship_select != null,"the play entry answers a mouse click by opening the ship selection")
	click(menu.ship_select.launch_button); await frames()
	check(started_scene() == "Run","Launch answers a mouse click")
	drop_scene(); await frames()
	# Without a focused entry ENTER starts the game from _unhandled_input, which must not use
	# the scene after it has left the tree (a script error stops a debug session there).
	menu = new_menu(); await frames()
	current_scene = menu
	root.gui_release_focus()
	key(KEY_KP_ENTER,true); await frames(); key(KEY_KP_ENTER,false); await frames()
	if menu.guide != null: menu.guide.close(); await frames()
	check(started_scene() == "MainMenu" and menu.ship_select != null,"ENTER opens the ship selection when no entry has focus")
	click(menu.ship_select.launch_button); await frames()
	check(started_scene() == "Run","and Launch starts the game")
	drop_scene(); await frames()
	DirAccess.remove_absolute(app.score_store_path)

	# ---------------------------------------------------------------- Playing
	var run := new_run(); await frames()
	var hud_pause := (run.get_node("HUD").find_child("PauseButton",true,false) as Button)
	for code: Key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_TAB,KEY_Q,KEY_R,KEY_1,KEY_2,KEY_3,KEY_UP,KEY_LEFT,KEY_F11]: press(code)
	check(run.modal_kind == "" and not run.state.paused and not run.state.over and not run.overlay.visible and focus_owner() == null,"keys without a meaning do nothing while playing")
	click_at(Vector2(640,400))
	check(run.state.destination.is_finite(),"a left click on the field sets the destination")
	run.state.destination = Vector2.INF
	click_at(Vector2(640,400),MOUSE_BUTTON_RIGHT)
	check(not run.state.destination.is_finite() and run.modal_kind == "","a right click on the field does nothing")
	click(hud_pause); await frames()
	check(run.state.paused and run.modal_kind == "light_pause" and not run.overlay.visible and run.light_pause.visible and run.light_pause.get_index() == 0 and not run.state.destination.is_finite(),"the HUD pause button gives the light pause over the dimmed field and does not move the ship (2026-10-22)")
	click(hud_pause); await frames()
	check(not run.state.paused and run.modal_kind == "" and not run.light_pause.visible,"pressed again it goes on, the field bright again")
	click(hud_pause); await frames()
	press(KEY_ESCAPE); await frames()
	check(run.state.paused and run.modal_kind == "pause" and run.panel.close_button.has_focus() and not run.light_pause.visible,"ESC from the light pause opens the full panel")

	# ---------------------------------------------------------------- Pause panel
	click_at(Vector2(30,690)); click(hud_pause)
	check(run.state.paused and run.modal_kind == "pause" and not run.state.destination.is_finite(),"clicks do not pass through the panel to the field or the HUD")
	hold(KEY_RIGHT); hold(KEY_DOWN); hold(KEY_TAB)
	check(run.panel.tab == Info.PAUSE and focus_within(run.modal_column),"held keys neither switch tabs nor move focus out of the panel")
	press(KEY_ENTER); await frames()
	check(not run.state.paused and run.modal_kind == "" and not run.give_up_confirm and not run.overlay.visible,"ENTER closes the panel once, whatever has focus, and it stays closed")
	press(KEY_ESCAPE); press(KEY_UP); press(KEY_UP)
	check(focus_within(run.modal_column) and focus_owner() != hud_pause,"UP cannot reach the covered HUD button")
	press(KEY_ENTER); await frames()
	check(not run.state.paused and run.modal_kind == "","ENTER still closes the panel after moving focus")
	press(KEY_ESCAPE); await frames()
	var clicked: Array = []
	for tab in Info.TABS.size():
		click(run.panel.tab_buttons[(tab + 1) % Info.TABS.size()]); await frames()
		clicked.append(run.panel.tab)
	check(clicked == [1,2,3,4,5,6,7,8,9,0] and run.state.paused,"every tab answers a mouse click")
	press(KEY_1); press(KEY_R)
	press(KEY_ESCAPE); press(KEY_ESCAPE)
	check(run.state.paused and run.modal_kind == "pause","two ESC presses are two actions (close, open)")
	await frames()
	click(run.panel.close_button); await frames()
	check(not run.state.paused and run.modal_kind == "" and not run.overlay.visible,"the continue button answers a mouse click")
	click_at(Vector2(640,400))
	check(run.state.destination.is_finite(),"the field takes clicks again after the panel closed")

	# ---------------------------------------------------------------- Give up
	press(KEY_ESCAPE); await frames()
	click(run.panel.give_up_button); await frames()
	check(run.give_up_confirm and run.modal_kind == "give_up" and fits(run.modal_column),"the give-up button answers a mouse click; the confirmation fits")
	var cancel := find_button(run.modal_column,"취소")
	press(KEY_DOWN); press(KEY_TAB); press(KEY_UP); hold(KEY_DOWN)
	check(focus_owner() == find_button(run.modal_column,"포기하고") and run.give_up_confirm,"focus cannot move to cancel, so ENTER has one meaning")
	for code: Key in [KEY_1,KEY_R,KEY_P,KEY_H,KEY_LEFT,KEY_F11]: press(code)
	check(run.give_up_confirm and run.modal_kind == "give_up" and not run.state.over,"other keys leave the confirmation alone")
	click(cancel); await frames()
	check(not run.give_up_confirm and run.modal_kind == "pause" and run.state.paused and not run.state.over,"cancel answers a mouse click")
	press(KEY_Q); await frames()
	click(find_button(run.modal_column,"포기하고")); await frames()
	check(run.state.over and run.modal_kind == "result" and run.result.page == "stats","confirm answers a mouse click and the click does not act on the result")
	run.queue_free(); await frames()
	run = new_run(); await frames()
	press(KEY_ESCAPE); press(KEY_Q); press(KEY_KP_ENTER)
	check(run.state.over and run.modal_kind == "result" and run.result.page == "stats","keypad ENTER confirms once")
	run.queue_free(); await frames()
	run = new_run(); await frames()
	press(KEY_ESCAPE); press(KEY_Q); press(KEY_SPACE)
	check(run.state.over and run.modal_kind == "result" and run.result.page == "stats","SPACE on the focused confirm button confirms once")
	run.queue_free(); await frames()

	# ---------------------------------------------------------------- Level-up cards
	run = new_run(); await frames()
	hud_pause = (run.get_node("HUD").find_child("PauseButton",true,false) as Button)
	run.state.xp = run.state.next_xp; run.state._check_level(); await frames(8) # the cards slide in; give the animation time to settle
	check(run.modal_kind == "cards" and run.state.cards.size() == 3 and fits(run.modal_column),"fixture: three level-up cards, on screen")
	# ESC, P and H open the pause panel over the cards (user decision 2026-10-13, as in the source);
	# that path is covered in operational_ui_test.gd.
	for code: Key in [KEY_Q,KEY_ENTER,KEY_SPACE,KEY_TAB,KEY_1,KEY_2,KEY_3,KEY_R]: press(code)
	click(run.card_buttons[1]); click(hud_pause); click_at(Vector2(640,700))
	check(run.modal_kind == "cards" and run.state.cards.size() == 3 and run.state.owned.size() == run.state.Ships.by_id(run.state.ship_id).cards.size() and not run.state.paused and not run.state.destination.is_finite(),"nothing acts while the cards are being revealed")
	check(focus_within(run.modal_column),"focus stays on the cards")
	run.card_age = 10.0; run._update_hud()
	for code: Key in [KEY_Q,KEY_TAB,KEY_R]: press(code)
	check(run.modal_kind == "cards" and run.state.cards.size() == 3 and not run.state.paused,"give-up, tab and ranking keys do nothing on ready cards")
	var wanted := String(run.state.cards[1].id)
	click(run.card_buttons[1]); await frames()
	check(run.state.cards.is_empty() and run.state.owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0) == run.state.Ships.by_id(run.state.ship_id).cards.size() + 1 and run.state.owned.get(wanted,0) >= 1 and run.modal_kind == "" and not run.overlay.visible,"a card answers a mouse click: one card, the clicked one")
	press(KEY_ESCAPE)
	check(run.state.paused and run.modal_kind == "pause","the panel opens again after the draw")
	press(KEY_ESCAPE)
	run.state.xp = run.state.next_xp; run.state._check_level(); await frames()
	run.card_age = 10.0; run.reveal_all_cards(); run._update_hud()
	wanted = String(run.state.cards[2].id)
	var before := int(run.state.owned.get(wanted,0))
	var total := 0
	for count: int in run.state.owned.values(): total += count
	press(KEY_3); press(KEY_3); press(KEY_ENTER)
	var after := 0
	for count: int in run.state.owned.values(): after += count
	check(run.state.cards.is_empty() and int(run.state.owned[wanted]) == before + 1 and after == total + 1 and run.modal_kind == "","the number key picks one card; repeats and ENTER find nothing left")
	# Special draw (every tenth level, replaces the luck roulette): reveal by click, then pick.
	run.state.queue_special_draw(); await frames()
	check(run.state.special_draw and run.modal_kind == "cards" and run.card_buttons.size() == 3 and fits(run.modal_column),"fixture: special draw (an ordinary face-down draw), on screen")
	total = after
	for pick in 3:
		run.card_age = 10.0; run.reveal_all_cards(); run._update_hud(); await frames()
		click(run.card_buttons[0]); await frames()
	after = 0
	for count: int in run.state.owned.values(): after += count
	check(run.state.cards.is_empty() and after >= total + 3 and run.modal_kind == "" and not run.state.paused,"the special draw applies all three picks")

	# ---------------------------------------------------------------- Chest
	check(run.state.open_chest(0) and run.modal_kind == "cards" and run.state.chest_choices,"fixture: a chest is open")
	await frames()
	check(fits(run.modal_column),"the chest choice is on screen")
	for code: Key in [KEY_Q,KEY_TAB]: press(code)
	check(run.modal_kind == "cards" and run.state.chest_selected == -1 and not run.state.paused,"give-up and tab keys do nothing on the chest")
	click(run.card_buttons[1]); await frames()
	check(run.state.chest_selected == 1 and is_instance_valid(run.chest_confirm_button) and run.chest_confirm_button.disabled and fits(run.modal_column),"a chest card answers a mouse click; confirm waits for the reveal")
	click(run.chest_confirm_button); press(KEY_ENTER); press(KEY_SPACE); press(KEY_1)
	check(run.state.chest_choices and run.state.chest_selected == 1 and run.modal_kind == "cards","nothing confirms or changes the choice during the reveal")
	run.state.chest_reveal_timer = 5.0; run._update_hud()
	wanted = String(run.state.cards[1].id)
	before = int(run.state.owned.get(wanted,0))
	click(run.chest_confirm_button); await frames()
	check(run.state.cards.is_empty() and int(run.state.owned[wanted]) == before + 1 and run.modal_kind == "" and not run.overlay.visible,"the confirm button answers a mouse click")

	# ---------------------------------------------------------------- Special chest
	check(run.state.open_chest(7) and run.state.special_draw and run.modal_kind == "cards","fixture: a special chest is open")
	await frames()
	check(fits(run.modal_column),"the special chest is on screen")
	for code: Key in [KEY_Q,KEY_ENTER,KEY_SPACE,KEY_1]: press(code)
	click(run.card_buttons[0])
	check(run.state.special_picks == 0 and run.modal_kind == "cards" and not run.state.paused,"nothing acts while the special cards are being revealed")
	for pick in 3:
		run.card_age = 10.0; run.reveal_all_cards(); run._update_hud(); await frames()
		click(run.card_buttons[0]); await frames()
	check(not run.state.special_draw and run.state.cards.is_empty() and run.modal_kind == "" and not run.overlay.visible and not run.state.paused,"three special picks close the draw and the game goes on")

	# ---------------------------------------------------------------- Death sequence and result
	run.state.start_death()
	for code: Key in [KEY_ESCAPE,KEY_P,KEY_H,KEY_Q,KEY_ENTER,KEY_TAB,KEY_1]: press(code)
	click(hud_pause); click_at(Vector2(640,400))
	check(run.state.dying and run.modal_kind == "" and not run.state.paused and not run.overlay.visible,"input is locked during the death sequence")
	for i in 400:
		if run.state.over: break
		run._physics_process(0.1)
	await frames()
	check(run.state.over and run.modal_kind == "result" and not run.death_fade.visible and find_button(run.modal_column,"기록 입력").has_focus(),"the death sequence ends on the result with focus on the record button")
	check(fits(run.modal_column),"the badge report is on screen")
	for code: Key in [KEY_ESCAPE,KEY_P,KEY_H,KEY_Q,KEY_1,KEY_R]: press(code)
	check(run.modal_kind == "result" and run.result.page == "stats" and run.state.over,"panel keys do nothing on the result")
	click(find_button(run.modal_column,"상세 통계")); await frames()
	check(run.result.tab == 1 and fits(run.modal_column),"the statistics tab answers a mouse click and is on screen")
	press(KEY_TAB); press(KEY_LEFT)
	check(run.result.tab == 1 and run.result.page == "stats","TAB and LEFT each switch the tab once")
	# The arrow that was held when the ship died must not turn ENTER into "leave without a record".
	hold(KEY_DOWN,4); press(KEY_DOWN)
	check(focus_within(run.modal_column),"focus stays inside the report")
	current_scene = run
	press(KEY_ENTER); await frames()
	check(run.result.page == "identity" and current_scene == run and focus_owner() == run.result_input,"ENTER always opens the record entry; the field has focus")
	check(fits(run.modal_column),"the record entry is on screen")
	# Record entry with real keys and clicks.
	type_text("12a"); await process_frame # LineEdit reports typed text at the end of the frame.
	type_text("345"); await process_frame
	check(run.result_input.text == "12345","the ID field takes digits typed right away")
	run.result.last_submit = -1000.0 # A person needs longer than the 0.25 s double-ENTER guard.
	press(KEY_ENTER); await frames()
	check(run.result.input_stage == "name" and not run.result.saved and run.result.message == "" and focus_owner() == run.result_input,"one ENTER moves to the name once")
	run.result.last_submit = -1000.0
	press(KEY_ENTER); await frames()
	check(run.result.input_stage == "name" and not run.result.saved and run.result.message == "이름을 입력해주세요.","an empty name is refused with a message")
	press(KEY_ESCAPE); await frames()
	type_text("Gate"); await process_frame
	check(run.result.page == "identity" and run.result_input.is_editing() and run.result_input.text == "Gate","ESC does not leave the entry or stop typing")
	run.result.last_submit = -1000.0
	click(find_button(run.modal_column,"저장")); await frames()
	check(run.result.saved and run.result.page == "stats" and run.result.message.begins_with("기록 저장 완료") and Store.new(app.score_store_path).load_rows().size() == 1,"the save button answers a mouse click and stores one record")
	check(fits(run.modal_column) and find_button(run.modal_column,"메인 메뉴").has_focus(),"the saved report is on screen with focus on the menu button")
	run.result.last_submit = -1000.0
	key(KEY_ENTER,true); await frames(); key(KEY_ENTER,false); await frames()
	check(started_scene() == "MainMenu" and Store.new(app.score_store_path).load_rows().size() == 1,"ENTER returns to the menu and does not start a new game there")
	drop_scene(); await frames()
	# Leaving without a record, by mouse.
	run = new_run(); await frames()
	current_scene = run
	run.state.finish(); await frames()
	click(find_button(run.modal_column,"기록 입력")); await frames()
	check(run.result.page == "identity","the record button answers a mouse click")
	type_text("54321"); await process_frame
	run.result.last_submit = -1000.0
	click(find_button(run.modal_column,"다음")); await frames()
	check(run.result.input_stage == "name","the next button answers a mouse click")
	run.queue_free(); current_scene = null; await frames()
	run = new_run(); await frames()
	current_scene = run
	run.state.finish(); await frames()
	click(find_button(run.modal_column,"기록 없이 메인 메뉴")); await frames()
	check(started_scene() == "MainMenu","the leave-without-record button answers a mouse click")
	drop_scene(); await frames()
	run = new_run(); await frames()
	current_scene = run
	run.state.finish(); await frames()
	click(find_button(run.modal_column,"기록 없이 다시 출격")); await frames()
	check(started_scene() == "Run" and current_scene != run and not current_scene.state.over,"the fly-again button answers a mouse click")
	drop_scene(); await frames()
	check(Store.new(app.score_store_path).load_rows().size() == 1,"leaving without a record stores nothing")

	# ---------------------------------------------------------------- Worst-case layout and list content
	run = new_run(); await frames()
	for definition: Dictionary in catalog.meteors: run.state.discovered[int(definition.id)] = true
	for card: Dictionary in run.state.pool: run.state.owned[card.id] = int(card.cap)
	var all_fit := true
	for tab in Info.TABS.size():
		run._show_panel(tab); await frames()
		all_fit = all_fit and fits(run.modal_column)
	check(all_fit,"every tab fits with every meteor discovered and every card owned")
	run._show_panel(Info.METEORS); await frames()
	var codex_book: Control = run.panel.book
	check(codex_book.entries.all(func(e: Dictionary) -> bool: return e.name != "???") and fits(codex_book) and codex_book.page.size.x > 300.0,"the full meteor codex shows every name and fits")
	var boss_fits := true
	for id in [13, 14, 26, 23]:
		codex_book.select_id(id); await frames()
		boss_fits = boss_fits and fits(codex_book.page)
	check(boss_fits,"the page of the longest meteor texts stays inside the screen")
	run._resume(); run.state.owned.clear()
	var longest: Array = run.state.pool.duplicate()
	longest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.description).length() + String(a.name).length() > String(b.description).length() + String(b.name).length())
	var shown: Array[Dictionary] = []
	for i in 3: shown.append(longest[i])
	run.state.cards = shown; run._show_cards(); await frames()
	check(fits(run.modal_column),"the three cards with the longest text fit")
	var special_fit := true
	for start in maxi(1,run.state.special_pool.size() - 2):
		shown = []
		for i in mini(3,run.state.special_pool.size()): shown.append(run.state.special_pool[start + i])
		run.state.cards = shown; run.state.special_draw = true; run.state.chest_choices = true
		run._show_cards(); await frames()
		special_fit = special_fit and fits(run.modal_column)
	check(special_fit,"every special card fits")
	run.queue_free(); await frames()
	var ship: RefCounted = load("res://scripts/core/run_state.gd").new(); ship.setup(catalog,6401)
	check(Info.stat_lines(ship).has("경험치 수집  100 (+0%)"),"base pickup range as in the source ('g' format)")
	ship.stats.magnet = 0.105
	check(Info.stat_lines(ship).has("경험치 수집  110.5 (+10.5%)"),"a fractional pickup bonus is not rounded away")
	ship.stats.magnet = 0.105 + 0.336 + 0.472
	check(Info.stat_lines(ship).has("경험치 수집  191.3 (+91.3%)"),"stacked pickup bonuses keep the source format")

	# ---------------------------------------------------------------- Settings file
	var path := work.path_join("settings.json")
	app.settings_path = path; app.load_settings()
	check(app.discovered.is_empty() and not FileAccess.file_exists(path),"a missing file loads as empty and is not created by loading")
	check(app.remember_discovered({}) and not FileAccess.file_exists(path),"nothing new: nothing is written")
	check(app.remember_discovered({2:true}) and JSON.parse_string(file_text(path)) == {"discovered":[2.0]},"the first discovery creates the file")
	var compact := "{\"discovered\":[2],\"x\":1}" # A rewrite would come back indented.
	write_text(path,compact)
	check(app.remember_discovered({2:true}) and file_text(path) == compact,"a known discovery does not rewrite the file")
	write_text(path,"{\"master\": 0.4, \"nested\": {\"list\": [1, \"two\", null]}, \"discovered\": \"oops\"}")
	app.load_settings()
	check(app.discovered.is_empty(),"a discovered value of the wrong type is ignored")
	check(app.remember_discovered({1:true}),"and the next discovery is stored")
	var kept: Dictionary = JSON.parse_string(file_text(path))
	check(kept.discovered == [1.0] and kept.master == 0.4 and kept.nested == {"list":[1.0,"two",null]},"unknown keys, nested ones too, are kept")
	write_text(path,"[1, 2, 3]")
	app.load_settings()
	check(app.discovered.is_empty(),"a file that is not an object loads as empty")
	write_text(path,"{\"discovered\": [true, null, [1], {\"a\": 1}, 1e20, -0.0, %d, %d]}" % [catalog.meteors.size() - 1, catalog.meteors.size()])
	app.load_settings()
	var loaded: Array = app.discovered.keys(); loaded.sort()
	check(loaded == [0,catalog.meteors.size() - 1],"only whole numbers inside the meteor table are loaded")
	write_text(path,"")
	app.load_settings()
	check(app.discovered.is_empty(),"an empty file loads as empty")
	# A failed write is retried by the next call even when nothing new was found.
	app.settings_path = work.path_join("no-such-folder").path_join("settings.json"); app.load_settings()
	check(not app.remember_discovered({4:true}) and app.discovered.has(4),"a failed write is reported and kept in memory")
	app.settings_path = path
	check(app.remember_discovered({}) and JSON.parse_string(file_text(path)) == {"discovered":[4.0]},"the next call stores what the failed write left behind")
	check(not FileAccess.file_exists(work.path_join("settings.tmp")),"no temporary file is left")
	# A whole run with the default headless path writes nowhere.
	app.settings_path = ""; app.load_settings()
	run = new_run(); await frames()
	run.state.discovered[7] = true
	press(KEY_ESCAPE); press(KEY_Q); press(KEY_Q)
	check(run.state.over and app.discovered.has(7) and JSON.parse_string(file_text(path)) == {"discovered":[4.0]},"without a path the discovery stays in memory")
	run.queue_free(); await frames()

	app.settings_path = ""; app.load_settings()
	for file: String in DirAccess.get_files_at(work): DirAccess.remove_absolute(work.path_join(file))
	DirAccess.remove_absolute(work)
	check(not DirAccess.dir_exists_absolute(work),"temporary test directory removed")
	check(real_settings == file_text("user://settings.json"),"the real settings file is untouched")
	check(real_scores == file_text("user://scores.json"),"the real score file is untouched")
	print("UI_INPUT_GATE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
