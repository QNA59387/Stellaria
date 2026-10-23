extends SceneTree
## Stills of the 2026-10-23 feedback work, off screen:
##   godot --path . --no-window --resolution 1920x1080 --audio-driver Dummy --disable-vsync -s tests/feedback_capture.gd
## fb-flare (the Ember cone), fb-evolve (phase 3 entry: zoom out and title), fb-clock (the sweep's danger fan), fb-collapse (지형 붕괴),
## fb-cutters (mini cutters), fb-throw (a tether rock about to be thrown), fb-hud (HUD panels fading over the action).

func _initialize() -> void: call_deferred("capture")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://validation/%s.png" % name)
	print("CAPTURED ", name)

func run_with(ship: String) -> Node:
	root.get_node("App").selected_ship = ship
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.hp = 1e6; s.max_hp = 1e6; s.invincible = 1e6
	if run.modal_kind != "": run._resume()
	return run

func capture() -> void:
	# The Ember cone among a few meteors.
	var run: Node = await run_with("flare")
	var s: RefCounted = run.state
	for k in 6: s.spawn_enemy(s.player + Vector2(-200 + k * 80, -200 - (k % 2) * 40), 2).hp = 5000.0
	await create_timer(0.8).timeout
	await shot("fb-flare")
	run.queue_free(); await process_frame
	# The final boss: the evolution with its title.
	run = await run_with("orion")
	s = run.state
	var boss: Dictionary = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	await create_timer(0.5).timeout
	boss.hp = 0.0
	s.BossFlow.intercept_death(s, boss)
	await create_timer(s.BossFlow.EVOLVE_TIME * 0.66).timeout
	await shot("fb-evolve")
	await create_timer(s.BossFlow.EVOLVE_TIME * 0.5).timeout
	# The clock laser's warning fan.
	s.BossMoves._clock_laser(s, boss, 3)
	await create_timer(0.6).timeout
	await shot("fb-clock")
	s.boss_hazards.clear()
	# 지형 붕괴: shelters and the charging field.
	s.BossMoves._plan_sectors(s, boss, 0.5)
	await create_timer(1.6).timeout
	await shot("fb-collapse")
	s.boss_zones.clear(); s.boss_cover.clear()
	# Mini cutters at half health.
	boss.hp = float(boss.max_hp) * 0.45
	await create_timer(0.5).timeout
	await shot("fb-cutters")
	run.queue_free(); await process_frame
	# A tether rock about to be thrown, and the HUD fading over a meteor under the vitals plate.
	run = await run_with("orion")
	s = run.state
	var mid: Dictionary = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	s.boss_summons.append({"owner": int(mid.id), "pos": Vector2(300, 300), "delay": 0.0})
	await create_timer(0.3).timeout
	for rock: Dictionary in s.enemies:
		if rock.has("throw_owner"): rock.throw_age = s.BossSpecial.THROW_AFTER - 0.3
	s.spawn_enemy(Vector2(640, 660), 2).hp = 5000.0
	await create_timer(0.55).timeout
	await shot("fb-throw")
	quit()
