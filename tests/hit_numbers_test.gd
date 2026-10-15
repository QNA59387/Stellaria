extends SceneTree
## Damage indicators (2026-10-16): the model (merge, expiry, kinds) and the signal plumbing from real hits.
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const HitNumbers = preload("res://scripts/ui/hit_numbers.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 16102029)
	s.spawning = false; s.player = Vector2(600, 400); s.hp = 100000; s.max_hp = 100000
	return s

func target(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.pos = at; e.hp = 1000000.0; e.max_hp = e.hp
	return e

func verify() -> void:
	# --- The model.
	var model := HitNumbers.new()
	var first := model.add(Vector2(100, 100), 20.0, "", 7, false)
	check(model.numbers.size() == 1 and not first.is_empty(), "a hit shows one number")
	model.step(0.1)
	var merged := model.add(Vector2(100, 100), 15.0, "", 7, false)
	check(model.numbers.size() == 1 and is_equal_approx(float(merged.amount), 35.0) and float(merged.bump) > 0.0 and float(merged.age) < 0.1, "a second hit on the same enemy merges and bumps")
	model.add(Vector2(100, 100), 9.0, "", 8, false)
	check(model.numbers.size() == 2, "another enemy gets its own number")
	model.add(Vector2(100, 100), 40.0, "crit", 7, false)
	model.add(Vector2(100, 100), 40.0, "crit", 7, false)
	check(model.numbers.size() == 4, "crits never merge")
	model.add(Vector2(100, 100), 0.2, "", 9, false)
	check(model.numbers.size() == 4, "a hit under one point shows nothing")
	model.add(Vector2(100, 100), 0.0, "execute", 9, true)
	model.add(Vector2(100, 100), 0.0, "block", 10, false)
	check(model.numbers.size() == 6 and HitNumbers.text_of(model.numbers[4]) == "처형!" and HitNumbers.text_of(model.numbers[5]) == "막힘", "execute and block carry words")
	check(not model.shards.is_empty(), "a killing blow throws shards")
	model.add(Vector2(100, 100), 12.0, "burn", 11, false)
	model.step(0.3)
	var burn := model.add(Vector2(100, 100), 12.0, "burn", 11, false)
	check(is_equal_approx(float(burn.amount), 24.0), "burn ticks merge into one number for longer")
	model.step(2.0)
	check(model.numbers.is_empty() and model.shards.is_empty(), "numbers and shards expire")
	for i in 100: model.add(Vector2(i, 0), 5.0, "", 1000 + i, false)
	check(model.numbers.size() <= HitNumbers.MAX, "the number of live numbers is capped")
	check(HitNumbers.format_amount(7.0) == "7" and HitNumbers.format_amount(1234.0) == "1.2K" and HitNumbers.format_amount(23456.0) == "23K" and HitNumbers.format_amount(2500000.0) == "2.5M", "amounts are shortened")
	# --- Plumbing from real hits.
	var s := fresh()
	var seen: Array = []
	s.damaged.connect(func(at: Vector2, amount: float, tag: String, id: int, lethal: bool) -> void: seen.append({"amount": amount, "tag": tag, "id": id, "lethal": lethal}))
	var foe := target(s, Vector2(900, 400))
	Effects.damage(s, foe, 30.0)
	check(seen.size() == 1 and is_equal_approx(seen[0].amount, 30.0) and seen[0].tag == "" and not seen[0].lethal, "damage emits one hit")
	seen.clear()
	Effects.impact(s, {"damage": 50.0, "hit": {}, "crit": true}, foe)
	check(seen.size() >= 1 and seen[0].tag == "crit", "a crit shot is tagged crit")
	seen.clear()
	foe.burn_time = 1.0; foe.burn = 3.0
	Effects.advance_status(s, 0.1)
	check(seen.any(func(h: Dictionary) -> bool: return h.tag == "burn"), "burning damage is tagged burn")
	seen.clear()
	var weak := target(s, Vector2(950, 400))
	weak.hp = 10.0
	Effects.damage(s, weak, 50.0)
	check(seen.size() == 1 and seen[0].lethal, "a killing hit is flagged lethal")
	seen.clear()
	s.stats["shock_shot"] = 1.0
	var near_a := target(s, Vector2(1000, 400))
	Effects.impact(s, {"damage": 40.0, "hit": {}}, foe)
	check(seen.any(func(h: Dictionary) -> bool: return h.tag == "shock"), "chain lightning is tagged shock")
	# A fired crit carries the flag.
	s = fresh()
	s.stats["crit"] = 2.0 # the crit chance is capped at 80%
	target(s, Vector2(900, 400))
	s.aim = Vector2.RIGHT
	var crit_bullets := 0
	for i in 40:
		s.fire_timer = 0.0
		s.tick(0.02, Vector2.ZERO, Vector2(900, 400), true)
	for bullet: Dictionary in s.bullets:
		if bool(bullet.get("crit", false)): crit_bullets += 1
	check(crit_bullets > 0, "crit shots carry the crit flag (%d)" % crit_bullets)
	print("HIT_NUMBERS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
