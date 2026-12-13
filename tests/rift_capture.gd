extends SceneTree
## Rift and zone looks (P6): 유성우 warnings, 차원 붕괴 zone, elites and the bounty mark, a zone wash, the rift banner and HUD line.
## Run with a hidden window (xvfb); writes PNGs to the folder given as the first user argument (default /tmp).
const Rifts = preload("res://scripts/combat/rifts.gd")
func _initialize() -> void: call_deferred("capture")

func settle(run: Node, s: RefCounted, frames: int) -> void:
	for i in frames:
		if run.modal_kind == "pause": run._resume()
		s.invincible = 5.0
		await process_frame

func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)
	print("CAPTURED ", path)

func capture() -> void:
	var out := String(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "/tmp"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.hp = 1e6; s.max_hp = 1e6; s.shield = 1e6
	s.elapsed = 200.0; s.mid_boss_spawned = true; s.mid_boss_defeated_at = 150.0; s.treasure_next = INF
	s.player = Vector2(640, 520)
	# 1. 유성우 with the banner.
	Rifts.start(s, "shower")
	for i in 6: Rifts._drop_rock(s)
	await settle(run, s, 20)
	await shot(out + "/rift-shower.png")
	# 2. 차원 붕괴 half way, the HUD line.
	Rifts.end(s, "done")
	s.rift_rocks.clear()
	Rifts.start(s, "collapse")
	s.rift.start = s.elapsed - 6.0
	await settle(run, s, 150)
	await shot(out + "/rift-collapse.png")
	# 3. Elites and a bounty in the 블랙홀 지대 wash.
	Rifts.end(s, "done")
	s.enemies.clear()
	s.zone_index = 1; s.zone_changed_at = -100.0
	s.spawning = false
	Rifts.start(s, "elite")
	var i := 0
	for e: Dictionary in s.enemies:
		e.pos = Vector2(360 + 280 * i, 300); e.velocity = Vector2.ZERO; e.entered = true
		i += 1
	var marked: Dictionary = s.spawn_enemy(Vector2(640, 180), 0)
	marked.entered = true; marked.bounty = true
	s.fire_timer = 1e9
	await settle(run, s, 30)
	for e: Dictionary in s.enemies:
		e.velocity = Vector2.ZERO
	await shot(out + "/rift-elite-bounty.png")
	quit()
