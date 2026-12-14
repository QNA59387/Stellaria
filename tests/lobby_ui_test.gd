extends SceneTree
## P8-00/01: Headless UI verification for the D6 Mobile-Game-Style Lobby:
## bottom 5-tab bar (large elevated center Battle tab), all 5 tabs, modals, and 1280x720 containment.

const SCREEN := Rect2(0, 0, 1280, 720)
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const Chests = preload("res://scripts/meta/chests.gd")

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func _buttons(node: Node) -> Array[Button]:
	var out: Array[Button] = []
	if node is Button: out.append(node)
	if node is ScrollContainer: return out
	for c: Node in node.get_children(): out.append_array(_buttons(c))
	return out

func _all_fit(node: Control) -> bool:
	for b: Button in _buttons(node):
		if b.is_visible_in_tree() and not SCREEN.encloses(b.get_global_rect()):
			push_error("OUT OF SCREEN: %s rect=%s" % [b.text, b.get_global_rect()])
			return false
	return true

func verify() -> void:
	var app := root.get_node("App")
	MetaProfile.ensure(app.profile)
	app.profile["coins"] = 2500
	app.profile["gems"] = 900
	app.profile["tickets"] = 2
	app.unlock_all_ships = false
	MetaProgression.add_ship_xp(app.profile, "orion", 8000) # Lv.10+
	Chests.enqueue(app.profile, [{"tier": 4, "source": "최종 보스", "name": "전설 최종 보스 상자"}])

	var menu: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	check(menu.active_tab == 2, "lobby starts on center Battle tab (index 2)")
	check(_all_fit(menu.entries), "all visible Battle tab buttons fit inside 1280x720")

	# Verify center Battle nav tab is larger & elevated compared to side tabs
	var nav_left: Button = menu._nav_buttons[0]
	var nav_center: Button = menu._nav_buttons[2]
	check(nav_center.size.x > nav_left.size.x and nav_center.size.y > nav_left.size.y,
		"center Battle tab is larger than side nav tabs")
	check(nav_center.position.y < nav_left.position.y,
		"center Battle tab is visually elevated above side nav tabs")

	# Switch through all 5 tabs and verify fit & interactivity
	menu.switch_tab(0); await process_frame; await process_frame
	check(menu.active_tab == 0 and menu._tab_views.has(0), "Base Upgrades tab opens")
	check(_all_fit(menu.entries), "Base Upgrades tab fits inside 1280x720")
	var bu_tab: Control = menu._tab_views[0]
	var before_coins := int(app.profile.coins)
	bu_tab._on_draw_coin(); await process_frame
	check(int(app.profile.coins) < before_coins, "Base Upgrades random coin draw works in UI")
	bu_tab._open_prob_modal(); await process_frame
	check(bu_tab._prob_modal.visible, "Legal probability disclosure modal opens")
	bu_tab._prob_modal.hide()

	menu.switch_tab(1); await process_frame; await process_frame
	check(menu.active_tab == 1 and menu._tab_views.has(1), "Skill Tree tab opens")
	check(_all_fit(menu.entries), "Skill Tree tab fits inside 1280x720")
	var st_tab: Control = menu._tab_views[1]
	for bid: String in ["utility", "survival", "defense", "attack"]:
		st_tab.select_branch(bid); await process_frame
		check(st_tab._active_branch == bid and st_tab._node_rects.size() >= 10 and _all_fit(menu.entries),
			"Skill Tree vertical branch %s renders and fits (%d nodes)" % [bid, st_tab._node_rects.size()])

	menu.switch_tab(3); await process_frame; await process_frame
	check(menu.active_tab == 3 and menu._tab_views.has(3), "Hangar tab opens")
	check(_all_fit(menu.entries), "Hangar tab fits inside 1280x720")

	menu.switch_tab(4); await process_frame; await process_frame
	check(menu.active_tab == 4 and menu._tab_views.has(4), "Shop tab opens")
	check(_all_fit(menu.entries), "Shop tab fits inside 1280x720")
	var shop_tab: Control = menu._tab_views[4]
	for sub in [1, 2, 3, 0]:
		shop_tab.open_subtab(sub); await process_frame
		check(_all_fit(menu.entries), "Shop subtab %d fits inside 1280x720" % sub)

	# Return to Battle tab and open Chests & Achievements modals
	menu.switch_tab(2); await process_frame
	menu.open_chests(); await process_frame
	check(menu.chest_modal != null and _all_fit(menu.chest_modal), "Chests modal opens and fits inside 1280x720")
	menu.chest_modal.closed.emit(); await process_frame; await process_frame
	check(menu.chest_modal == null and menu.entries.visible, "Chests modal closes back to lobby")

	menu.open_achievements(); await process_frame
	check(menu.ach_modal != null and _all_fit(menu.ach_modal), "Achievements modal opens and fits inside 1280x720")
	menu.ach_modal.closed.emit(); await process_frame; await process_frame
	check(menu.ach_modal == null and menu.entries.visible, "Achievements modal closes back to lobby")

	menu.open_season_pass(); await process_frame
	check(menu.season_modal != null and _all_fit(menu.season_modal), "Season Pass 50-tier modal opens and fits inside 1280x720")
	menu.season_modal.open_tab(1); await process_frame
	check(_all_fit(menu.season_modal), "Season Pass Quests tab fits inside 1280x720")
	menu.season_modal.closed.emit(); await process_frame; await process_frame

	menu.open_bag(); await process_frame
	check(menu.bag_modal != null and _all_fit(menu.bag_modal), "Bag inventory modal opens and fits inside 1280x720")
	for bi in [1, 2, 3, 4, 0]:
		menu.bag_modal.select_tab(bi); await process_frame
		check(_all_fit(menu.bag_modal), "Bag tab %d renders and fits inside 1280x720" % bi)
	menu.bag_modal.closed.emit(); await process_frame; await process_frame
	check(menu.bag_modal == null, "Bag modal closes cleanly")

	menu.queue_free()
	app.unlock_all_ships = true
	print("LOBBY_UI checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
