extends SceneTree
## Hitch probe (2026-10-29 optimisation): frame times around the run's first moments -- start, first shots, first level-up
## card screen, first hit flash -- printed when a frame takes over 25 ms.
##   godot --path . --no-window --resolution 1920x1080 --disable-vsync -s res://tests/hitch_probe.gd
var run: Node
var last := 0
var frame := 0
var events := {}

func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	last = Time.get_ticks_usec()

func _process(_dt: float) -> bool:
	var now := Time.get_ticks_usec()
	var ms := (now - last) / 1000.0
	last = now
	frame += 1
	if ms > 25.0 and frame > 1: print("HITCH frame=%d ms=%.1f after=%s modal=%s age=%.2f fx=%s proc=%.1f en=%d sh=%d gem=%d" % [frame, ms, events.get(frame - 1, ""), run.modal_kind, float(run.card_age), str(run.levelup_fx.playing()) if run.levelup_fx != null else "-", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, run.state.enemies.size(), run.state.bullets.size(), run.state.gems.size()])
	var s: RefCounted = run.state
	if frame == 60:
		s.spawning = true
		events[frame] = "spawning on"
	if frame == 240:
		s.xp = s.next_xp; s._check_level()
		events[frame] = "level up"
	if frame == 420 and run.modal_kind == "cards":
		run._select_card(0)
		events[frame] = "card picked"
	if frame == 600:
		for id in 3: s.spawn_enemy(Vector2.INF, 10 + id, true)
		events[frame] = "infected spawned"
	# Every kind once, one every 15 frames (first-use costs per kind).
	if frame >= 620 and frame < 620 + 27 * 15 and (frame - 620) % 15 == 0:
		var kind := (frame - 620) / 15
		if kind not in [13, 14]: s.spawn_enemy(Vector2.INF, kind)
		events[frame] = "kind %d" % kind
	if frame == 1100:
		print("HITCH_DONE")
		return true
	return false
