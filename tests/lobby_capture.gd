extends SceneTree
## Visual capture script for the D6 Mobile-Game-Style Lobby (run via tests/Run-Hidden.ps1).

const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const Chests = preload("res://scripts/meta/chests.gd")
const Economy = preload("res://scripts/meta/economy.gd")

func _initialize() -> void: call_deferred("capture_all")

func _snap(path: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func capture_all() -> void:
	var app := root.get_node("App")
	app.fps_mode = "off"
	app.unlock_all_ships = false
	MetaProfile.ensure(app.profile)
	app.profile["coins"] = 2480
	app.profile["gems"] = 420
	app.profile["tickets"] = 2
	app.profile["account_level"] = 7
	app.profile["account_xp"] = 620
	Economy.grant_ship(app.profile, "flare")
	Economy.grant_ship(app.profile, "swift")
	MetaProgression.add_ship_xp(app.profile, "orion", 8500) # ~Lv.12 (SU4 unlocked, SU5 Lv.20 locked!)
	app.profile["base_upgrades"] = {"atk": 5, "rate": 4, "crit": 3, "hp": 6, "shield": 4, "coin_gain": 5}
	Chests.enqueue(app.profile, [
		{"tier": 4, "source": "최종 보스", "name": "전설 최종 보스 상자"},
		{"tier": 2, "source": "엘리트 침공", "name": "레어 엘리트 상자"},
	])

	var menu: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await _snap("res://validation/lobby_0_battle.png")

	menu.switch_tab(0)
	await _snap("res://validation/lobby_1_upgrades.png")

	menu.switch_tab(1)
	await _snap("res://validation/lobby_2_tree.png")

	menu.switch_tab(3)
	await _snap("res://validation/lobby_3_hangar.png")
	if menu._tab_views.has(3):
		menu._tab_views[3]._right_mode = 1
		menu._tab_views[3].refresh()
		await _snap("res://validation/lobby_6_hangar_traits.png")

	menu.switch_tab(4)
	await _snap("res://validation/lobby_4_shop.png")

	menu.switch_tab(2)
	menu.open_chests()
	await _snap("res://validation/lobby_5_chests.png")

	print("LOBBY_CAPTURE_OK")
	quit(0)
