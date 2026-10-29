extends SceneTree
## Attack-power additions of 2026-10-15: 약점 노출, 근접 사격, combo power, dash link.
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 15102026)
	s.spawning = false; s.player = Vector2(600, 400)
	return s

func target(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.pos = at; e.hp = 1000000.0; e.max_hp = e.hp
	return e

func hit(s: RefCounted, e: Dictionary, amount: float = 100.0) -> float:
	var before: float = e.hp
	Effects.impact(s, {"damage": amount, "hit": {}}, e)
	return before - float(e.hp)

func verify() -> void:
	var s := fresh()
	var near := target(s, Vector2(700, 400))
	var far := target(s, Vector2(1200, 400))
	check(is_equal_approx(hit(s, near), 100.0), "without cards a hit does its plain damage")
	s.stats["closeshot"] = 1.0
	check(is_equal_approx(hit(s, near), 170.0), "근접 사격 +70% inside 260 px (2026-10-24)")
	check(is_equal_approx(hit(s, far), 100.0), "근접 사격 does nothing far away")
	s.stats["closeshot"] = 0.0
	s.stats["weakpoint"] = 2.0
	var marked := target(s, Vector2(1200, 300))
	check(is_equal_approx(hit(s, marked), 100.0), "the first hit only marks the target")
	check(is_equal_approx(hit(s, marked), 150.0), "a marked target takes +25% per rank")
	s.elapsed += 3.5
	check(is_equal_approx(hit(s, marked), 100.0), "the mark runs out after three seconds")
	s = fresh()
	var base: float = s.attack_damage()
	s.combo = 50
	check(is_equal_approx(s.attack_damage(), base), "a combo adds no damage")
	s.stamina = 60.0
	check(s.try_dash(Vector2.RIGHT, Vector2.ZERO) and is_equal_approx(s.attack_damage(), base), "a dash adds no damage")
	var ids: Array = s.pool.filter(func(c: Dictionary) -> bool: return c.id in ["weakpoint", "closeshot"])
	check(ids.size() == 2, "both cards are in the pool")
	print("ATTACK_POWER checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
