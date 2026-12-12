extends SceneTree
## P5-04 measurement: which experience crystal grades a run actually makes, before and after P5-04 (the same bot as tests/sim.gd,
## invincible). Every crystal is counted once when it first lies on the field (merged crystals too); "old" is its grade in the
## pre-P5-04 unit (units ÷ 1.5^(t/300)). Args: ship difficulty seconds seed. Not a test: run it by hand.
const State = preload("res://scripts/core/run_state.gd")
const XpArt = preload("res://scripts/ui/xp_art.gd")

func _bot_move(s) -> Vector2:
	var push := Vector2.ZERO
	for e in s.enemies:
		var d: Vector2 = s.player - Vector2(e.pos)
		var dist := d.length()
		var r := 200.0 + float(e.radius) + (200.0 if int(e.kind) in [13,14] else 0.0)
		if dist < r and dist > 0.01: push += d / dist * (r - dist) / r * 2.0
	for b in s.hostile:
		var d: Vector2 = s.player - Vector2(b.pos)
		var dist := d.length()
		if dist < 130.0 and dist > 0.01:
			var v: Vector2 = Vector2(b.get("velocity", Vector2.ZERO))
			var side := v.orthogonal().normalized()
			if side.dot(d) < 0: side = -side
			push += (side * 1.5 + d / dist) * (130.0 - dist) / 130.0 * 3.0
	var centre: Vector2 = Vector2(640, 380) - Vector2(s.player)
	push += centre / 400.0
	return push.normalized() if push.length() > 0.05 else Vector2.ZERO

func _target(s) -> Vector2:
	var best: Vector2 = Vector2(640, 100); var bd: float = INF
	for e in s.enemies:
		var dd: float = s.player.distance_squared_to(e.pos)
		if dd < bd: bd = dd; best = e.pos
	return best

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var ship := args[0] if args.size() > 0 else "orion"
	var difficulty := args[1] if args.size() > 1 else "normal"
	var secs := float(args[2]) if args.size() > 2 else 720.0
	var seed_v := int(args[3]) if args.size() > 3 else 1
	if args.size() > 4: State.xp_unit_growth = float(args[4])
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	var s = State.new()
	s.setup(catalog, seed_v)
	s.difficulty_id = difficulty
	s.apply_ship(ship)
	s.auto_perk_draw = true
	var rng := RandomNumberGenerator.new(); rng.seed = seed_v * 7 + 3
	var t := 0.0; var dt := 1.0 / 60.0
	var now := []; var old := []
	for i in XpArt.GRADES: now.append(0); old.append(0)
	var first_seen := {}
	var levels := {}
	while t < secs and not s.over:
		if not s.cards.is_empty():
			s.choose_card(rng.randi_range(0, s.cards.size() - 1))
			s.advance_frame(dt, Vector2.ZERO, Vector2(640, 100))
			t += dt
			continue
		s.invincible = 99.0
		if s.ult_ready() and (s.enemies.size() > 8 or s.BossFlow.fighting(s)): s.try_ultimate()
		s.advance_frame(dt, _bot_move(s), _target(s), true)
		for gem: Dictionary in s.gems:
			if gem.has("probe_seen"): continue
			gem.probe_seen = true
			var units := float(gem.get("units", 1.0))
			var g := XpArt.grade_of(units)
			now[g] += 1
			old[XpArt.grade_of(units / pow(State.xp_unit_growth, s.elapsed / State.XP_UNIT_GROWTH_SECONDS))] += 1
			if not first_seen.has(g): first_seen[g] = int(s.elapsed)
		var minute := int(s.elapsed / 60.0)
		if not levels.has(minute): levels[minute] = s.level
		t += dt
	print("XPGRADES growth=%.2f ship=%s diff=%s seed=%d time=%.0f level=%d now=%s old=%s first_seen=%s levels=%s" % [State.xp_unit_growth, ship, difficulty, seed_v, s.elapsed, s.level, str(now), str(old), str(first_seen), str(levels)])
	quit()
