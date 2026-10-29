extends SceneTree
## Pictures (not in the suite): an infected mine with the mini mines it lays; a mine zone drawn at 80 and at 150; 등급 상승 failing and
## breaking on level-up cards. Silent, no focus.
func _initialize() -> void: call_deferred("go")
func wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until: await process_frame
func shot(name: String, region: Rect2i = Rect2i()) -> void:
	await process_frame; await process_frame
	var img := root.get_texture().get_image()
	if region.size != Vector2i.ZERO: img = img.get_region(region)
	img.save_png("res://validation/%s.png" % name)
func go() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var app := root.get_node("App"); app.ask_start_upgrade = false
	var Special = load("res://scripts/combat/special_enemies.gd")
	# 1. infected mine laying mini mines
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await wait(0.4)
	var s = run.state
	s.spawning = false; s.enemies.clear(); s.invincible = 1e9; s.elapsed = 200.0
	s.player = Vector2(640, 600)
	var e: Dictionary = s.spawn_test_enemy(16, true)
	e.pos = Vector2(640, 300); e.entered = true; e.speed = 0.0
	await wait(4.5)
	e.speed = 0.0
	await shot("mine_minis", Rect2i(180, 0, 1560, 1000))
	# 2. a mine zone at 80 and at 150
	s.enemies.clear()
	s.mine_zones.clear()
	s.mine_zones.append({"pos": Vector2(420, 380), "age": 0.0, "burst": 0, "burst_at": 99.0, "damage": 0.0, "hits": 0})
	s.mine_zones.append({"pos": Vector2(860, 380), "age": 0.0, "burst": 0, "burst_at": 99.0, "damage": 0.0, "hits": 0, "radius": 150.0})
	var old: float = Special.MINE_RADIUS
	await wait(0.3)
	await shot("mine_zone_80", Rect2i(300, 300, 1400, 560))
	s.mine_zones.clear()
	# 3. 등급 상승 fail and break
	s.stats.special_upgrade = 3.0
	s.xp = s.next_xp
	await wait(2.5)
	for i in run.manual_reveals.size(): run.manual_reveals[i] = 0.0
	await wait(1.0)
	s.rng.seed = 1
	var results := {}
	for tries in 40:
		if results.has("fail") and results.has("break"): break
		s.level_upgrades_left = 3
		var r: String = s.upgrade_level_card(0) if not s.cards.is_empty() else ""
		if r == "" : break
		if r in ["fail", "break"] and not results.has(r):
			results[r] = true
			# replay it on screen
			run.upgrade_fx = {"index": 0, "start": run.card_age, "result": r, "before": s.cards[0]}
			await wait(0.9)
			await shot("lift_%s" % r, Rect2i(300, 180, 1320, 760))
			await wait(0.6)
	print("MINES done ", results.keys())
	quit()
