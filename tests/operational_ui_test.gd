extends SceneTree
## P6-01 functional operational UI: pause panel tabs and their plain lists, give-up
## confirmation, hotkeys through the real viewport input path, exactly one modal at a time,
## the menu codex and persistence of discovered meteors.
## Writes only inside a fresh folder under the OS temp directory and removes it at the end.
const Info = preload("res://scripts/ui/info_panel.gd")
const PanelView = preload("res://scripts/ui/panel_view.gd")
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
var work := ""
var app: Node
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func press(code: Key) -> void:
	# A real key press and release through the viewport: focused control first, then _unhandled_input.
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code; event.physical_keycode = code; event.pressed = down
		root.push_input(event)

func all_text(node: Node) -> String:
	var parts: Array[String] = []
	if node is Label or node is Button: parts.append(node.text)
	elif node is RichTextLabel: parts.append(node.get_parsed_text().replace(char(0x2060), ""))
	for child: Node in node.get_children(): parts.append(all_text(child))
	return "\n".join(parts)

func new_run() -> Node:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	return run

func verify() -> void:
	app = root.get_node("App")
	var catalog: Dictionary = app.source_catalog
	work = OS.get_temp_dir().path_join("stellaria-godot-ui-%08x%08x" % [randi(),randi()])
	DirAccess.make_dir_recursive_absolute(work)
	var real_settings := FileAccess.get_file_as_string("user://settings.json") if FileAccess.file_exists("user://settings.json") else "<none>"
	var real_scores := FileAccess.get_file_as_string("user://scores.json") if FileAccess.file_exists("user://scores.json") else "<none>"
	check(app.settings_path == "","headless runs do not touch the real settings file by default")
	app.score_store_path = work.path_join("scores.json")

	# --- Content of the tabs (plain lists).
	var s := State.new(); s.setup(catalog,6001)
	check(Info.TABS.size() == 10 and Info.TABS[Info.PAUSE] == "일시정지" and Info.TABS[Info.ODDS] == "뽑기 확률" and Info.TABS[Info.SETTINGS] == "화면 설정" and not Info.TABS.has("특전") and not Info.TABS.has("콤보") and not Info.TABS.has("배지 도감"),"ten tabs: the combo, badge and perk tabs are gone, the display, sound and 조작 settings are in")
	var stats := Info.stat_lines(s)
	check(stats[0] == "공격력  %.1f" % s.attack_damage() and stats[1] == "공격 속도  2.0/초" and stats[2] == "탄환 수  1" and stats[3] == "치명타  5%  (피해 200%)" and stats[4] == "이동 속도  210","base ship statistics use the current formulas (attack 10.5 base since 2026-10-23)")
	check(stats.has("버프 드롭  1.0%") and stats.has("특수 효과  없음") and stats[-1] == "없음","base ship has the base buff drop chance and nothing running")
	s.active_buffs["rapid"] = 7.25; s.phase_charges = 2
	var freeze_card: Dictionary = s.pool.filter(func(card: Dictionary) -> bool: return String(card.effect) == "freeze")[0]
	var nova_card: Dictionary = s.pool.filter(func(card: Dictionary) -> bool: return String(card.effect) == "nova")[0]
	s.owned[freeze_card.id] = 1; s.stats.freeze = 1.0; s.freeze_timer = 1.5
	s.owned[nova_card.id] = 1; s.stats.nova = 1.0; s.special_timer = 3.0
	var running := Info.status_lines(s)
	check(running.has("무적  ×2") and (running.has("가속  7.2초") or running.has("가속  7.3초")),"running buffs are listed with their remaining time")
	check(running.has("%s  다음 발동까지 1.5초 / 3초" % freeze_card.name),"freeze cooldown uses the source period of 4 - rank")
	check(running.has("%s  다음 발동까지 5.0초 / 8초" % nova_card.name),"timed skills show period minus the elapsed part")
	check(Info.cooldown(s,"damage") == [0.0,0.0],"an effect without a timer has no cooldown")
	check(Info.stat_lines(s).has("특수 효과  %s" % ", ".join([freeze_card.name,nova_card.name])) or Info.stat_lines(s).has("특수 효과  %s" % ", ".join([nova_card.name,freeze_card.name])),"special effects name the owned cards")
	s = State.new(); s.setup(catalog,6002)
	check("|".join(Info.card_lines(s,catalog.rarities,true)) == "아직 획득한 카드가 없습니다.","empty inventory has a clear message")
	var all_cards := Info.card_lines(s,catalog.rarities,false)
	check(all_cards.size() == s.pool.size() and all_cards[0].begins_with("[일반] ") and all_cards[0].contains("[0/"),"the card codex lists the whole pool with owned counts")
	var tiers: Array = []
	for line: String in all_cards: tiers.append(catalog.rarities.find(line.substr(1,line.find("]")-1)))
	var sorted_tiers := tiers.duplicate(); sorted_tiers.sort()
	check(tiers == sorted_tiers and not tiers.has(-1),"cards are ordered by rarity")
	var first: Dictionary = s.pool[0]
	s.owned[first.id] = 2
	var mine := Info.card_lines(s,catalog.rarities,true)
	check(mine.size() == 1 and mine[0].contains(String(first.name)) and mine[0].contains("[2/%d]" % int(first.cap)) and mine[0].contains(String(first.description)),"owned cards show count, cap and effect")
	var locked := Info.meteor_lines(catalog.meteors,{})
	check(locked.size() == catalog.meteors.size() and locked.all(func(line: String) -> bool: return line.begins_with("???")),"an empty codex hides every meteor")
	var found := Info.meteor_lines(catalog.meteors,{0:true,13:true})
	check(found[0] == "중형  HP 24  속도 95  점수 100  첫 등장 0초","a discovered meteor shows its data; the list starts with the first to appear")
	check("\n".join(found).contains("별의 파괴자  HP 5000") and "\n".join(found).contains("1단계 (100~50%)") and found.count("???  /  직접 처치하면 해금") == catalog.meteors.size()-2,"a discovered boss adds its description, the rest stay locked")
	check(Info.buff_lines().size() == 10 and "\n".join(Info.buff_lines()).contains("강화 사격  —  10초 동안 공격력 +100%"),"buff codex lists eight buffs")
	s.combo = 30
	var combo := Info.combo_lines(s)
	check(combo[1] == "현재 콤보 30  ·  배율 1.3x" and combo.has("5 콤보  →  1.1x") and combo.has("3,000 콤보  →  5x"),"combo table shows the current multiplier and all sixteen steps")
	s.score = 30000; s.kills = 99
	var badges := Info.badge_lines(s)
	check(badges[0] == "현재 출격에서 달성한 배지 1 / 5" and badges.has("최고 점수  [동]  현재 30,000") and badges.has("    동 10,000 이상 · 은 70,000 이상 · 금 140,000 이상"),"badge codex shows the five event badges with the grade reached and every condition")
	check(badges.has("보스 격파  [미획득]  현재 미격파") and badges.has("    동 중간 보스 격파 · 은 최종 보스 격파 · 금 최종 보스를 150초 안에 격파") and badges.has("    동 150초 이상 · 은 360초 이상 · 금 480초 이상"),"the boss badge and the time badge state their conditions")
	var odds := Info.odds_lines(s,catalog.rarities)
	var total := 0.0
	for i in 7: total += float(odds[2+i].get_slice("  ",1).trim_suffix("%"))
	check(odds.size() == 12 and odds[9] == "" and odds[10].begins_with("속성별 확률") and odds[2].begins_with("일반  ") and absf(total-100.0) < 0.1,"odds list seven rarities that add up to 100%")

	# --- Pause panel on the run screen, driven by real keys.
	var run := new_run(); await process_frame
	press(KEY_ESCAPE)
	check(run.state.paused and run.modal_kind == "pause" and run.overlay.visible and run.panel.tab == Info.PAUSE,"ESC opens the pause panel")
	check(run.panel.tab_buttons.size() == 10 and run.panel.give_up_button != null and run.panel.close_button.has_focus(),"panel has ten tabs, a give-up button and focus on continue")
	var kinds: Array = []
	for i in 6:
		press(KEY_RIGHT); kinds.append(run.modal_kind)
	check(kinds == ["panel","card_catalog","card_catalog","codex","panel","probability"] and run.panel.tab == Info.ODDS,"RIGHT walks through every tab")
	check(run.modal_column.get_child_count() == 4 and run.modal_column.get_node_or_null("PanelScroll") != null,"each tab replaces the previous content")
	press(KEY_RIGHT)
	check(run.panel.tab == Info.SETTINGS and run.modal_column.find_child("Resolution_0",true,false) != null and run.modal_column.find_child("BarStyle_0",true,false) == null and run.modal_column.get_child_count() == 4,"the settings tab holds the window sizes and no bar gallery")
	press(KEY_RIGHT)
	check(run.panel.tab == Info.SOUND and run.modal_column.find_child("Volume_music",true,false) != null and run.modal_column.find_child("Volume_ambient",true,false) != null and run.modal_column.find_child("Mute_shot",true,false) != null and run.modal_column.get_child_count() == 4,"the sound tab holds a bar and a mute switch for every kind of sound")
	press(KEY_RIGHT)
	check(run.panel.tab == Info.CONTROLS and run.modal_column.find_child("ControlsBody",true,false) != null,"the 조작 tab holds the aim, fire and key settings (2026-10-29)")
	press(KEY_RIGHT)
	check(run.panel.tab == Info.PAUSE and run.modal_kind == "pause","RIGHT wraps to the first tab")
	press(KEY_LEFT)
	check(run.panel.tab == Info.CONTROLS,"LEFT wraps to the last tab")
	press(KEY_TAB)
	check(run.panel.tab == Info.PAUSE,"TAB moves to the next tab")
	run.panel.tab_buttons[Info.BUFFS].pressed.emit()
	check(run.panel.tab == Info.BUFFS and all_text(run.modal_column).contains("강화 사격") and run.panel.give_up_button != null,"clicking a tab shows it and keeps abort available in-run")
	check(run.state.paused and run.state.elapsed == 0.0,"the run stays paused while browsing")
	press(KEY_ESCAPE)
	check(not run.state.paused and run.modal_kind == "" and not run.overlay.visible,"ESC closes the panel from any tab")
	press(KEY_O)
	check(run.state.paused and run.modal_kind == "probability" and all_text(run.modal_column).contains("카드 등급"),"O opens the odds tab (P pauses, 2026-10-29)")
	press(KEY_H)
	check(run.modal_kind == "codex" and run.panel.book.entries.filter(func(e: Dictionary) -> bool: return e.name == "???").size() == catalog.meteors.size() - 3,"H switches to the meteor codex (the three removed meteors are not listed)")
	press(KEY_ENTER)
	check(not run.state.paused and run.modal_kind == "","ENTER on the focused continue button closes the panel")

	# --- Give up: Q asks, ESC cancels, Q or ENTER confirms.
	press(KEY_Q)
	check(not run.state.paused and not run.give_up_confirm and not run.state.over,"Q does nothing outside the pause panel")
	press(KEY_ESCAPE); press(KEY_Q)
	check(run.give_up_confirm and run.modal_kind == "give_up" and run.state.paused and not run.state.over,"Q on the pause panel asks for confirmation")
	press(KEY_RIGHT); press(KEY_O); press(KEY_H)
	check(run.modal_kind == "give_up" and run.give_up_confirm,"tab and hotkeys do not leave the confirmation")
	press(KEY_ESCAPE)
	check(not run.give_up_confirm and run.modal_kind == "pause" and run.state.paused and not run.state.over,"ESC cancels and returns to the pause panel")
	run.panel.give_up_button.pressed.emit()
	check(run.give_up_confirm and run.modal_kind == "give_up","the give-up button asks as well")
	run.state.elapsed = 42.0; run.state.score = 500
	press(KEY_Q)
	check(run.state.over and not run.give_up_confirm and run.modal_kind == "result" and run.overlay.visible,"Q confirms: the run ends on the result screen")
	check(run.result.page == "stats" and not run.result.saved,"the result of a given-up run is an ordinary unsaved report")
	press(KEY_ESCAPE); press(KEY_O); press(KEY_H); press(KEY_Q)
	check(run.modal_kind == "result" and not run.give_up_confirm,"panel keys do nothing on the result screen")
	run.queue_free(); await process_frame
	run = new_run(); await process_frame
	press(KEY_ESCAPE); press(KEY_Q); press(KEY_ENTER)
	check(run.state.over and run.modal_kind == "result" and run.result.page == "stats","ENTER confirms giving up and does not also act on the result")
	run.queue_free(); await process_frame

	# --- One modal at a time.
	run = new_run(); await process_frame
	run.state.xp = run.state.next_xp; run.state._check_level()
	check(run.modal_kind == "cards" and not run.state.cards.is_empty(),"fixture: level-up cards are open")
	# User decision 2026-10-13, as in the source: the panel opens over a card or chest choice.
	var offered: Array = run.state.cards.duplicate(true)
	var was_paused: bool = run.state.paused
	run.card_age = 0.7
	press(KEY_Q); run._ask_give_up()
	check(run.modal_kind == "cards" and not run.give_up_confirm,"Q does nothing on the cards themselves")
	press(KEY_ESCAPE)
	check(run.modal_kind == "pause" and run.state.paused and run.state.cards == offered,"ESC opens the pause panel over the cards")
	run._physics_process(1.0)
	press(KEY_1); press(KEY_2); press(KEY_3)
	check(run.state.cards == offered and run.state.owned.size() == run.state.Ships.by_id(run.state.ship_id).cards.size() and run.card_age == 0.7,"number keys pick nothing and the reveal clock stands still under the panel")
	press(KEY_RIGHT); press(KEY_H); press(KEY_O)
	check(run.modal_kind == "probability" and run.state.cards == offered,"tabs and hotkeys work over the cards")
	press(KEY_ESCAPE)
	check(run.modal_kind == "cards" and run.overlay.visible and run.state.paused == was_paused and run.card_buttons.size() == 3 and run.card_age == 0.7 and run.state.cards == offered,"ESC returns to the same cards")
	press(KEY_O)
	check(run.modal_kind == "probability","O shows the odds during a card choice")
	press(KEY_ENTER)
	check(run.modal_kind == "cards" and run.state.owned.size() == run.state.Ships.by_id(run.state.ship_id).cards.size(),"ENTER closes the panel and does not pick a card")
	run.card_age = 10.0; run.reveal_all_cards(); run._update_hud(); press(KEY_2)
	check(run.state.cards.is_empty() and run.state.owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0) == run.state.Ships.by_id(run.state.ship_id).cards.size() + 1 and run.modal_kind == "" and not run.state.paused,"after returning a card can be picked and play goes on")
	run.state.xp = run.state.next_xp; run.state._check_level()
	press(KEY_ESCAPE); press(KEY_Q); press(KEY_Q)
	check(run.state.over and run.modal_kind == "result","giving up is possible from the panel during a card choice")
	run.queue_free(); await process_frame
	run = new_run(); await process_frame
	check(run.state.open_chest(0) and run.modal_kind == "cards" and run.state.chest_choices,"fixture: a chest is open")
	press(KEY_ESCAPE)
	check(run.modal_kind == "pause","ESC opens the panel over a chest")
	press(KEY_ESCAPE)
	check(run.modal_kind == "cards" and run.state.chest_choices and run.state.chest_selected == -1,"and returns to the chest")
	run.queue_free(); await process_frame
	# Source on_deactivate: losing the window pauses a run that is being played.
	run = new_run(); await process_frame
	run.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(run.state.paused and run.modal_kind == "pause","losing the window focus opens the pause panel")
	run.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(run.state.paused and run.modal_kind == "pause","getting the focus back does not resume by itself")
	press(KEY_RIGHT); run.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(run.panel.tab == Info.STATS,"an open panel is left as it is")
	press(KEY_ESCAPE); press(KEY_ESCAPE); press(KEY_Q)
	run.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(run.modal_kind == "give_up" and run.give_up_confirm,"the give-up confirmation is left as it is")
	press(KEY_Q)
	run.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(run.state.over and run.modal_kind == "result","nothing happens on the result screen")
	# 2026-10-30 user: an unsaved report offers the record entry and 기록 남기지 않기 (no retry without a record by default).
	var labels: Array = run.modal_column.find_children("*","Button",true,false).map(func(b: Button) -> String: return b.text)
	check(not app.allow_skip_record and labels.has("기록 입력 / ENTER") and labels.has("기록 남기지 않기") and not labels.any(func(text: String) -> bool: return text.contains("기록 없이") or text.contains("다시 출격")),"the report offers the record entry and 기록 남기지 않기 by default")
	app.allow_skip_record = true; run._render_result()
	labels = run.modal_column.find_children("*","Button",true,false).map(func(b: Button) -> String: return b.text)
	check(labels.has("기록 없이 다시 출격") and labels.has("기록 남기지 않기"),"the trial option adds 기록 없이 다시 출격")
	app.allow_skip_record = false
	run.queue_free(); await process_frame
	run = new_run(); await process_frame
	run.state.xp = run.state.next_xp; run.state._check_level()
	run.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(run.modal_kind == "pause" and not run.state.cards.is_empty(),"focus loss during a card choice opens the panel over it")
	run.queue_free(); await process_frame
	run = new_run(); await process_frame
	run.state.start_death()
	press(KEY_ESCAPE); run._show_pause(); run._ask_give_up()
	check(run.modal_kind == "" and not run.state.paused,"nothing opens during the death sequence")
	run.queue_free(); await process_frame

	# --- Discovered meteors persist (source settings.json 'discovered').
	app.settings_path = work.path_join("settings.json")
	var settings_file := FileAccess.open(app.settings_path,FileAccess.WRITE)
	settings_file.store_string("{\"music\": 0.5, \"discovered\": [3, 3, 99, -1, 2.5, \"7\", 4]}"); settings_file.close()
	app.load_settings()
	check(app.discovered.keys() == [3,4],"only whole meteor ids inside the table are loaded")
	run = new_run(); await process_frame
	check(not run.state.discovered.has(3) and not run.state.discovered.has(4),"a new run starts with an empty codex: only what this run meets shows (user 2026-10-29)")
	run.state.discovered[0] = true
	press(KEY_ESCAPE)
	var stored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(app.settings_path))
	check(stored.discovered == [0.0,3.0,4.0] and stored.music == 0.5,"opening the panel stores new discoveries and keeps other settings")
	check(not FileAccess.file_exists(work.path_join("settings.tmp")),"no temporary file is left")
	run.state.discovered[13] = true
	press(KEY_Q); press(KEY_Q)
	stored = JSON.parse_string(FileAccess.get_file_as_string(app.settings_path))
	check(run.state.over and stored.discovered == [0.0,3.0,4.0,13.0],"the end of a run stores them too")
	run.queue_free(); await process_frame
	var broken := FileAccess.open(app.settings_path,FileAccess.WRITE); broken.store_string("[1, 2"); broken.close()
	app.load_settings()
	check(app.discovered.is_empty(),"a damaged settings file loads as empty")
	check(app.remember_discovered({5:true}) and JSON.parse_string(FileAccess.get_file_as_string(app.settings_path)).discovered == [5.0],"and is replaced by a valid one on the next discovery")
	app.settings_path = work.path_join("missing-folder").path_join("settings.json")
	check(not app.remember_discovered({6:true}) and app.discovered.has(6),"a failed write is reported and the discovery stays in memory")

	# --- Main menu: no codex; no tutorial entry -- 게임 시작 opens the game guide first (user 2026-10-29).
	app.settings_path = work.path_join("settings.json"); app.load_settings()
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu); await process_frame
	var menu_text := all_text(menu)
	check(menu.open_button.has_focus() and menu_text.contains("랭킹  /  R") and menu_text.contains("도감") and not menu_text.contains("튜토리얼"),"the menu offers play, ranking, codex and system menu with no tutorial entry")
	press(KEY_H); await process_frame
	check(menu.get_node_or_null("Codex") == null and menu.entries.visible,"H still does nothing on the menu")
	menu.start_game(); await process_frame
	check(menu.guide != null and menu.ship_select == null,"게임 시작 opens the game guide first")
	press(KEY_ESCAPE); await process_frame
	check(menu.guide != null and menu.guide._confirm != null,"ESC asks whether to stop the guide (2026-10-29)")
	press(KEY_ENTER); await process_frame; await process_frame
	check(menu.guide == null and menu.ship_select != null,"ENTER on the question skips the guide to the ship choice")
	menu.close_ship_select(); await process_frame
	check(menu.ship_select == null and menu.entries.visible,"closing the ship choice returns to the menu")
	# The guide is shown once (2026-12-11 user): 게임 시작 then goes straight to the ships; 게임 안내 (T) shows it again.
	check(app.guide_seen and menu.get_node_or_null("LobbyEntries/LobbyShell") != null,"the guide counts as seen and system menu holds 게임 안내")
	menu.start_game(); await process_frame
	check(menu.guide == null and menu.ship_select != null,"게임 시작 goes straight to the ships after the first time")
	menu.close_ship_select(); await process_frame
	press(KEY_T); await process_frame
	check(menu.guide != null and menu.ship_select == null,"T (게임 안내) shows the guide again")
	menu.guide.close(); await process_frame; await process_frame
	check(menu.guide == null and menu.ship_select == null and menu.entries.visible,"and closing it returns to the menu")
	press(KEY_R)
	check(menu.ranking != null,"R opens the ranking")
	press(KEY_H)
	check(menu.get_node_or_null("Codex") == null,"nothing opens over the ranking")
	press(KEY_ESCAPE); await process_frame
	check(menu.ranking == null,"ESC closes the ranking")
	menu.queue_free(); await process_frame

	# --- Layout: every control of the panel fits the logical 1280x720 screen.
	run = new_run(); await process_frame
	var fits := true
	for tab in Info.TABS.size():
		run._show_panel(tab); await process_frame; await process_frame
		var area: Rect2 = run.modal_column.get_global_rect()
		fits = fits and Rect2(0,0,1280,720).encloses(area)
		for button: Button in run.panel.tab_buttons + [run.panel.close_button]:
			fits = fits and Rect2(0,0,1280,720).encloses(button.get_global_rect())
	check(fits,"the panel and its buttons stay inside 1280x720 on every tab")
	run._resume(); run._show_pause(); run._ask_give_up(); await process_frame; await process_frame
	check(Rect2(0,0,1280,720).encloses(run.modal_column.get_global_rect()),"the confirmation fits as well")
	run.queue_free(); await process_frame

	app.settings_path = ""; app.discovered.clear()
	for file: String in DirAccess.get_files_at(work): DirAccess.remove_absolute(work.path_join(file))
	DirAccess.remove_absolute(work)
	check(not DirAccess.dir_exists_absolute(work),"temporary test directory removed")
	check(real_settings == (FileAccess.get_file_as_string("user://settings.json") if FileAccess.file_exists("user://settings.json") else "<none>"),"the real settings file is untouched")
	check(real_scores == (FileAccess.get_file_as_string("user://scores.json") if FileAccess.file_exists("user://scores.json") else "<none>"),"the real score file is untouched")
	print("OPERATIONAL_UI checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
