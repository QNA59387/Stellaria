extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Lines = preload("res://scripts/core/card_lines.gd")
var failures := 0
var checks := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(label)
func verify() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 29)
	s.apply_ship("swift")
	check(not s.available_cards().any(func(c: Dictionary) -> bool: return String(c.effect) in ["freeze", "frost_shot"]), "built-in frost excluded from every reward pool")
	s.stats["rate"] = 1.0; s.stats["luck"] = 1.0; s.stats["drone"] = 1.0
	for id in ["nova_engine", "celestial_luck", "twin"]:
		var pool: Array[Dictionary] = s.available_cards().filter(func(c: Dictionary) -> bool: return String(c.id) == id)
		check(pool.size() == 1 and s.draw_cards(pool, 1, int(pool[0].tier)).size() == 1, "additive one-copy card remains useful: " + id)
	check(not Lines.available(Lines.line_by_id("seeker_dmg"), s.stats, s.owned, 20), "drone does not unlock seeker damage")
	check(Lines.available(Lines.line_by_id("summon_rate"), s.stats, s.owned, 20), "drone unlocks drone rate")
	s.stats["drone"] = 0.0; s.stats["seeker"] = 1.0
	check(not Lines.available(Lines.line_by_id("summon_rate"), s.stats, s.owned, 20), "seeker does not unlock drone rate")
	check(Lines.available(Lines.line_by_id("seeker_dmg"), s.stats, s.owned, 20), "seeker unlocks seeker damage")
	s.stats["crit"] = 0.95; s.stats["execute"] = 2.0
	check(not s.available_cards().any(func(c: Dictionary) -> bool: return String(c.effect) in ["crit", "execute"]), "saturated crit and execution leave reward pool")
	check(not Lines.available(Lines.line_by_id("exec_pct"), s.stats, s.owned, 20), "execution line observes combined cap")
	s.stats["perk_laser"] = 1.0
	check(not s.available_cards().any(func(c: Dictionary) -> bool: return String(c.effect) in ["pierce", "homing", "velocity"]), "laser incompatible rewards excluded")
	s.stats["rate"] = 3.0; s.stats["speed"] = 1.2; s.stats["buff_drop"] = 0.07; s.stats["slow"] = 0.7
	check(not s.available_cards().any(func(c: Dictionary) -> bool: return String(c.effect) in ["rate", "speed", "buff_drop", "slow", "nebula"]), "exhausted fixed limits leave all reward pools")
	check(not s.available_special_cards().any(func(c: Dictionary) -> bool: return String(c.effect) == "slow"), "special slow observes shared cap")
	check(s.available_special_cards().any(func(c: Dictionary) -> bool: return String(c.effect) == "crit"), "composite critical special retains critical damage")
	var laser := State.new()
	laser.setup(root.get_node("App").source_catalog, 30); laser.apply_ship("orion")
	laser.start_upgrade = "su_orion_twin"; laser.stats["perk_laser"] = 1.0
	var enemy: Dictionary = laser.spawn_enemy(laser.player + Vector2.UP * 100, 0)
	enemy.hp = 10000.0; enemy.max_hp = 10000.0
	laser._fire_main(laser.player, Vector2.UP, 1.0, int(enemy.id), true, true)
	# 2026-10-29 (user): the disruption shot stays a shot under the laser; ordinary shots are the beam.
	check(not laser.bullets.is_empty() and bool(laser.bullets[laser.bullets.size() - 1].get("disrupt", false)), "Orion's disruption shot is still fired as a shot under the laser")
	var before := laser.bullets.size()
	laser._fire_main(laser.player, Vector2.UP, 1.0, int(enemy.id), false, false)
	check(laser.bullets.size() == before, "ordinary shots are the laser beam")
	print("CARD_CONFLICT checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
