extends SceneTree
## Hacked meteors use their own attack on enemies (2026-12-11 user): a hacked 레이저 charges and fires a beam that hurts enemies on it,
## a hacked 돌진 charges through an enemy; a hacked meteor's shots scale with the ship's attack and carry the time between shots, so a
## slow heavy shooter's single hit outweighs a rapid one's; infected meteors cannot be hacked. Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 21)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 650)
	return s
func park(s: RefCounted, kind: int, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.hp = 1.0e7; e.max_hp = 1.0e7; e.speed = 0.0; e.velocity = Vector2.ZERO; e.entered = true; e.screen_time = 10.0
	return e
func run(s: RefCounted, seconds: float) -> void:
	for f in int(seconds * 60.0):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
func verify() -> void:
	# 레이저
	var s := fresh()
	var laser := park(s, 9, Vector2(300, 300))
	var foe := park(s, 0, Vector2(900, 300))
	s.Hack.apply(s, laser)
	laser.hacked_left = 999
	run(s, 3.5)
	check(foe.hp < foe.max_hp, "a hacked 레이저 fires a beam that hurts an enemy (%.0f)" % (float(foe.max_hp) - float(foe.hp)))
	check(is_zero_approx(float(s.damage_taken)) and int(s.hits_taken) == 0, "and never the ship")
	# 돌진
	s = fresh()
	var dasher := park(s, 4, Vector2(300, 300))
	var victim := park(s, 0, Vector2(700, 300))
	s.Hack.apply(s, dasher)
	dasher.hacked_left = 999
	var start: Vector2 = dasher.pos
	run(s, 3.5)
	check(victim.hp < victim.max_hp, "a hacked 돌진 charges through an enemy and hurts it (%.0f)" % (float(victim.max_hp) - float(victim.hp)))
	check(Vector2(dasher.pos).distance_to(start) > 100.0, "it moved toward the enemy")
	# Damage scale: the ship's attack and the time between shots.
	s = fresh()
	var one: float = s.Hack.ally_hit(s, 1.0)
	s.stats.damage = 1.0
	check(is_equal_approx(s.Hack.ally_hit(s, 1.0), one * 2.0), "a hacked meteor's hit grows with the ship's attack")
	check(is_equal_approx(s.Hack.ally_hit(s, 2.0), s.Hack.ally_hit(s, 1.0) * 2.0), "and with the time between its shots")
	# Infected cannot be hacked.
	s = fresh()
	var sick: Dictionary = s.spawn_test_enemy(6, true)
	check(not s.Hack.apply(s, sick), "an infected meteor cannot be hacked")
	print("HACK_TOOLS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
