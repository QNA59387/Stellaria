extends SceneTree
## 2026-10-18: the field reaches the top of the screen, the cutter keeps a trail and dashes again after 2 s, the pulse core turns,
## the codex lists meteors in the order they appear, the gravity lens is the black hole, medals carry no text.
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const CodexData = preload("res://scripts/ui/codex_data.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(seed: int = 1018) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.spawning = false
	s.shield = 0
	s.shield_lock = 10
	return s

func verify() -> void:
	# --- The ship can fly right up to the top edge (the old limit was y = 95).
	var s := fresh()
	check(State.BOUNDS.position.y <= 30.0 and root.get_node("App").PLAY_RECT.position.y <= 30.0, "the field starts near the top of the screen")
	s.player = Vector2(640, 300)
	for i in 180: s.tick(1.0 / 60.0, Vector2.UP, Vector2(640, 20), false)
	check(is_equal_approx(s.player.y, State.BOUNDS.position.y), "the ship reaches the top limit (%.1f)" % s.player.y)
	# --- The cutter leaves a trail.
	s = fresh()
	var cutter: Dictionary = s.spawn_enemy(Vector2.INF, 26)
	for i in 120: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 360), false)
	var trail: Array = cutter.get("rush_trail", [])
	check(trail.size() >= 2 and trail.size() <= 60 and Vector2(trail[0][0]) != Vector2(trail[trail.size() - 1][0]), "the cutter keeps the places it has been (%d)" % trail.size())
	# --- The pulse core turns.
	s = fresh()
	var core: Dictionary = s.spawn_enemy(Vector2(640, 200), 18)
	var turn_before := float(core.rotation)
	for i in 60: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2(640, 360), false)
	check(not is_equal_approx(float(core.rotation), turn_before), "the pulse core turns")
	# --- The codex: the order of appearance, the black hole.
	var catalog: Dictionary = root.get_node("App").source_catalog
	var order := CodexData.order(catalog.meteors)
	check(order.slice(0, 8) == [0, 1, 2, 4, 5, 6, 7, 8] and order[order.size() - 1] == 26 and order.find(13) < order.find(14) and order.find(14) < order.find(26), "meteors are listed in the order they appear")
	check(not order.has(3) and not order.has(11) and order.size() == 25, "all 25 meteors of the game are listed once")
	check(String(catalog.meteors[15].name) == "블랙홀", "the gravity lens is called the black hole")
	print("USER_BATCH_1018 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
