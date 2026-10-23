extends SceneTree
## Headless balance/perf bot. Args: ship seconds seed
const State = preload("res://scripts/core/run_state.gd")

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
	var secs := float(args[1]) if args.size() > 1 else 600.0
	var seed_v := int(args[2]) if args.size() > 2 else 1
	var inv := args.size() > 3 and args[3] == "inv"
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	var s = State.new()
	s.setup(catalog, seed_v)
	s.apply_ship(ship)
	s.auto_perk_draw = true
	var rng := RandomNumberGenerator.new(); rng.seed = seed_v * 7 + 3
	var t := 0.0; var dt := 1.0 / 60.0
	var t0 := Time.get_ticks_usec(); var worst := 0; var maxe := 0; var maxm := 0; var ult_n := 0
	var xp200 := -1.0; var mid_t := -1.0; var fin_t := -1.0
	while t < secs and not s.over:
		if not s.cards.is_empty():
			var n: int = s.cards.size()
			s.choose_card(rng.randi_range(0, n - 1))
			s.advance_frame(dt, Vector2.ZERO, Vector2(640, 100))
			t += dt
			continue
		if inv: s.invincible = 99.0
		var mv := _bot_move(s)
		var tgt := _target(s)
		if s.ult_ready() and (s.enemies.size() > 8 or s.BossFlow.fighting(s)): if s.try_ultimate(): ult_n += 1
		var a := Time.get_ticks_usec()
		s.advance_frame(dt, mv, tgt, true)
		worst = maxi(worst, Time.get_ticks_usec() - a)
		maxe = maxi(maxe, s.enemies.size())
		maxm = maxi(maxm, s.minion_count())
		if mid_t < 0 and s.mid_boss_time != null: mid_t = float(s.mid_boss_time)
		if fin_t < 0 and s.final_boss_time != null: fin_t = float(s.final_boss_time)
		if xp200 < 0 and s.elapsed >= 200.0: xp200 = s.xp_gained
		t += dt
	var wall := (Time.get_ticks_usec() - t0) / 1e6
	print("XPWIN %.0f " % (s.xp_gained - xp200), "RESULT ship=%s seed=%d alive=%s time=%.0f lvl=%d score=%d kills=%d mid=%.0f final=%.0f ult=%d maxEnemies=%d wall=%.1fs avgTick=%.2fms worst=%.1fms dmgTaken=%.0f xp=%.0f minions=%d" % [ship, seed_v, str(not s.over), s.elapsed, s.level, s.score, s.kills if "kills" in s else -1, mid_t, fin_t, ult_n, maxe, wall, wall * 1000.0 / maxf(1.0, t * 60.0), worst / 1000.0, s.damage_taken, s.xp_gained, maxm])
	quit()
