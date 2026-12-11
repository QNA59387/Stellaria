extends SceneTree
## Boss redesign W3-W6 (docs/ai/BOSS_DESIGN.md v2): every pattern of every boss phase runs through
## telegraph, fire and finish and leaves its hazard; later phases are stronger; the final boss's
## first bar ends in its transformation; the weak point multiplies damage; a long fight keeps the
## selection rules.
const State = preload("res://scripts/core/run_state.gd")
const Patterns = preload("res://scripts/combat/boss_patterns.gd")
const Moves = preload("res://scripts/combat/boss_moves.gd")
const CardEffects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 909)
	s.spawning = false
	return s

## A boss of `kind` in `phase`, ready to attack, with a player that cannot die.
func arena(kind: int, phase: int) -> Array:
	var s := fresh()
	var e: Dictionary = s.BossFlow.begin(s, kind)
	s.boss_intro = 0.0
	e.pos = Vector2(640, 260); e.velocity = Vector2.ZERO; e.speed = 0.0
	e.phase = phase; e.screen_time = 5.0; e.age = 5.0
	if kind == 14 and phase >= 3: e.bar = 2
	s.player = Vector2(640, 560)
	s.max_hp = 1.0e9; s.hp = 1.0e9; s.invincible = 0.0
	return [s, e]

## What a pattern leaves on the field right now.
func traces(s: RefCounted, e: Dictionary) -> int:
	return s.hostile.size() + s.boss_slashes.size() + s.boss_hazards.size() + s.boss_marks.size() + s.boss_zones.size() + s.boss_fields.size() + s.boss_safe.size() + s.boss_clones.size() + s.corner_sweeps.size() + s.boss_waves.size() + s.boss_rings.size() + (1 if float(e.get("dash", 0.0)) > 0.0 else 0) + (1 if float(e.get("weak", 0.0)) > 0.0 else 0) + s.enemies.filter(func(x: Dictionary) -> bool: return x.has("burst_timer")).size()

