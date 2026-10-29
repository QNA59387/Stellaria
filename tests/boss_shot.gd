extends SceneTree
## Optimisation check (2026-10-29): four frames in a row of the evolved final boss in a pattern, to see the cached body keeps up
## with its pose. Saves validation/boss_shot_N.png.
var run: Node
var frame := 0
var shots := -1
func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func _process(_dt: float) -> bool:
	frame += 1
	var s: RefCounted = run.state
	if frame == 5:
		var app := root.get_node("App")
		app.show_fps = false; app.fps_mode = "off"; app.perf_record = false
		s.hp = 1e6; s.max_hp = 1e6
		s.elapsed = 400.0; s.mid_boss_spawned = true; s.final_due = s.elapsed + 1.0
	if frame > 5:
		if not s.cards.is_empty(): s.choose_card(0)
		var boss: Dictionary = s.BossFlow.current(s)
		if not boss.is_empty() and not bool(boss.get("evolved", false)): boss.hp = 0.0
		if shots < 0 and not boss.is_empty() and bool(boss.get("evolved", false)) and float(boss.get("evolve", 1.0)) <= 0.0 and s.BossFx.playing(boss) != "":
			shots = 0
	if shots >= 0:
		root.get_texture().get_image().save_png("res://validation/boss_shot_%d.png" % shots)
		shots += 1
		if shots == 1: root.get_texture().get_image().save_png("res://assets/guide/boss.png") # the game guide's boss picture
		if shots == 4:
			print("BOSS_SHOT done ", s.BossFx.playing(s.BossFlow.current(s)))
			return true
	if frame > 4000:
		print("BOSS_SHOT no pattern"); return true
	return false
