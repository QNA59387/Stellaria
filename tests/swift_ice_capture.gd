extends SceneTree
## Captures 스위프트's ice (2026-12-11): frozen meteors with 0, 1 and 2 hits, a thawing one, a chilled one, a frozen boss, returned ice
## shots and a lance, the ice beam, the cold trail and the ship inside 순간 동결. Rendering only through tests/Run-Hidden.ps1 (a hidden
## desktop: no window ever shows). Writes validation/swift-ice.png.

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var app: Node = root.get_node("App")
	app.selected_ship = "swift"
	app.tutorial_mode = false
	app.ask_start_upgrade = false
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false
	s.treasure_next = INF
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 600)
	var kinds := [0, 1, 6, 9, 2, 7]
	var row: Array = []
	for i in kinds.size():
		var e: Dictionary = s.spawn_enemy(Vector2(170 + 190 * i, 250), int(kinds[i]))
		e.entered = true; e.speed = 0.0; e.max_hp = 1.0e7; e.hp = 1.0e7
		row.append(e)
	# 0, 1, 2 hits; then frozen again at 0 on a shooter; a thawing one; a chilled one (얼음 광선).
	for i in 4: s.Freeze.freeze(s, row[i], 5.0)
	row[1].freeze_hits = 1
	row[2].freeze_hits = 2
	row[3].freeze_hits = 1
	row[4].thaw_until = s.elapsed + 3.0
	row[5].chill_until = s.elapsed + 3.0
	# A frozen boss below, at 2 hits.
	var boss: Dictionary = s.spawn_enemy(Vector2(1080, 470), 13)
	boss.speed = 0.0; boss.entered = true
	s.Freeze.freeze(s, boss, 5.0)
	boss.freeze_hits = 2
	# Returned ice: a shot and a lance on their way up, the ice beam, the cold trail, the ship in its ice.
	s.stats["perk_frost_parry"] = 1.0
	s.Parry._spawn(s, Vector2(420, 520), int(row[0].id), 3.0, false)
	s.Parry._spawn(s, Vector2(860, 520), int(row[3].id), 6.0, true)
	s.stats["perk_ice_beam"] = 1.0
	s.Synergy.fire_beam(s, Vector2(200, 690), Vector2(1, -0.35).normalized(), 50.0)
	for k in 30: s.cold_trail.append({"pos": Vector2(120 + 14.0 * k, 560 - 3.0 * k), "life": 0.05 * float(k)})
	var box := Rect2(s.cold_trail[0].pos, Vector2.ZERO)
	for point: Dictionary in s.cold_trail: box = box.expand(point.pos)
	s.cold_trail_box = box.grow(40.0)
	s.ice_stasis = 1.2
	s.paused = true
	# `-- q3`: the lowest quality (plain bodies on their own layer): the ice must still be drawn over them.
	var low: bool = "q3" in OS.get_cmdline_user_args()
	if low:
		for node: Node in run.find_children("*", "Node2D", true, false):
			if node.get("quality_auto") != null:
				node.set("quality_auto", false)
				node.set("quality", 3)
	run._update_hud()
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://validation/swift-ice%s.png" % ("-q3" if low else ""))
	print("SWIFT_ICE_CAPTURED")
	quit()
