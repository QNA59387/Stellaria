extends SceneTree
## Boss redesign W1 (docs/ai/BOSS_DESIGN.md sections 1-5): pattern table, selection engine and
## phase-up scaling. Pure rules; no boss is spawned.
const Patterns = preload("res://scripts/combat/boss_patterns.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func rng_with(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## Runs `steps` selections through phases as given ([phase, steps] pairs) and returns the order.
func run(boss: int, seed_value: int, plan: Array) -> Array:
	var rng := rng_with(seed_value)
	var e := {"kind": boss}
	var order: Array = []
	for step: Array in plan:
		for i in int(step[1]): order.append(Patterns.next(rng, e, int(step[0])))
	return order

func verify() -> void:
	# --- Table ---
	check(Patterns.PATTERNS.size() == 25 and Patterns.PATTERNS.keys().all(func(id: int) -> bool: return id >= 1 and id <= 25), "twenty-five patterns numbered 1-25 (the dash gimmicks #24, #25 since 2026-10-22)")
	var used: Dictionary = {}
	for boss: int in Patterns.PHASE_PATTERNS:
		for phase: int in Patterns.PHASE_PATTERNS[boss]:
			for id: int in Patterns.PHASE_PATTERNS[boss][phase]: used[id] = true
			check(Patterns.patterns_for(boss, phase).has(Patterns.FIRST[boss][phase]), "first pattern of %d/%d belongs to the phase" % [boss, phase])
	check(used.size() == 23 and not used.has(24) and not used.has(25), "every pattern but the dash-only #24/#25 is used (removed 2026-10-23)")
	check(Patterns.patterns_for(13, 1) == [1, 2, 3, 5, 9] and Patterns.patterns_for(13, 2).size() == 8 and not Patterns.patterns_for(13, 2).has(24), "mid boss phases as designed (#24 removed 2026-10-23)")
	check(Patterns.patterns_for(14, 1).size() == 5 and [17, 20, 21, 22, 23].all(func(id: int) -> bool: return Patterns.patterns_for(14, 3).has(id)) and not Patterns.PHASE_PATTERNS[14].has(4), "final boss phases as designed (the evolved form has one phase, 2026-10-21)")
	# User request 2026-10-20: the two bosses share only the weak point.
	var mid_set := {}
	for phase: int in Patterns.PHASE_PATTERNS[13]:
		for id: int in Patterns.PHASE_PATTERNS[13][phase]: mid_set[id] = true
	var shared: Array = []
	for phase: int in Patterns.PHASE_PATTERNS[14]:
		for id: int in Patterns.PHASE_PATTERNS[14][phase]:
			if mid_set.has(id) and not shared.has(id): shared.append(id)
	check(shared == [9], "mid and final boss share only the weak point (got %s)" % [shared])
	check(Patterns.FIRST[13][1] == 1 and Patterns.FIRST[14][1] == 4, "design's first patterns: aimed laser (mid), spiral (final)")
	for boss: int in Patterns.PHASE_PATTERNS:
		var phases: Array = Patterns.PHASE_PATTERNS[boss].keys()
		for k in range(1, phases.size()):
			var earlier: Array = Patterns.patterns_for(boss, phases[k - 1])
			var later: Array = Patterns.patterns_for(boss, phases[k])
			# Phase 3 of the final boss starts a new set (design section 5); other phases keep the old ones.
			if boss == 14 and phases[k] == 3: continue
			check(earlier.all(func(id: int) -> bool: return later.has(id)), "boss %d phase %d keeps earlier patterns (made stronger)" % [boss, phases[k]])

	# --- Determinism and hard rules ---
	var plan := [[1, 300], [2, 300]]
	check(run(13, 77, plan) == run(13, 77, plan), "same seed, same order (mid boss)")
	var final_plan := [[1, 200], [2, 200], [3, 200]]
	var a := run(14, 5, final_plan)
	check(a == run(14, 5, final_plan) and a != run(14, 6, final_plan), "same seed same order, other seed other order (final boss)")
	var repeats := 0
	var heavy_twice := 0
	var outside := 0
	for order: Array in [run(13, 11, plan), a]:
		for i in range(1, order.size()):
			if order[i] == order[i - 1]: repeats += 1
			if Patterns.weight_of(order[i]) == Patterns.Weight.HEAVY and Patterns.weight_of(order[i - 1]) == Patterns.Weight.HEAVY: heavy_twice += 1
	check(repeats == 0, "never the same pattern twice in a row")
	check(heavy_twice == 0, "never heavy after heavy")
	var b := run(14, 9, final_plan)
	for i in b.size():
		var phase := 1 + i / 200
		if not Patterns.patterns_for(14, phase).has(b[i]): outside += 1
	check(outside == 0, "only patterns of the current phase")
	check(b[0] == 4 and b[200] == Patterns.FIRST[14][2] and b[400] == Patterns.FIRST[14][3], "each phase opens with its fixed pattern")

	# --- Weights ---
	var rng := rng_with(123)
	var light_after_heavy := 0
	var trials := 20000
	for i in trials:
		if Patterns.weight_of(Patterns.choose(rng, 13, 1, 2, 1)) == Patterns.Weight.LIGHT: light_after_heavy += 1
	var share := float(light_after_heavy) / float(trials)
	check(absf(share - 0.7) < 0.02, "a light pattern follows a heavy one 70%% of the time (got %.3f)" % share)
	var weak_otherwise := 0
	for i in trials:
		if Patterns.choose(rng, 13, 1, 3, 1) == 9: weak_otherwise += 1
	check(weak_otherwise == 0, "the weak point only comes after a heavy pattern")
	# Link pair: after 돌진 (2) the mid boss favours 정지·전환 링 (3) and 표시 폭발 (5) x2.5 over 조준 레이저 (1).
	var tally := {}
	for i in trials * 2:
		var id := Patterns.choose(rng, 13, 1, 2, 0)
		tally[id] = int(tally.get(id, 0)) + 1
	var linked := float(int(tally.get(3, 0)) + int(tally.get(5, 0))) * 0.5
	var plain := float(int(tally.get(1, 0)))
	check(plain > 0.0 and absf(linked / plain - 2.5) < 0.35, "link pair weighted x2.5 (got %.2f)" % (linked / maxf(plain, 1.0)))
	# After the weak point the links of the heavy pattern before it still apply.
	tally = {}
	for i in trials * 2:
		var id := Patterns.choose(rng, 13, 1, 9, 2)
		tally[id] = int(tally.get(id, 0)) + 1
	linked = float(int(tally.get(3, 0)) + int(tally.get(5, 0))) * 0.5
	plain = float(int(tally.get(1, 0)))
	check(plain > 0.0 and absf(linked / plain - 2.5) < 0.35 and not tally.has(9), "after the weak point: links of the heavy before it, no second weak point")

	# --- Phase-up scaling (design section 2) ---
	check(is_equal_approx(Patterns.telegraph(5, 13, 1), 1.0) and is_equal_approx(Patterns.telegraph(5, 13, 2), 0.9), "telegraph -12% per phase with the mid boss floor 0.9")
	check(is_equal_approx(Patterns.telegraph(5, 14, 4), maxf(0.7, pow(0.88, 3))) and Patterns.telegraph(9, 14, 4) >= 0.7 - 0.0001, "final boss telegraph floor 0.7")
	check(is_equal_approx(Patterns.radius(5, 2), 70.0 * 1.15) and is_equal_approx(Patterns.radius(5, 4), 70.0 * 1.45) and is_equal_approx(Patterns.radius(5, 9), 70.0 * 1.45), "radius +15% per phase, capped at +45%")
	check(Patterns.count(10, 1) == 9 and Patterns.count(10, 2) == 11 and Patterns.count(10, 3) == 13 and Patterns.count(10, 3, 5) == 5, "count +20% per phase, within the shot cap")
	check(is_equal_approx(Patterns.shake(2, 2), 13.5) and is_equal_approx(Patterns.shake(2, 4), 20.0) and is_equal_approx(Patterns.shake_time(3), 1.2), "shake x(1+0.35(n-1)) capped at x2, time +10% per phase")
	check(Patterns.colour(1) != Patterns.colour(2) and Patterns.colour(4) == Patterns.COLOUR_RAMP[3] and Patterns.colour(7) == Patterns.COLOUR_RAMP[3], "colour ramp by phase")
	check(is_equal_approx(Patterns.pitch(3), -2.0), "one semitone lower per phase")
	for id: int in Patterns.PATTERNS:
		var min_telegraph := 1.2 if Patterns.weight_of(id) == Patterns.Weight.HEAVY else 0.7
		if Patterns.telegraph(id, 14, 1) < min_telegraph - 0.0001: check(false, "pattern %d telegraph below the design minimum" % id)
	check(true, "telegraph minimums (0.7 s, heavy 1.2 s) at phase 1")

	print("BOSS_PATTERNS: ", "PASS" if failures == 0 else "FAIL", " (", checks, " checks, ", failures, " failures)")
	quit(0 if failures == 0 else 1)
