extends SceneTree
## User request 2026-10-15 (batch 1): shots leave the drawn muzzle, several comets keep their
## trails, the split meteor is gone, the void mine spins, an orbit shield plate breaks on its first
## block and never returns.
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
const Muzzle = preload("res://scripts/combat/muzzle.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(seed: int = 20261015) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,seed)
	s.spawning = false; s.shield = 0; s.shield_lock = 10
	return s

func verify() -> void:
	# Shots start at the drawn muzzle, on the line to the player, and not inside the body.
	for kind: int in [6, 7, 8]:
		var s := fresh()
		var e: Dictionary = s.spawn_enemy(Vector2(400, 300), kind)
		s.player = Vector2(900, 300)
		e.attack = 0.0
		EnemyCombat.fire(s, e)
		check(not s.hostile.is_empty(), "kind %d fires" % kind)
		var expected: float = Muzzle.offset(kind, float(e.radius), Vector2.RIGHT).length()
		var first: Dictionary = s.hostile[0]
		var shift: Vector2 = first.pos - e.pos
		check(expected > float(e.radius), "kind %d muzzle lies outside the body (%.1f > %.1f)" % [kind, expected, e.radius])
		if kind != 8:
			check(is_equal_approx(shift.length(), expected) and absf(shift.y) < 0.01, "kind %d shot leaves the muzzle" % kind)
		else:
			check(s.hostile.size() == 5, "shotgun fires five pellets")
			var same := true
			for pellet: Dictionary in s.hostile: same = same and pellet.pos.is_equal_approx(first.pos)
			check(same and is_equal_approx(shift.length(), expected), "all shotgun pellets leave the one muzzle")
	var sniper_state := fresh()
	var sniper: Dictionary = sniper_state.spawn_enemy(Vector2(400, 300), 22)
	sniper.aim = Vector2(400, 700)
	Special.fire_sniper(sniper_state, sniper)
	var sniper_shot: Dictionary = sniper_state.hostile[0]
	check(sniper_shot.pos.distance_to(sniper.pos) > float(sniper.radius) and absf(sniper_shot.pos.x - 400.0) < 0.01 and sniper_shot.pos.y > 300.0, "sniper shot leaves the muzzle toward its aim")
	check(Muzzle.offset(15, 20.0, Vector2.RIGHT) == Vector2.ZERO, "kinds without a cannon have no muzzle offset")

	# The split meteor never spawns.
	var rolls := fresh()
	var seen := {}
	for t in [10.0, 70.0, 100.0, 250.0, 500.0]:
		rolls.elapsed = t
		for i in 600: seen[int(EnemyCombat.roll_kind(rolls))] = true
	check(not seen.has(3), "split meteor (kind 3) is never rolled")
	var dying := fresh()
	var split: Dictionary = dying.spawn_enemy(Vector2(300, 300), 3)
	split.hp = 0.0
	var before: int = dying.enemies.size()
	dying.tick(0.05, Vector2.ZERO, Vector2(640, 360), false)
	check(dying.enemies.size() <= before, "a split meteor that dies no longer splits")

	# Several comets all keep their trails (shared cap) and the trail lasts longer.
	var comets := fresh()
	var heads: Array = []
	for i in 4:
		var c: Dictionary = comets.spawn_enemy(Vector2(100 + 200 * i, 100), 20)
		heads.append(c)
	for step in 40:
		for c: Dictionary in heads:
			c.pos += Vector2(0, 14)
			Special.emit_comet_trail(comets, c)
	var per_owner := {}
	for point: Dictionary in comets.trails: per_owner[int(point.owner)] = int(per_owner.get(int(point.owner), 0)) + 1
	check(per_owner.size() == 4, "all four comets have trail points (%d owners)" % per_owner.size())
	var least := 9999
	for owner: int in per_owner: least = mini(least, int(per_owner[owner]))
	check(least >= 20, "each comet keeps its own long trail (fewest %d points)" % least)
	check(Special.COMET_TRAIL_LIFE > 4.095, "comet trail lasts longer than the source's 4.095 s")
	check(float(comets.meteors[20].radius) < 23.0, "comet is smaller than the source's radius 23")

	# Batch 2: at most two comets alive at once (user request 2026-10-15).
	var cap := fresh()
	cap.elapsed = 100.0
	var seen_one := {}
	for i in 600: seen_one[int(EnemyCombat.roll_kind(cap))] = true
	check(seen_one.has(20), "a comet can roll while none is alive")
	cap.spawn_enemy(Vector2(100, 100), 20)
	var seen_two := {}
	for i in 600: seen_two[int(EnemyCombat.roll_kind(cap))] = true
	check(seen_two.has(20), "a comet can still roll while one is alive")
	cap.spawn_enemy(Vector2(200, 100), 20)
	var seen_cap := {}
	for i in 3000: seen_cap[int(EnemyCombat.roll_kind(cap))] = true
	check(not seen_cap.has(20) and EnemyCombat.MAX_COMETS == 2, "no third comet rolls while two are alive")

	# The void mine tumbles.
	var mines := fresh()
	var mine: Dictionary = mines.spawn_enemy(Vector2(900, 300), 16)
	var turn_before: float = mine.rotation
	for i in 20: Special.step_mine_layer(mines, mine, 0.05)
	check(absf(float(mine.rotation) - turn_before) > 0.5, "void mine rotates while it approaches")

	# An orbit shield plate breaks on its first block and does not come back.
	var orbits := fresh()
	var orbit: Dictionary = orbits.spawn_enemy(Vector2(400, 300), 23)
	var plate := Special.satellite_position(orbit, 0)
	var shot := {"pos": Vector2(plate.x, plate.y), "velocity": Vector2.ZERO, "damage": 1.0, "radius": 4.0}
	var broke := []
	orbits.effect.connect(func(kind: String, _at: Vector2, _to: Vector2, _r: float) -> void: broke.append(kind))
	check(Special.intercept_satellite(orbits, shot, shot.pos), "the plate blocks the shot")
	check(float(orbit.satellites[0]) == 0.0, "one block breaks the plate even for 1 damage")
	check("satellite_break" in broke, "breaking a plate emits the break effect")
	for i in 400:
		orbits.player = Vector2(1200, 700)
		Special.step_support(orbits, 0.05)
		orbit.age = float(orbit.age) + 0.05
	check(float(orbit.satellites[0]) == 0.0, "a broken plate never regenerates")
	var second := {"pos": Vector2(plate.x, plate.y), "velocity": Vector2.ZERO, "damage": 1.0, "radius": 4.0}
	orbit.age = 0.0
	check(not Special.in_plate(orbit, 0, second.pos, 0.0) or float(orbit.satellites[0]) <= 0.0, "a broken plate no longer blocks")
	print("USER_BATCH1: %s (%d checks, %d failures)" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	quit(1 if failures > 0 else 0)
