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

	# --- #23 구역 절단: every cut is ridden by a real scaled 차원 추격자 (P2-02, 2026-12-12) ---
	var cut_pair := arena(14, 3)
	var cs: RefCounted = cut_pair[0]
	var ce: Dictionary = cut_pair[1]
	Moves.begin(cs, ce, 23)
	var cuts: Array = cs.boss_slashes.duplicate()
	var cutter_ids := {}
	var waited_still := true
	var on_lane := true
	var visible_at_start := true
	var rules_ok := true
	var faced_lane := true
	var moved_on_screen := false
	var cut_steps := int((float(ce.warning) + Moves.action_time(ce, 23) + 1.5) * 60.0)
	var waiting_at := {}
	for step in cut_steps:
		cs.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
		if int(ce.get("move", 0)) == 0 and cs.boss_slashes.is_empty(): break # the next pattern is not this one's
		for x: Dictionary in cs.enemies:
			if String(x.get("mini_cutter", "")) != "slash": continue
			var cut: Dictionary = {}
			for slash: Dictionary in cuts:
				if int(slash.get("cutter", -1)) == int(x.id): cut = slash
			if cut.is_empty(): rules_ok = false; continue
			var a: Vector2 = cut.from
			var b: Vector2 = cut.to
			var off_lane: float = Geometry2D.get_closest_point_to_segment(Vector2(x.pos), a, b).distance_to(Vector2(x.pos))
			if off_lane > 1.0: on_lane = false
			if not cutter_ids.has(int(x.id)):
				cutter_ids[int(x.id)] = true
				if not cs.field.has_point(Vector2(x.pos)): visible_at_start = false
				if int(x.kind) != 26 or not bool(x.get("untargetable", false)) or not is_equal_approx(float(x.hp), 1.0) or not bool(x.get("boss_summoned", false)) or not is_equal_approx(float(x.radius), Moves.slash_cutter_radius(cut)): rules_ok = false
			if Moves.slash_progress(cut) < 0.0:
				if waiting_at.has(int(x.id)) and Vector2(waiting_at[int(x.id)]).distance_to(Vector2(x.pos)) > 0.01: waited_still = false
				waiting_at[int(x.id)] = Vector2(x.pos)
				if Vector2(x.velocity).normalized().dot(a.direction_to(b)) < 0.999: faced_lane = false
			elif cs.field.has_point(Vector2(x.pos)) and Vector2(x.pos).distance_to(Vector2(waiting_at.get(int(x.id), x.pos))) > 200.0:
				moved_on_screen = true
	check(cuts.size() >= 7 and cutter_ids.size() == cuts.size(), "#23: one real cutter for every cut (%d cuts, %d cutters)" % [cuts.size(), cutter_ids.size()])
	check(rules_ok, "#23: the cutters are 차원 추격자 with one health, untargetable boss summons, their hit circle the body drawn")
	check(visible_at_start, "#23: each cutter appears inside the field, where its lane comes in")
	check(waited_still and faced_lane, "#23: a cutter waits still at the edge during its warning, facing along its lane")
	check(on_lane and moved_on_screen, "#23: it dashes along its own lane only, across the screen")
	check(not cs.enemies.any(func(x: Dictionary) -> bool: return x.has("mini_cutter")) and cs.boss_slashes.is_empty(), "#23: the cutters are gone when the pattern ends")

	# The body hits: just inside its reach once (an ordinary hit, shield first), just outside not at all.
	for inside_reach: bool in [true, false]:
		var hp_pair := arena(14, 3)
		var hs: RefCounted = hp_pair[0]
		var he: Dictionary = hp_pair[1]
		Moves.begin(hs, he, 23)
		var lane: Dictionary = hs.boss_slashes[0]
		hs.boss_slashes.assign([lane]) # one vertical cut, the others removed
		var lane_x: float = Vector2(lane.from).x
		var reach: float = Moves.slash_cutter_radius(lane) + hs.hit_radius()
		var centre_offset: Vector2 = hs.hit_center() - hs.player
		hs.player = Vector2(lane_x + reach + (-4.0 if inside_reach else 4.0), 420.0) - centre_offset
		var hp0: float = hs.hp
		var absorbed0: float = hs.shield_absorbed
		var hits0: int = hs.hits_taken
		for step in int((float(lane.at) + Moves.SLASH_TIME + 0.3) * 60.0):
			hs.player = Vector2(lane_x + reach + (-4.0 if inside_reach else 4.0), 420.0) - centre_offset
			hs.invincible = 0.0 # a second touch would show
			hs.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
		if inside_reach:
			var by_shield: float = hs.shield_absorbed - absorbed0
			# The shield takes the whole hit while it has any (RunState.hurt), as every ordinary hit; a lethal one would skip it.
			check(hs.hits_taken - hits0 == 1 and by_shield > 0.0 and is_equal_approx(hs.hp, hp0), "#23: the cutter's body hits once, an ordinary hit the shield takes first (%d hits, shield %.1f, health %.1f)" % [hs.hits_taken - hits0, by_shield, hp0 - hs.hp])
		else:
			check(hs.hits_taken == hits0 and is_equal_approx(hs.shield_absorbed, absorbed0), "#23: a ship just clear of the cutter's body is not hit")

	# Shots: a waiting cutter catches a shot and takes no damage.
	var shot_pair := arena(14, 3)
	var ss: RefCounted = shot_pair[0]
	var se: Dictionary = shot_pair[1]
	Moves.begin(ss, se, 23)
	var waiting: Dictionary = {}
	for step in 120:
		ss.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
		for x: Dictionary in ss.enemies:
			if String(x.get("mini_cutter", "")) == "slash": waiting = x
		if not waiting.is_empty(): break
	if waiting.is_empty(): check(false, "#23: a cutter came for the shot check")
	else:
		ss.bullets.clear()
		ss.bullets.append({"pos": Vector2(waiting.pos) - Vector2(60, 0), "velocity": Vector2(1200, 0), "damage": 50.0, "radius": 4.0, "age": 0.0, "hit": {}, "pierce": 5})
		ss.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
		check(ss.bullets.filter(func(b: Dictionary) -> bool: return is_equal_approx(float(b.damage), 50.0)).is_empty() and is_equal_approx(float(waiting.hp), 1.0) and ss.enemies.has(waiting), "#23: a waiting cutter's body catches a shot and takes no damage")
	# The pattern called off (the boss interrupted, the slashes cleared): its cutters go at once.
	ss.boss_slashes.clear()
	ss.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	check(not ss.enemies.any(func(x: Dictionary) -> bool: return String(x.get("mini_cutter", "")) == "slash"), "#23: cleared cuts take their cutters with them")
	# The boss gone: the cutters with it.
	var gone_pair := arena(14, 3)
	var gs: RefCounted = gone_pair[0]
	var ge: Dictionary = gone_pair[1]
	Moves.begin(gs, ge, 23)
	for step in 90: gs.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	var had_cutters: bool = gs.enemies.any(func(x: Dictionary) -> bool: return String(x.get("mini_cutter", "")) == "slash")
	gs.enemies.erase(ge)
	gs.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	gs.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	check(had_cutters and not gs.enemies.any(func(x: Dictionary) -> bool: return x.has("mini_cutter")), "#23: the boss gone, its cutters go")

	# The half-health mini cutters come where they are called (spawn_enemy used to send them off beyond the edge).
	var mini_pair := arena(14, 3)
	var ms: RefCounted = mini_pair[0]
	var me: Dictionary = mini_pair[1]
	me.evolved = true; me.evolve = 0.0; me.hp = float(me.max_hp) * 0.45
	ms.invincible = 99.0
	ms.BossSpecial.step_mini_cutters(ms, 1.0 / 60.0)
	var minis: Array = ms.enemies.filter(func(x: Dictionary) -> bool: return String(x.get("mini_cutter", "")) == "mini")
	var mini_ok: bool = minis.size() == 1 and Vector2(minis[0].pos).distance_to(Vector2(me.pos) + Vector2(0, float(me.radius) + 40.0)) < 0.5
	var mini_start: Vector2 = minis[0].pos if minis.size() == 1 else Vector2.ZERO
	var mini_travel := 0.0
	var tiny_inside := true
	var saw_tiny := false
	for step in 120:
		ms.BossSpecial.step_mini_cutters(ms, 1.0 / 60.0)
		for x: Dictionary in ms.enemies:
			if String(x.get("mini_cutter", "")) == "mini": mini_travel = maxf(mini_travel, mini_start.distance_to(Vector2(x.pos)))
			if String(x.get("mini_cutter", "")) == "tiny" and int(x.get("tiny_seen", 0)) == 0:
				x.tiny_seen = 1; saw_tiny = true
				if not ms.field.has_point(Vector2(x.pos)): tiny_inside = false
	check(mini_ok, "the half-health mini cutter appears below the boss, where it is called")
	check(mini_travel > 150.0 and saw_tiny and tiny_inside, "it dashes on screen (%.0f px) and its two tiny ones appear in the field" % mini_travel)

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