func verify() -> void:
	# --- Every pattern of every phase runs and leaves something ---
	for kind: int in [13, 14]:
		for phase: int in Patterns.PHASE_PATTERNS[kind]:
			for id: int in Patterns.patterns_for(kind, phase):
				var pair := arena(kind, phase)
				var s: RefCounted = pair[0]
				var e: Dictionary = pair[1]
				Moves.begin(s, e, id)
				var seen := 0
				var hp_before: float = s.hp
				var played_anim: bool = s.BossFx.playing(e) == "p%d" % id
				var steps := int((float(e.warning) + Moves.action_time(e, id) + 1.0) * 60.0)
				for step in steps:
					s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
					seen = maxi(seen, traces(s, e))
					if int(e.get("move", 0)) == 0: break
				check(played_anim, "boss %d phase %d pattern %d plays its own body animation" % [kind, phase, id])
				check(seen > 0, "boss %d phase %d pattern %d leaves a hazard" % [kind, phase, id])
				check(int(e.get("move", 0)) == 0 and float(e.attack) > 0.0, "boss %d phase %d pattern %d finishes and rests" % [kind, phase, id])
				check(e.hp > 0, "boss %d phase %d pattern %d leaves its boss alive" % [kind, phase, id])

	# --- Later phases are stronger ---
	var fan: Array = []
	for phase: int in [1, 2]:
		var pair := arena(14, phase)
		var s: RefCounted = pair[0]
		var e: Dictionary = pair[1]
		Moves.begin(s, e, 10)
		for step in 120:
			s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
			if s.hostile.size() > 0: break
		fan.append(s.hostile.size())
	check(fan[0] == 9 and fan[1] == 11, "predicted fan: 9 shots, 11 in the next phase (got %s)" % str(fan))
	var marks: Array = []
	for phase: int in [1, 2]:
		var pair := arena(13, phase)
		var s: RefCounted = pair[0]
		var e: Dictionary = pair[1]
		Moves.begin(s, e, 5)
		marks.append([s.boss_marks.size(), float(s.boss_marks[0].radius), float(e.warning)])
	check(marks[1][0] > marks[0][0] and marks[1][1] > marks[0][1] and marks[1][2] < marks[0][2], "marked blasts: more, bigger and sooner in phase 2 (%s)" % str(marks))
	var lanes: Array = []
	for phase: int in [1, 2]:
		var pair := arena(13, phase)
		Moves.begin(pair[0], pair[1], 1)
		Moves.fire(pair[0], pair[1])
		lanes.append([pair[0].boss_hazards.size(), float(pair[0].boss_hazards[0].width)])
	check(lanes[1][0] > lanes[0][0] and lanes[1][1] > lanes[0][1], "aimed lasers: more and wider in phase 2 (%s)" % str(lanes))
	var clock_pair := arena(13, 2)
	Moves.begin(clock_pair[0], clock_pair[1], 13)
	Moves.fire(clock_pair[0], clock_pair[1])
	var clock: Dictionary = clock_pair[0].boss_hazards[0]
	check(bool(clock.get("clock", false)) and is_equal_approx(absf(float(clock.arc)), Moves.CLOCK_ARC), "clock laser warning stores the exact swept arc")
	check(not is_zero_approx(float(clock.speed)) and is_equal_approx(float(clock.until), Moves.CLOCK_WARN + Moves.CLOCK_ARC / absf(float(clock.speed))), "clock laser warning direction and duration match the live sweep")

	# --- Heavy patterns darken the screen while they telegraph ---
	var pair := arena(13, 2)
	Moves.begin(pair[0], pair[1], 7)
	check(pair[0].boss_charge_left > 0.0, "a heavy pattern's telegraph darkens the edges")
	pair = arena(13, 1)
	Moves.begin(pair[0], pair[1], 1)
	check(pair[0].boss_charge_left == 0.0, "a medium pattern does not")

	# --- Weak point ---
	pair = arena(13, 1)
	var s: RefCounted = pair[0]
	var e: Dictionary = pair[1]
	var before: float = e.hp
	CardEffects.damage(s, e, 100.0)
	var plain: float = before - e.hp
	Moves.begin(s, e, 9); Moves.fire(s, e)
	before = e.hp
	CardEffects.damage(s, e, 100.0)
	check(is_equal_approx(before - e.hp, plain * 1.5), "weak point open: 1.5x damage")

	# --- Final boss: two bars, the evolution, three phases (2026-10-21) ---
	s = fresh()
	e = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	check(is_equal_approx(e.max_hp, 30000.0) and int(e.bar) == 1 and s.BossFlow.PHASES[14] == 3, "final boss: phases 1-2 have 30,000 health (2026-10-29), three phases overall")
	e.hp = s.BossFlow.FINAL_BOSS_HEALTH * 0.49
	s.BossFlow.step(s, e, 0.016, 0.016)
	check(int(e.phase) == 2, "bar 1 below half: phase 2")
	e.hp = 0.0
	s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	check(s.enemies.has(e) and int(e.bar) == 2 and int(e.phase) == 3 and is_equal_approx(e.hp, e.max_hp) and s.BossFx.transforming(e), "bar 1 empty: it evolves and comes back full on bar 2, phase 3")
	check(is_equal_approx(e.max_hp, 50000.0) and bool(e.get("evolved", false)) and bool(e.get("execution_break", false)) and is_equal_approx(s.field_k(), 1.75), "the false execution awakens with the 50,000 health on a field 1.75x as large")
	check(s.final_boss_defeated_at < 0.0, "the transformation is not a defeat")
	before = e.hp
	CardEffects.damage(s, e, 500.0)
	check(is_equal_approx(e.hp, before), "no damage while transforming")
	for step in 300: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	e.hp = e.max_hp * 0.3
	s.BossFlow.step(s, e, 0.016, 0.016)
	check(int(e.phase) == 3, "the evolved form keeps its one phase (no phase 4)")

	# --- A long fight keeps the rules ---
	pair = arena(14, 1)
	s = pair[0]; e = pair[1]
	e.phase = 1
	var order: Array = []
	for step in 60 * 90:
		s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
		var now: int = int(e.get("last_pattern", 0))
		if order.is_empty() or order.back() != now: order.append(now)
		if not s.enemies.has(e): break
	var heavy_twice := 0
	for k in range(1, order.size()):
		if Patterns.weight_of(order[k]) == Patterns.Weight.HEAVY and Patterns.weight_of(order[k - 1]) == Patterns.Weight.HEAVY: heavy_twice += 1
	check(order.size() >= 12, "a 90 s fight runs many patterns (%d)" % order.size())
	check(heavy_twice == 0 and order[1] == Patterns.FIRST[14][1], "starts with the phase's first pattern, never heavy after heavy")

	print("BOSS_MOVES: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
