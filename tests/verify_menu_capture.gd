extends SceneTree
## The main menu, the leaderboard (list, detail, admin), the ship selection and the display settings. Run in an off-screen window.
const Store = preload("res://scripts/meta/score_store.gd")
func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	for i in 3: await process_frame
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	if image != null: image.save_png("res://validation/%s.png" % name)

func capture() -> void:
	var prefix := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "mn"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var app: Node = root.get_node("App")
	app.score_store_path = "user://shots_scores.json"
	if FileAccess.file_exists(app.score_store_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(app.score_store_path))
	var store := Store.new(app.score_store_path)
	var names := ["12345 홍길동", "23456 김철수", "34567 이영희", "45678 박민수", "56789 최지우", "67890 정하늘", "11223 강다은", "22334 윤서준", "33445 임도현", "44556 한소희", "55667 오세훈", "66778 신유나"]
	for i in names.size():
		store.save(names[i], 120000 - i * 8300, 600.0 - i * 41.0, "id%d" % i, {"kills": 900 - i * 61, "max_combo": 300 - i * 19, "level": 30 - i, "ship": "orion", "mid_boss_time": 180.0 if i < 9 else null, "final_boss_time": 420.0 - i * 30.0 if i < 5 else null})
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await shot("%s-menu" % prefix)
	menu.open_ranking()
	await shot("%s-rank0" % prefix)
	menu.ranking.set_tab(1)
	await shot("%s-rank1" % prefix)
	menu.ranking.open_detail(menu.ranking.ranked()[0])
	await shot("%s-detail0" % prefix)
	menu.ranking.set_detail_tab(1)
	await shot("%s-detail1" % prefix)
	menu.ranking.close_detail()
	menu.ranking.request_admin()
	menu.ranking.submit_pin("1128")
	await shot("%s-admin" % prefix)
	menu.close_ranking()
	menu.start_game()
	await shot("%s-ship" % prefix)
	menu.close_ship_select()
	menu.open_display()
	await shot("%s-display" % prefix)
	print("CAPTURED")
	quit()
