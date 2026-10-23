extends SceneTree
## Splits a crowded frame by switching parts off in turn (2026-10-23 bottleneck hunt):
##   godot --path . --no-window --resolution 1920x1080 --disable-vsync -s res://tests/cpu_split.gd -- <ship>
## Each phase runs 240 frames on the same crowd; the difference to "all on" is what that part costs.
var run: Node
var world: Node
var frames := 0
var phase := -1
var phase_frames := 0
var wall := 0.0
var proc := 0.0
var rcpu := 0.0
var last := 0
var results: Array = []
var perf0: Dictionary = {}
var PHASES := ["all on", "glow layers off", "world off (bodies, shots, effects)", "HUD off (run UI)", "world + HUD off", "all on again"]
var hud_parts: Array = []

func _initialize() -> void:
	var app = root.get_node("App")
	var args := OS.get_cmdline_user_args()
	app.selected_ship = args[0] if args.size() > 0 else "titan"
	app.graphics = "high"
	app.show_fps = true # World.perf timers
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)

func _set_phase(k: int) -> void:
	if k >= 6:
		# One HUD part off at a time.
		for part: Node in hud_parts: part.set("visible", true)
		hud_parts[k - 6].set("visible", false)
		return
	world.visible = k not in [2, 4]
	world.glow_layer.visible = k != 1
	world.glow_back_layer.visible = k != 1
	for child in run.get_children():
		if child == world: continue
		if child is CanvasItem: (child as CanvasItem).visible = k not in [3, 4]
		elif child is CanvasLayer: (child as CanvasLayer).visible = k not in [3, 4]

func _process(_dt: float) -> bool:
	frames += 1
	Engine.max_fps = 0
	if run == null or not ("state" in run): return false
	var s = run.state
	s.invincible = 99.0
	if frames == 5:
		world = run.get_node("World")
		s.elapsed = 400.0; s.mid_boss_spawned = true; s.final_due = -1
		for i in 12: s.xp += s.next_xp * 2
	if frames < 5: return false
	while s.has_spawn_slot(): s.spawn_enemy()
	for kind in [6, 9, 15, 16, 17, 18, 21, 23]:
		if s.enemies.size() < 28: s.spawn_enemy(Vector2.INF, kind)
	if not s.cards.is_empty(): s.choose_card(0)
	if s.has_method("perk_choices") and not s.perk_choices().is_empty(): s.take_perk(0)
	var now := Time.get_ticks_usec()
	if frames == 149:
		for child in run.get_children():
			if child != world and (child is CanvasItem or child is CanvasLayer) and bool(child.get("visible")):
				for part in ([child] if child is CanvasItem else child.get_children()):
					if part is CanvasItem and (part as CanvasItem).visible:
						hud_parts.append(part); PHASES.append("HUD part off: " + String(part.name))
	if frames == 150: phase = 0; _set_phase(0); phase_frames = 0; world._diag_wait = 1.0e9; world.perf = {}
	elif phase >= 0:
		if phase_frames >= 30: # settle first
			wall += float(now - last) / 1000.0
			proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			rcpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		phase_frames += 1
		if phase_frames >= 270:
			results.append([PHASES[phase], wall / 240.0, proc / 240.0, rcpu / 240.0])
			if phase == 0: perf0 = world.perf.duplicate()
			wall = 0.0; proc = 0.0; rcpu = 0.0; phase_frames = 0
			phase += 1
			if phase >= PHASES.size():
				print("CROWD enemies %d hostile %d" % [s.enemies.size(), s.hostile.size()])
				for r: Array in results: print("  %-36s wall %6.2f ms | process %6.2f | render cpu %5.2f" % r)
				var keys: Array = perf0.keys(); keys.sort()
				for k: String in keys:
					var v := float(perf0[k]) / 1000.0 / 270.0
					if v >= 0.03: print("  world.%-30s %6.2f ms/frame (all on)" % [k, v])
				quit()
				return false
			_set_phase(phase)
	last = now
	return false
