extends SceneTree
## Stills for docs/ai/CLAUDE_VISUAL_FIXES_20261020.md (no GIFs). Start off screen and hidden:
##   godot --path . --audio-driver Dummy --disable-vsync --position 9000,9000 -s tests/visual_fixes_capture.gd -- <mode>
## mode "contours": every kind in KINDS aimed at (green contour) at two moments of its animation ->
## validation/20261021-vf-contour-<kind>-<n>.png. Other modes are added per batch below.

const KINDS := [0, 1, 2, 4, 5, 12, 15, 16, 21, 25, 26, 13, 14]

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var arguments := OS.get_cmdline_user_args()
	var mode := String(arguments[0]) if arguments.size() > 0 else "contours"
	match mode:
		"contours": await contours()
		"field": await field()
	print("VF_CAPTURE_DONE ", mode)
	quit()

func fresh_run() -> Node:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.player = Vector2(640, 640)
	s.max_hp = 1.0e6; s.hp = 1.0e6
	for i in 3: await process_frame
	if run.modal_kind != "": run._resume()
	return run

func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://validation/20261021-vf-%s.png" % name))

func contours() -> void:
	for kind: int in KINDS:
		var run := await fresh_run()
		var s: RefCounted = run.state
		var e: Dictionary
		if kind in [13, 14]:
			if kind == 14: s.mid_boss_spawned = true
			e = s.BossFlow.begin(s, kind)
			s.boss_intro = 0.0
			if run.boss_banner != null: run.boss_banner.visible = false
			e.age = 10.0; e.screen_time = 5.0; e.attack = 99.0
			e.hp = e.max_hp * 0.4 # shows the shield's crack stage too
		else:
			e = s.spawn_enemy(Vector2(640, 360), kind)
		e.pos = Vector2(640, 340); e.speed = 0.0
		e.velocity = Vector2(30, 10) if kind in [4, 5, 15] else Vector2.ZERO
		for n in 2:
			for frame in 18 + 25 * n:
				s.invincible = 1.0
				e.pos = Vector2(640, 340); e.attack = 99.0
				s.advance_frame(1.0 / 30.0, Vector2.ZERO, e.pos, false)
				run._update_hud()
				await process_frame
			await shoot("contour-%d-%d" % [kind, n])
		run.queue_free()
		await process_frame

## The field: ordinary and special meteors with their names and health bars, the HUD (XP track).
func field() -> void:
	var run := await fresh_run()
	var s: RefCounted = run.state
	var spots := [[0, Vector2(250, 250)], [1, Vector2(450, 250)], [2, Vector2(680, 250)], [12, Vector2(920, 250)], [16, Vector2(250, 470)], [25, Vector2(470, 470)], [8, Vector2(700, 470)], [23, Vector2(930, 470)]]
	var made: Array = []
	for spot: Array in spots:
		var e: Dictionary = s.spawn_enemy(spot[1], int(spot[0]))
		e.speed = 0.0; e.velocity = Vector2.ZERO
		made.append(e)
	for i in made.size():
		var e: Dictionary = made[i]
		if i % 2 == 0: e.hp = e.max_hp * 0.55 # half of them hit
	s.xp = s.next_xp * 0.45
	for frame in 20:
		s.invincible = 1.0
		for i in made.size(): made[i].pos = spots[i][1]
		s.advance_frame(1.0 / 30.0, Vector2.ZERO, Vector2(700, 470), false)
		run._update_hud()
		await process_frame
	await shoot("field")
	run.queue_free()
	await process_frame
