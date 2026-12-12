extends SceneTree
## P5-04 [XP-TIER-LADDER, XP-TIER-LOOK, XP-DROP-GROWTH, XP-REQ-GROWTH]: seven crystal grades (1-5 일반 … 601+ 신성), an ordinary
## crystal worth 1.5 times as many units every 5 minutes while the experience itself (and so the levelling) is unchanged, and the
## high grades actually forming late in a run. Headless; the distribution over a real bot run is tests/xp_grade_probe.gd.
const State = preload("res://scripts/core/run_state.gd")
const XpArt = preload("res://scripts/ui/xp_art.gd")
const Progression = preload("res://scripts/core/progression_flow.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func near(a: float, b: float, tol: float = 1.0e-3) -> bool:
	return absf(a - b) <= tol * maxf(1.0, absf(b))
func _initialize() -> void: call_deferred("verify")
func fresh(elapsed: float) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 5)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = elapsed
	s.player = Vector2(640, 660)
	return s
## The crystal an ordinary (or infected) kill drops at `elapsed`.
func drop(elapsed: float, infected: bool = false) -> Dictionary:
	var s := fresh(elapsed)
	var e: Dictionary = s.spawn_enemy(Vector2(300, 200), 0)
	e.infected = infected
	s.gems.clear()
	s._drop_gem(e)
	return s.gems[0]

func verify() -> void:
	# --- the ladder -----------------------------------------------------------------------------------------------------------
	check(XpArt.GRADES == 7 and XpArt.COLOURS.size() == 7 and XpArt.NAMES.size() == 7, "seven grades with a colour and a name each")
	var rows := [[1, 0], [5, 0], [6, 1], [15, 1], [16, 2], [40, 2], [41, 3], [100, 3], [101, 4], [250, 4], [251, 5], [600, 5], [601, 6], [5000, 6]]
	for row: Array in rows:
		check(XpArt.grade_of(float(row[0])) == int(row[1]), "%d units -> %s" % [row[0], XpArt.NAMES[row[1]]])
	var distinct := true
	for i in XpArt.COLOURS.size():
		for j in range(i + 1, XpArt.COLOURS.size()):
			if (XpArt.COLOURS[i] as Color).is_equal_approx(XpArt.COLOURS[j]): distinct = false
	check(distinct, "every grade has its own colour")
	for grade in XpArt.GRADES:
		check(ResourceLoader.exists("res://assets/xp/xp_%d.png" % grade), "the %s crystal is baked" % XpArt.NAMES[grade])
	var world_src := FileAccess.get_file_as_string("res://scripts/combat/world.gd")
	check(world_src.contains("xp_5.png") and world_src.contains("xp_6.png"), "the field draws 신화 and 신성 with their own images")

	# --- drops: more units later, the same experience ------------------------------------------------------------------------
	var expected := {0.0: 1.0, 300.0: 1.5, 600.0: 2.25, 900.0: 3.375}
	for t: float in expected:
		var gem := drop(t)
		# 3%: the experience is a whole number, the unit is not.
		check(near(float(gem.units), float(expected[t]), 3.0e-2), "an ordinary crystal at %d s is %.3f units (%.3f)" % [int(t), float(expected[t]), float(gem.units)])
		var old_value := int(6.0 * State.ORDINARY_XP_BONUS * pow(1 + t / 180.0, 1.25))
		check(int(gem.value) == old_value, "its experience at %d s is unchanged (%d)" % [int(t), old_value])
	check(near(float(drop(600.0, true).units), 2.0 * float(drop(600.0).units), 2.0e-2), "an infected crystal is still twice an ordinary one")
	var early := drop(30.0)
	check(XpArt.grade_of(float(early.units)) == 0, "early crystals stay 일반")
	# Level requirement: unchanged in experience (levelling exactly as fast as before).
	var s := fresh(0.0)
	s.level = 20
	s.xp = 1.0e9
	s._check_level()
	check(int(s.next_xp) == int(2.4 * (36 + 21 * 9 + pow(13, 1.6) * 3)), "the level requirement keeps its formula")
	# Boss experience follows the same unit: at 14:00 its crystals are 1.5^2.8 times the units they were before P5-04.
	var b2 := fresh(840.0); b2.next_xp = 900; b2.drop_boss_experience(Vector2(640, 300), 3.0)
	var old_unit := 6.0 * State.ORDINARY_XP_BONUS * pow(1 + 840.0 / 180.0, 1.25)
	check(near(float(b2.gems[0].units), float(b2.gems[0].value) / old_unit * pow(1.5, 2.8), 1.0e-3), "a boss shower's crystals grow with the same unit")

	# --- merging reaches the high grades late, not early --------------------------------------------------------------------
	for case: Array in [[0.0, 80, 3], [900.0, 80, 5], [1500.0, 80, 6]]:
		var m := fresh(float(case[0]))
		m.player = Vector2(1200, 680)
		var unit := float(drop(float(case[0])).units)
		for i in int(case[1]):
			m.gems.append({"pos": Vector2(250 + (i % 9) * 6, 200 + (i / 9) * 6), "value": 10, "units": unit, "age": 0.0, "velocity": Vector2.ZERO, "attract": 0.0})
		for frame in 240: Progression.tick_merges(m, 1.0 / 60.0)
		var best := 0
		for gem: Dictionary in m.gems: best = maxi(best, XpArt.grade_of(float(gem.units)))
		check(best == int(case[2]), "%d ordinary crystals at %d s merge into %s (got %s)" % [case[1], int(case[0]), XpArt.NAMES[case[2]], XpArt.NAMES[best]])
	print("XP_TIERS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
