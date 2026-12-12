extends SceneTree
## P5-01 measurement: what a run scores under the new kill rule (ScoreRules) against the old one (base × combo), so the
## 불가능 unlock (1,000,000 points on 어려움, the user's number) can be judged on the new scale. The same bot as tests/sim.gd.
## Score has no effect on play, so one seed gives the same run under both rules. Args: ship difficulty seconds seed [inv] [old]
## Prints the score every minute and how it ended. Not a test: run it by hand.
const State = preload("res://scripts/core/run_state.gd")
const ScoreRules = preload("res://scripts/core/score_rules.gd")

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
	var difficulty := args[1] if args.size() > 1 else "hard"
	var secs := float(args[2]) if args.size() > 2 else 600.0
	var seed_v := int(args[3]) if args.size() > 3 else 1
	var inv := "inv" in args
	ScoreRules.enabled = not ("old" in args)
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/source_catalog.json"))
	var s = State.new()
	s.setup(catalog, seed_v)
	s.difficulty_id = difficulty
	s.apply_ship(ship)
	s.auto_perk_draw = true
	var rng := RandomNumberGenerator.new(); rng.seed = seed_v * 7 + 3
	var t := 0.0; var dt := 1.0 / 60.0
	var next_mark := 60.0
	var marks := []
	while t < secs and not s.over:
		if not s.cards.is_empty():
			s.choose_card(rng.randi_range(0, s.cards.size() - 1))
			s.advance_frame(dt, Vector2.ZERO, Vector2(640, 100))
			t += dt
			continue
		if inv: s.invincible = 99.0
		if s.ult_ready() and (s.enemies.size() > 8 or s.BossFlow.fighting(s)): s.try_ultimate()
		s.advance_frame(dt, _bot_move(s), _target(s), true)
		if s.elapsed >= next_mark:
			marks.append("%d:%d" % [int(next_mark / 60.0), int(s.score)])
			next_mark += 60.0
		t += dt
	print("SCORESCALE rule=%s ship=%s diff=%s seed=%d inv=%s alive=%s time=%.0f score=%d kills=%d final_boss=%s marks=%s" % [
		"new" if ScoreRules.enabled else "old", ship, difficulty, seed_v, str(inv), str(not s.over), s.elapsed, int(s.score), int(s.kills),
		str(s.final_boss_time != null), " ".join(PackedStringArray(marks))])
	quit()
