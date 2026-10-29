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

func catalog_card(catalog: Dictionary, id: String) -> Dictionary:
	for card: Dictionary in catalog.upgrades:
		if card.id == id: return card
	return {}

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
	# --- The observer's plates: 10,000 each, they stop only shots that pass through one.
	s = fresh()
	s.player = Vector2(640, 600)
	var eye: Dictionary = s.BossFlow.begin(s, 14)
	eye.pos = Vector2(640, 250); eye.velocity = Vector2.ZERO
	check(eye.plates.size() == 8 and is_equal_approx(float(eye.plates[0]), 1000.0), "the observer starts with eight plates of 1,000 (2026-10-22)")
	var radii: Vector2 = Special.eye_plate_radii(eye)
	var arc: Array = Special.eye_plate_arc(float(s.elapsed), 0)
	var through: Vector2 = Vector2(eye.pos) + Vector2.from_angle(float(arc[0])) * ((radii.x + radii.y) * 0.5)
	var hit: Array = Special.eye_plate_contact(s, eye, through + Vector2.from_angle(float(arc[0])) * 40.0, through - Vector2.from_angle(float(arc[0])) * 40.0, 4.0)
	check(int(hit[1]) == 0 and float(hit[0]) < 1.0, "a shot crossing plate 0 is caught by it")
	var past: Vector2 = Vector2(eye.pos) + Vector2.from_angle(float(arc[0])) * (radii.y + 30.0)
	check(float(Special.eye_plate_contact(s, eye, past, past + Vector2(0, 10), 2.0)[0]) == INF, "a shot outside the ring is not caught")
	Special.hit_eye_plate(s, eye, 0, 600.0, through)
	check(is_equal_approx(float(eye.plates[0]), 400.0) and float(eye.hp) == float(eye.max_hp), "a plate takes the damage, the body none")
	Special.hit_eye_plate(s, eye, 0, 99999.0, through)
	check(float(eye.plates[0]) == 0.0 and int(Special.eye_plate_contact(s, eye, through + Vector2.from_angle(float(arc[0])) * 40.0, through - Vector2.from_angle(float(arc[0])) * 40.0, 4.0)[1]) != 0, "a broken plate lets shots through")
	# --- A comet that dies: since 2026-10-20 (user request) its trail ends where it died, nothing runs on ahead.
	s = fresh()
	var comet: Dictionary = s.spawn_enemy(Vector2(300, 300), 20)
	comet.velocity = Vector2(120, 0)
	for i in 30: Special.emit_comet_trail(s, comet); comet.pos += Vector2(8, 0)
	var before: int = s.trails.size()
	Special.comet_death(s, comet)
	var last: Dictionary = s.trails[s.trails.size() - 1]
	check(s.trails.size() <= before + 1 and Vector2(last.pos).x <= Vector2(comet.pos).x + 0.5 and bool(last.get("end", false)), "a dead comet's trail ends where it died")
	# --- Experience: orbs give less, the experience cards too.
	s = fresh()
	s.gems.append({"pos": s.player, "value": 100, "velocity": Vector2.ZERO, "attract": 0.0})
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	check(absf(s.xp_gained - 70.0) < 0.01 and State.XP_SCALE == 0.7, "an orb of 100 gives 70")
	check(is_equal_approx(float(catalog_card(root.get_node("App").source_catalog, "study_4").value), 0.27), "the top experience card is +27 percent")
	# --- Cutter: dashes again two seconds after a dash.
	check(Special.RUSH_COOLDOWN == 2.0, "the cutter's pause between dashes is 2 s")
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
	check(not order.has(3) and not order.has(11) and not order.has(12) and order.size() == 24, "all 24 meteors of the game are listed once (폭발 removed)")
	check(String(catalog.meteors[15].name) == "블랙홀", "the gravity lens is called the black hole")
	# --- The text of a buff lying on the field is not shown while the field is covered by the pause panel.
	var scene: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.state.spawning = false
	scene.state.buff_pickups.append({"kind": "absorb", "pos": Vector2(0, 0), "age": 1.0})
	var tip: Control = null
	for layer in root.get_node("App").get_children():
		for child in layer.get_children():
			if child.has_method("text_at"): tip = child
	check(tip != null and String(tip.text_at(Vector2(0, 0))).contains("흡수"), "a buff on the field shows its text while playing")
	scene.state.paused = true
	check(tip != null and String(tip.text_at(Vector2(0, 0))) == "", "and not while the game is paused behind a panel")
	scene.queue_free()
	await process_frame
	print("USER_BATCH_1018 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
