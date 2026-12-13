extends SceneTree
## 3-2 #22 default (P7-02): a hacked meteor's hit is the ship's-attack share times that meteor's attack against its kind's base
## (damage_scale: difficulty, infection). Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(difficulty: String = "normal") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 21)
	s.difficulty_id = difficulty
	s.apply_ship("spectre")
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 650)
	return s
func hacked(s: RefCounted, kind: int, at: Vector2, scale: float) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.hp = 1.0e7; e.max_hp = 1.0e7; e.speed = 0.0; e.velocity = Vector2.ZERO; e.entered = true; e.screen_time = 10.0
	e.damage_scale = scale
	s.Hack.apply(s, e)
	e.hacked_left = 999
	return e
func first_ally_shot(s: RefCounted, owner: int, seconds: float) -> float:
	for f in int(seconds * 60.0):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if s.cards.size() > 0: s.cards.clear()
		for shot: Dictionary in s.ally_shots:
			if int(shot.get("owner", -1)) == owner: return float(shot.damage)
	return -1.0

func verify() -> void:
	var s := fresh()
	var one: float = s.Hack.ally_hit(s, 1.0)
	check(one > 0.0 and is_equal_approx(s.Hack.ally_hit(s, 1.0, {}), one), "no meteor given: ratio 1")
	check(is_equal_approx(s.Hack.ally_hit(s, 1.0, {"damage_scale": 1.3}), one * 1.3), "a 1.3x meteor hits 1.3x")
	check(is_equal_approx(s.Hack.ally_hit(s, 2.0, {"damage_scale": State.INFECTED_DAMAGE}), one * 2.0 * State.INFECTED_DAMAGE), "an infected-strength meteor doubles, the interval still counts")
	check(is_equal_approx(s.Hack.attack_ratio({"damage_scale": -1.0}), 0.0), "never negative")
	# A fresh meteor on 어려움 carries the difficulty's enemy damage, so its hacked hits are that much stronger.
	var hard := fresh("hard")
	var meteor: Dictionary = hard.spawn_enemy(Vector2(400, 200), 6)
	check(is_equal_approx(hard.Hack.attack_ratio(meteor), float(hard.Difficulty.value(hard, "enemy_damage"))), "어려움 meteor ratio = enemy_damage (%.2f)" % hard.Hack.attack_ratio(meteor))
	# Real shots: two hacked 단발 shooters, one at 1.0 and one at 1.5 -- the stronger one's purple shot is 1.5x.
	var a := fresh()
	var weak := hacked(a, 6, Vector2(300, 200), 1.0)
	var target_a: Dictionary = a.spawn_enemy(Vector2(300, 420), 1)
	target_a.hp = 1.0e7; target_a.max_hp = 1.0e7; target_a.speed = 0.0; target_a.entered = true
	var low := first_ally_shot(a, int(weak.id), 8.0)
	var b := fresh()
	var strong := hacked(b, 6, Vector2(300, 200), 1.5)
	var target_b: Dictionary = b.spawn_enemy(Vector2(300, 420), 1)
	target_b.hp = 1.0e7; target_b.max_hp = 1.0e7; target_b.speed = 0.0; target_b.entered = true
	var high := first_ally_shot(b, int(strong.id), 8.0)
	check(low > 0.0 and high > 0.0, "both hacked shooters fire (%.1f, %.1f)" % [low, high])
	check(low > 0.0 and absf(high / low - 1.5) < 0.03, "the 1.5x meteor's shot is 1.5x (%.3f)" % (high / maxf(0.001, low)))
	# A rammer: the ally share in its ram scales, its small base does not.
	var r := fresh()
	var ram_lo: Dictionary = {"kind": 0, "damage_scale": 1.0}
	var ram_hi: Dictionary = {"kind": 0, "damage_scale": 2.0}
	var base: float = r.Hack.ALLY_BASE_DAMAGE * float(r.threat(0.12)) * float(r.Hack.RAM_PERIOD[0]) / r.Hack.ALLY_ATTACK_PERIOD
	check(is_equal_approx(r.Hack.ram_damage(r, ram_hi) - base, 2.0 * (r.Hack.ram_damage(r, ram_lo) - base)), "a ram's ally share doubles at 2x")
	print("HACK_ATTACK_RATIO_TEST checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
