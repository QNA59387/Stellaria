extends SceneTree
## GPU time by part (2026-10-23, the school laptop is GPU-bound): each phase switches one part off for 240 frames on the same scene.
##   godot --path . --no-window --resolution 1920x1080 --disable-vsync -s res://tests/gpu_split.gd -- <crowd|guns> [quality]
var run: Node
var world: Node
var frames := 0
var phase := -1
var pf := 0
var gpu := 0.0
var results: Array = []
var mode := "crowd"
const PHASES := ["all on", "glow (front) off", "glow (back) off", "backdrop off", "world bodies/effects off", "HUD off", "all on again"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	mode = args[0] if args.size() > 0 else "crowd"
	var app = root.get_node("App")
	app.selected_ship = "titan"
	app.graphics = "high"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)

func _apply(k: int) -> void:
	world.glow_layer.visible = k != 1
	world.glow_back_layer.visible = k != 2
	if world.backdrop_layer: world.backdrop_layer.visible = k != 3
	world.visible = k != 4
	for child in run.get_children():
		if child is CanvasLayer and child != world.backdrop_layer: child.visible = k != 5

func _process(_dt: float) -> bool:
	frames += 1
	Engine.max_fps = 0
	if run == null or not ("state" in run): return false
	var s = run.state
	s.invincible = 99.0
	if frames == 5:
		world = run.get_node("World")
		world.quality_auto = false
		var q := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0
		world._set_quality(q)
		s.elapsed = 400.0; s.mid_boss_spawned = true; s.final_due = -1
		if mode == "guns": s.stats.shots = 6.0; s.stats.rate = 3.0; s.stats.drone = 7.0
	if frames < 5: return false
	while s.has_spawn_slot(): s.spawn_enemy()
	for kind in [6, 9, 15, 16, 17, 18, 21, 23]:
		if s.enemies.size() < 28: s.spawn_enemy(Vector2.INF, kind)
	if mode == "guns":
		for k in 4: s.hostile.append({"pos": Vector2(100 + (frames * 37 + k * 211) % 1080, 90), "velocity": Vector2(0, 160), "damage": 0.0, "radius": 5.0, "age": 0.0, "source": 6})
	if not s.cards.is_empty(): s.choose_card(0)
	if frames == 150: phase = 0; _apply(0); pf = 0
	elif phase >= 0:
		if pf >= 30: gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		pf += 1
		if pf >= 270:
			results.append([PHASES[phase], gpu / 240.0])
			gpu = 0.0; pf = 0; phase += 1
			if phase >= PHASES.size():
				print("SCENE %s quality %d enemies %d hostile %d" % [mode, world.quality, s.enemies.size(), s.hostile.size()])
				for r: Array in results: print("  %-28s GPU %5.2f ms" % r)
				quit(); return false
			_apply(phase)
	return false
