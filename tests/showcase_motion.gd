extends SceneTree
## Showcase (2026-10-28, user request): frame sequences for GIFs -- the special cards in use and every infected meteor's attack.
##   godot --path . --no-window --resolution 1280x720 -s tests/showcase_motion.gd -- <scene>
## Frames go to validation/showcase/frames/<scene>/NNN.png at about 15 a second.
const FPS := 15.0
var run: Node
var s: RefCounted
var folder := ""
var frame := 0

func _initialize() -> void: call_deferred("capture")

func record(seconds: float) -> void:
	var count := int(seconds * FPS)
	for i in count:
		await create_timer(1.0 / FPS).timeout
		if run.modal_kind == "pause": run._resume()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%03d.png" % [folder, frame])
		frame += 1

func level_up() -> void:
	s.cards.clear()
	s.xp = s.next_xp
	s._check_level()
	await process_frame
	run._show_cards()

func capture() -> void:
	var scene := String(OS.get_cmdline_user_args()[0])
	folder = ProjectSettings.globalize_path("res://validation/showcase/frames/" + scene)
	DirAccess.make_dir_recursive_absolute(folder)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await process_frame
	s = run.state
	s.spawning = false
	s.hp = 1e6; s.max_hp = 1e6
	match scene:
		"special_upgrade":
			s.stats["special_upgrade"] = 3.0
			await level_up()
			await record(1.2)
			run.reveal_all_cards()
			await record(1.2)
			for k in 3:
				run._upgrade_level_card(k % s.cards.size())
				await record(2.0)
		"special_choice":
			s.stats["special_choice"] = 1.0
			await level_up()
			await record(1.0)
			for k in 4:
				run.reveal_card(k)
				await record(0.5)
			await record(1.5)
		"special_reroll":
			s.stats["special_reroll"] = 3.0
			await level_up()
			await record(1.0)
			run.reveal_all_cards()
			await record(1.2)
			run._reroll_level_card(1)
			await record(2.0)
			run._reroll_level_card(2)
			await record(2.0)
		"special_draw":
			s._open_special_chest()
			s.cards_requested.emit()
			await record(3.5)
			for i in run.manual_reveals.size(): if run.manual_reveals[i] < 0.0: run.reveal_card(i)
			await record(1.5)
			run.special_preview_index = 1
			run.special_preview_stage = mini(int(s.cards[1].cap), 2)
			run.special_preview_revision += 1
			await record(1.5)
			run.special_preview_index = -1
			run.special_preview_revision += 1
			await record(0.6)
			var one := -1
			for i in s.cards.size(): if int(s.cards[i].cap) == 1: one = i
			run._select_card(one if one >= 0 else 0)
			await record(3.5)
		_:
			# infected_<kind>: one infected meteor of that kind attacking the ship.
			var kind := int(scene.trim_prefix("infected_"))
			s.final_boss_defeated_at = 0.0
			s.elapsed = 120.0
			s.infected_misses = 999
			s.player = Vector2(640, 560)
			var e: Dictionary = s.spawn_enemy(Vector2(640, 220), kind, true)
			e.pos = Vector2(640, 220)
			e.screen_time = 5.0
			if e.has("attack"): e.attack = 0.3
			await record(6.0)
	print("SHOWCASE_MOTION %s frames=%d" % [scene, frame])
	quit()
