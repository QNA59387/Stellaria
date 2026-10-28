extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Special = preload("res://scripts/combat/special_enemies.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func fresh(ship := "orion") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 1024)
	s.apply_ship(ship)
	s.spawning = false
	s.treasure_next = INF
	return s

func _initialize() -> void: call_deferred("verify")

func verify() -> void:
	var s := fresh()
	s.hp = s.max_hp + 70.0
	s.advance_frame(0.01, Vector2.ZERO, Vector2.ZERO, false)
	check(s.hp <= s.max_hp, "current health is clamped to maximum health")

	s = fresh()
	s.stats.revive = 1.0
	s.shield = 0.0
	s.hurt(99999.0, true)
	check(not s.dying and is_equal_approx(s.hp, s.max_hp) and s.stat("revive") == 0.0, "revive works against a lethal cutter-style hit")

	s = fresh()
	s.stats.perk_parry = 1.0
	var before: float = s.ult_charge
	s.tick(1.0, Vector2.ZERO, Vector2.ZERO, false)
	var expected: float = float(s.Ultimates.PASSIVE_RATE) * 2.5 * float(s.Ultimates.charge_rate(s.ship_id))
	check(is_equal_approx(s.ult_charge - before, expected), "parry grants +150% automatic ultimate charge")

	s = fresh()
	var prism: Dictionary = s.spawn_enemy(Vector2(640, 260), 17)
	prism.velocity = Vector2.ZERO
	Special.step(s, prism, 0.49, 0.49)
	check(s.prism_waves.is_empty(), "prism waits until it has been visible for half a second")
	Special.step(s, prism, 0.02, 0.02)
	check(s.prism_waves.size() == 6, "prism attacks immediately at the half-second mark")

	s = fresh()
	var mine: Dictionary = s.spawn_enemy(Vector2(900, 400), 16)
	mine.hp = 0.0
	s.tick(0.01, Vector2.ZERO, Vector2.ZERO, false)
	# Arming happens at the start of this tick, then the same 0.01 s simulation
	# step is consumed from the one-second warning.
	check(s.enemies.has(mine) and mine.mine_armed and is_equal_approx(float(mine.warning), 0.99), "a killed void mine enters its one-second warning instead of disappearing")
	s.player = Vector2(0, 0)
	for i in 70: s.tick(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, false)
	check(not s.enemies.has(mine), "the warned void mine detonates once and is removed")

	check(Boss.EVOLVED_HEALTH == 50000.0, "the evolved final boss has 50,000 health")
	print("COMBAT_POLISH_1024 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
