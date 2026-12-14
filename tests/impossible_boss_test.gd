extends SceneTree
## P4-03..05: Impossible Bosses (+1 phase, nastier scaling, #26 cutter summon, #27 invuln + universal
## dash-parry across all 14 ships, #28 void instakill sanctuary safe-zone & revive compatibility).

const State = preload("res://scripts/core/run_state.gd")
const BossFlow = preload("res://scripts/combat/boss_flow.gd")
const BossPatterns = preload("res://scripts/combat/boss_patterns.gd")
const BossMoves = preload("res://scripts/combat/boss_moves.gd")
const BossSpecial = preload("res://scripts/combat/boss_special.gd")
const Ships = preload("res://scripts/core/ships.gd")

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func _make_state(diff: String, ship: String = "orion") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 42)
	s.difficulty_id = diff
	s.apply_ship(ship)
	s.spawning = false
	return s

func verify() -> void:
	# --- 1. Phase counts: Normal/Hard unchanged, Impossible +1 phase ---
	var s_norm := _make_state("normal")
	var s_hard := _make_state("hard")
	var s_imp := _make_state("impossible")
	check(BossFlow.max_phases(s_norm, 13) == 2 and BossFlow.max_phases(s_norm, 14) == 3, "Normal keeps 2 mid / 3 final phases")
	check(BossFlow.max_phases(s_hard, 13) == 2 and BossFlow.max_phases(s_hard, 14) == 3, "Hard keeps 2 mid / 3 final phases")
	check(BossFlow.max_phases(s_imp, 13) == 3 and BossFlow.max_phases(s_imp, 14) == 4, "Impossible grants +1 phase (3 mid / 4 final)")

	# --- 2. Mid Boss Impossible 3 phases (66% -> Phase 2, 33% -> Phase 3) ---
	var mid := BossFlow.begin(s_imp, 13)
	mid.pos = Vector2(640, 260)
	mid.hp = mid.max_hp * 0.65
	BossFlow.step(s_imp, mid, 0.05, 0.05)
	check(int(mid.phase) == 2, "Impossible Mid Boss enters Phase 2 at <=66% HP")
	mid.hp = mid.max_hp * 0.30
	BossFlow.step(s_imp, mid, 0.05, 0.05)
	check(int(mid.phase) == 3, "Impossible Mid Boss enters Phase 3 at <=33% HP")

	# --- 3. Evolved Final Boss Impossible Phase 4 at <=50% HP ---
	var s_fin := _make_state("impossible")
	var fin := BossFlow.begin(s_fin, 14)
	fin.pos = Vector2(640, 260)
	fin.hp = 0.0
	check(BossFlow.intercept_death(s_fin, fin) and int(fin.phase) == 3 and bool(fin.evolved), "Final Boss evolves to Phase 3")
	fin.evolve = 0.0
	fin.transform = 0.0
	fin.hp = fin.max_hp * 0.45
	BossFlow.step(s_fin, fin, 0.05, 0.05)
	check(int(fin.phase) == 4, "Impossible Evolved Final Boss enters Phase 4 at <=50% HP")
	check(26 in BossPatterns.patterns_for(14, 3, true) and 27 in BossPatterns.patterns_for(14, 3, true) and 28 in BossPatterns.patterns_for(14, 3, true),
		"Impossible Final Boss Phase 3 includes signature patterns #26/#27/#28")
	check(26 not in BossPatterns.patterns_for(14, 3, false), "Normal Final Boss Phase 3 excludes Impossible patterns")

	# --- 4. Nastier telegraph & rest scaling on Impossible only ---
	var e_n := BossFlow.begin(s_norm, 14)
	var e_i := _make_state("impossible")
	var bi := BossFlow.begin(e_i, 14)
	BossMoves.begin(s_norm, e_n, 4)
	BossMoves.begin(e_i, bi, 4)
	check(float(bi.warning) < float(e_n.warning), "Impossible shortens boss pattern telegraph (%.2f < %.2f)" % [float(bi.warning), float(e_n.warning)])
	BossMoves.finish(s_norm, e_n)
	BossMoves.finish(e_i, bi)
	check(float(bi.attack) < float(e_n.attack), "Impossible shortens boss rest between patterns (%.2f < %.2f)" % [float(bi.attack), float(e_n.attack)])

	# --- 5. Pattern #26: Summon warning-locked 차원 추격자 ---
	var s26 := _make_state("impossible")
	var b26 := BossFlow.begin(s26, 14)
	b26.pos = Vector2(640, 260)
	b26.phase = 4
	BossMoves.begin(s26, b26, 26)
	BossMoves.fire(s26, b26)
	var cutters: Array = s26.enemies.filter(func(x: Dictionary) -> bool: return int(x.kind) == 26 and bool(x.get("imp_summon", false)))
	check(cutters.size() == 3, "Pattern #26 in Phase 4 summons 3 차원 추격자 (got %d)" % cutters.size())

	# --- 6. Pattern #27: Invuln barrier + Universal Dash-Parry across ALL 14 SHIPS ---
	for sid: String in Ships.ids():
		var ss := _make_state("impossible", sid)
		var bb := BossFlow.begin(ss, 14)
		bb.pos = Vector2(640, 220)
		ss.player = Vector2(640, 420)
		BossMoves.begin(ss, bb, 27)
		BossMoves.fire(ss, bb)
		check(BossSpecial.shielded(ss, bb), "%s: boss is invulnerable during #27" % sid)
		# Step once to spawn first pink parryable orb
		BossMoves.during(ss, bb, 0.05)
		var orbs: Array = ss.hostile.filter(func(o: Dictionary) -> bool: return bool(o.get("parryable", false)))
		check(orbs.size() >= 1, "%s: #27 spawns pink parryable orb" % sid)
		if not orbs.is_empty():
			# Place ship near orb and dash toward it
			var orb: Dictionary = orbs[0]
			ss.player = Vector2(orb.pos) + Vector2(0, 35.0)
			ss.stamina = ss.max_stamina()
			ss.dash_time = 0.0
			var hp_before := float(bb.hp)
			var dashed: bool = ss.try_dash(Vector2.UP, Vector2(orb.pos))
			if dashed and float(bb.get("imp_invuln", 0.0)) > 0.0:
				ss.advance_frame(0.05, Vector2.UP, Vector2(orb.pos), false)
			check(not BossSpecial.shielded(ss, bb) and float(bb.hp) < hp_before and float(bb.weak) > 0.0,
				"%s: dash-parry shatters imp_invuln, damages boss, and exposes weak window" % sid)

	# --- 7. Pattern #28: Void Instakill Sanctuary (safe inside, lethal outside, respects revive) ---
	var s28_safe := _make_state("impossible")
	var b28_s := BossFlow.begin(s28_safe, 14)
	b28_s.pos = Vector2(640, 240)
	BossMoves.begin(s28_safe, b28_s, 28)
	check(s28_safe.boss_safe.size() == 1 and bool(s28_safe.boss_safe[0].get("lethal", false)), "#28 spawns lethal sanctuary circle")
	var sanc: Dictionary = s28_safe.boss_safe[0]
	s28_safe.player = Vector2(sanc.pos)
	s28_safe.invincible = 0.0
	var hp_safe: float = s28_safe.hp
	BossMoves.advance(s28_safe, float(sanc.delay) + 0.05)
	check(s28_safe.hp == hp_safe and not s28_safe.dying, "standing inside #28 sanctuary takes 0 damage")

	var s28_out := _make_state("impossible")
	var b28_o := BossFlow.begin(s28_out, 14)
	b28_o.pos = Vector2(640, 240)
	s28_out.stats["revive"] = 1.0
	BossMoves.begin(s28_out, b28_o, 28)
	var sanc2: Dictionary = s28_out.boss_safe[0]
	s28_out.player = Vector2(sanc2.pos) + Vector2(300, 0)
	s28_out.invincible = 0.0
	BossMoves.advance(s28_out, float(sanc2.delay) + 0.05)
	check(not s28_out.dying and s28_out.stat("revive") == 0.0, "#28 lethal hit outside sanctuary triggers revive cleanly (never bypasses revives)")

	print("IMPOSSIBLE_BOSS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
