extends SceneTree
## Draw-call sources (2026-10-29, GPU-bound target laptop): sets up a scene like cpu_profile (crowd / final3), then hides each
## canvas node in turn for a few frames and prints how many draw calls and primitives each one costs.
##   godot --path . --resolution 1920x1080 -s res://tests/drawcall_probe.gd -- <crowd|final3>
var run: Node
var frames := 0
var mode := "crowd"
var nodes: Array = []
var step := -1
var base := 0.0
var base_prims := 0.0
var acc := 0.0
var accp := 0.0
var cnt := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	mode = args[0] if args.size() > 0 else "crowd"
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)

func _calls() -> float: return Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
func _prims() -> float: return Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)

func _process(_dt: float) -> bool:
	frames += 1
	var s: RefCounted = run.state
	if frames == 5:
		s.hp = 1e6; s.max_hp = 1e6
		s.elapsed = 400.0
		if mode == "final3": s.mid_boss_spawned = true; s.final_due = s.elapsed + 1.0
		else: s.mid_boss_spawned = true; s.final_due = -1
	if frames < 5: return false
	if not s.cards.is_empty(): s.choose_card(0)
	if mode == "crowd":
		while s.has_spawn_slot(): s.spawn_enemy()
	var boss: Dictionary = s.BossFlow.current(s)
	if mode == "final3" and not boss.is_empty() and not bool(boss.get("evolved", false)): boss.hp = 0.0
	var ready: bool = frames > 200 and (mode != "final3" or (not boss.is_empty() and bool(boss.get("evolved", false)) and float(boss.get("evolve", 1.0)) <= 0.0))
	if not ready: return false
	if step == -1:
		# Every visible CanvasItem under the run, deepest last.
		if OS.get_environment("DC_RUNVARS") != "":
			# The run's own member nodes (bars, plates, panels) -- one per member variable.
			for prop: Dictionary in run.get_property_list():
				var v: Variant = run.get(String(prop.name))
				if v is CanvasItem and is_instance_valid(v) and (v as CanvasItem).is_visible_in_tree() and not nodes.has(v): nodes.append(v)
		else:
			for n in run.find_children("*", "CanvasItem", true, false):
				if (n as CanvasItem).is_visible_in_tree(): nodes.append(n)
		step = 0; cnt = 0; acc = 0; accp = 0
		return false
	if cnt < 20:
		acc += _calls(); accp += _prims(); cnt += 1
		return false
	var avg := acc / cnt
	var avgp := accp / cnt
	if step == 0:
		base = avg; base_prims = avgp
		print("BASE %s draw_calls %.0f primitives %.0f enemies %d hostile %d" % [mode, base, base_prims, s.enemies.size(), s.hostile.size()])
	else:
		if not is_instance_valid(nodes[step - 1]): step += 1; return false
		var n: CanvasItem = nodes[step - 1]
		n.visible = true
		var d := base - avg
		if d >= float(OS.get_environment("DC_MIN") if OS.get_environment("DC_MIN") != "" else "15"): print("  %-60s calls %5.0f  prims %7.0f" % [_name_of(n) + " (" + (n.get_script().resource_path.get_file() if n.get_script() else n.get_class()) + ")", d, base_prims - avgp])
	if step >= nodes.size():
		print("DRAWCALL_DONE")
		return true
	if is_instance_valid(nodes[step]): (nodes[step] as CanvasItem).visible = false
	step += 1
	cnt = 0; acc = 0; accp = 0
	return false

func _name_of(n: Node) -> String:
	for prop: Dictionary in run.get_property_list():
		if run.get(String(prop.name)) == n: return "run." + String(prop.name)
	return str(run.get_path_to(n))
