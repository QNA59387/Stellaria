extends SceneTree
## Boss pattern GIF frames (docs/ai/BOSS_DESIGN.md section 8). For every pattern of every boss phase
## listed below, the real run screen plays that pattern from its telegraph to its end, and frames
## are saved at 12 per second to validation/boss_gifs/frames/<pattern>-s<phase>/NNN.png;
## tests/boss_gif_make.py turns them into GIFs. Start off screen and hidden (no focus):
##   godot --path . --audio-driver Dummy --disable-vsync --position 9000,9000 -s tests/boss_gif_capture.gd -- [only]
## `only` limits it to one "kind:phase:pattern" (e.g. 13:1:2).
const Patterns = preload("res://scripts/combat/boss_patterns.gd")
const FPS := 12.0

func _initialize() -> void: call_deferred("capture")

## (kind, phase, pattern) for each GIF: a pattern's first phase (basic) and a later one (stronger).
func plan() -> Array:
	var jobs: Array = []
	for kind: int in [13, 14]:
		var first_phase := {}
		for phase: int in Patterns.PHASE_PATTERNS[kind]:
			for id: int in Patterns.patterns_for(kind, phase):
				if not first_phase.has(id): first_phase[id] = phase
		for id: int in first_phase:
			var start: int = first_phase[id]
			jobs.append([kind, start, id])
			var later := start + 1
			if Patterns.PHASE_PATTERNS[kind].has(later) and Patterns.patterns_for(kind, later).has(id): jobs.append([kind, later, id])
	return jobs

func capture() -> void:
	var arguments := OS.get_cmdline_user_args()
	var only := String(arguments[0]) if arguments.size() > 0 else ""
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	for job: Array in plan():
		var tag := "%d:%d:%d" % job
		if only != "" and only != tag: continue
		await record(int(job[0]), int(job[1]), int(job[2]))
	print("GIF_FRAMES_DONE")
	quit()

func record(kind: int, phase: int, id: int) -> void:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.treasure_next = INF
	s.player = Vector2(900, 600)
	s.max_hp = 999.0; s.hp = 999.0
	for i in 3: await process_frame
	if run.modal_kind != "": run._resume()
	if kind == 14: s.mid_boss_spawned = true
	var e: Dictionary = s.BossFlow.begin(s, kind)
	s.boss_intro = 0.0
	if run.boss_banner != null: run.boss_banner.visible = false # the arrival card would cover the pattern
	e.pos = Vector2(640, 250); e.velocity = Vector2.ZERO; e.speed = 0.0; e.age = 10.0; e.screen_time = 5.0
	e.phase = phase
	if kind == 14 and phase >= 3: e.bar = 2
	e.pattern_phase = phase
	s.BossMoves.begin(s, e, id)
	# At least 1.8 s after it goes off, so its shots are seen travelling.
	var seconds := minf(4.5, float(e.warning) + maxf(1.8, s.BossMoves.action_time(e, id)) + 0.4)
	var folder := "res://validation/boss_gifs/frames/%02d-s%d-%d" % [id, phase, kind]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var frames := int(seconds * FPS)
	for frame in frames:
		# Keep the player alive and still; let the pattern play.
		s.hp = s.max_hp; s.invincible = 1.0
		if run.modal_kind != "": run._resume() # a hidden window may lose focus and pause the run
		s.advance_frame(1.0 / FPS, Vector2.ZERO, s.player, false)
		run._update_hud()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%03d.png" % [folder, frame]))
	print("RECORDED ", kind, " ", phase, " ", id, " frames=", frames)
	run.queue_free()
	await process_frame
