extends SceneTree
## P2-03 (MASTER_PLAN_V2): at the lowest quality (3) the bodies are plain seven-cornered stones and no crystal is drawn, so the
## cold coat cannot be read off the drawing; it used to fall back to a smaller eleven-cornered blob inside the stone. Now the
## coat (and the hit flash and aim outline that share its shape) is the lite stone's own rim, for every kind drawn that way.
## Bosses and what they call up keep their own drawn shape. Headless: World._draw runs, only the picture is not shown.
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func frames(n: int) -> void:
	for i in n: await process_frame

func lengths(poly: PackedVector2Array) -> Array:
	var out: Array = []
	for p: Vector2 in poly: out.append(snappedf(p.length(), 0.01))
	out.sort()
	return out

func coat(w, e) -> Array:
	var entry: Dictionary = w._coat_cache.get(int(e.id), {})
	return entry.get("polys", [])

func verify() -> void:
	var app := root.get_node("App")
	app.ask_start_upgrade = false
	app.selected_ship = "swift"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await frames(4)
	var s = run.state
	s.spawning = false; s.invincible = 1e9; s.treasure_next = INF
	var w = run.get_node("World")
	w.quality_auto = false
	w._set_quality(3)
	check(w.lite_bodies(), "quality 3 draws lite bodies")
	var kinds := [0, 1, 2, 4, 6, 9, 15, 16, 17, 18]
	var made: Array = []
	for k in kinds.size():
		var e: Dictionary = s.spawn_enemy(Vector2(160 + (k % 5) * 220, 220 + int(k / 5) * 220), kinds[k])
		e.hp = 1e6; e.max_hp = 1e6
		e.speed = 0.0; e.velocity = Vector2.ZERO
		e["chill_until"] = 1e9
		made.append(e)
	var called: Dictionary = s.spawn_enemy(Vector2(640, 600), 1)
	called.hp = 1e6; called.max_hp = 1e6; called["boss_summoned"] = true; called["chill_until"] = 1e9
	await frames(20)
	for e: Dictionary in made:
		var polys: Array = coat(w, e)
		var rim: PackedVector2Array = w._lite_rim(e, Vector2.ZERO)
		check(polys.size() == 1, "kind %d: the coat is one piece at quality 3 (%d)" % [int(e.kind), polys.size()])
		if polys.size() != 1: continue
		var poly: PackedVector2Array = polys[0]
		check(poly.size() == rim.size() and lengths(poly) == lengths(rim), "kind %d: the coat is the lite stone's own rim (%d corners, %s vs %s)" % [int(e.kind), poly.size(), str(lengths(poly)), str(lengths(rim))])
		var reach := 0.0
		for p: Vector2 in poly: reach = maxf(reach, p.length())
		check(reach >= float(e.radius) * w.DRAW_SCALE * 0.86, "kind %d: the coat reaches the stone's edge (%.1f of %.1f)" % [int(e.kind), reach, float(e.radius) * w.DRAW_SCALE])
	# What a boss calls up is drawn in full even at quality 3, so its coat follows that drawing.
	var called_polys: Array = coat(w, called)
	check(not called_polys.is_empty(), "a called-up meteor has a coat")
	if not called_polys.is_empty():
		check(not (called_polys.size() == 1 and lengths(called_polys[0]) == lengths(w._lite_rim(called, Vector2.ZERO))), "and it is not the lite rim")
	# Higher quality: the coat is read off the crystal drawing again.
	w._set_quality(0)
	w._coat_cache.clear()
	await frames(20)
	var plain: Dictionary = made[1]
	var drawn: Array = coat(w, plain)
	check(not drawn.is_empty() and not (drawn.size() == 1 and lengths(drawn[0]) == lengths(w._lite_rim(plain, Vector2.ZERO))), "at quality 0 the coat follows the crystal drawing")
	print("LITE_COAT checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
