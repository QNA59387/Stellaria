extends SceneTree
## 등급 상승's 대성공 is never worse than a success (MASTER_PLAN_V2 P2-01): with nothing two rarities up left, it lifts the card one
## rarity (it used to count as a failure). Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")

func verify() -> void:
	var tried := 0
	for seed_value in 4000:
		var s := State.new()
		s.setup(root.get_node("App").source_catalog, seed_value)
		s.apply_ship("orion")
		s.level = 30
		# No card two rarities above 에픽 (tier 3 -> 5) is left in the pool; one rarity above is.
		s.pool = s.pool.filter(func(c: Dictionary) -> bool: return int(c.tier) != 5)
		var start: Array = s.available_cards().filter(func(c: Dictionary) -> bool: return int(c.tier) == 3)
		if start.is_empty() or s.available_cards().filter(func(c: Dictionary) -> bool: return int(c.tier) == 4).is_empty(): continue
		s.cards = [start[0]]
		s.level_upgrades_left = 1
		# Peek at the roll the try will make: under UPGRADE_DOUBLE it is a 대성공.
		var peek := RandomNumberGenerator.new()
		peek.seed = s.rng.seed
		peek.state = s.rng.state
		if peek.randf() >= s.UPGRADE_DOUBLE: continue
		tried += 1
		var result: String = s.upgrade_level_card(0)
		check(result == "success" and int(s.cards[0].tier) == 4, "a 대성공 with nothing two rarities up lifts the card one (%s, tier %d)" % [result, int(s.cards[0].tier)])
		if tried >= 3: break
	check(tried >= 1, "fixture: a 대성공 roll was found (%d)" % tried)
	print("UPGRADE_FALLBACK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
