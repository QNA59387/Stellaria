extends SceneTree
## The revive rules (MASTER_PLAN_V2 P1-04): every revive -- 부활 cards, 최후의 반격 and the ships' own tier 3 B perks -- pushes the
## meteors around and leaves exactly one second of invulnerability (a 피격 무적 card does not stretch it); 순간 동결 pushes too.
## Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(ship: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship(ship)
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.player = Vector2(640, 500)
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 99.0
	s.stats["hurt_invuln"] = 2.0 # would stretch the fatal hit's own invulnerability to 3 s
	return s
func rock(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = 1.0e7; e.hp = 1.0e7; e.speed = 0.0; e.entered = true; e.velocity = Vector2.ZERO
	return e

func verify() -> void:
	var cases := [["orion", "revive"], ["orion", "perk_lastword"], ["mirror", "perk_mirror_revive"], ["reaper", "perk_reaper_evade"],
		["oracle", "perk_oracle_vision"], ["graviton", "perk_graviton_reverse"], ["swarm", "perk_swarm_sacrifice"]]
	for pair: Array in cases:
		var s := fresh(String(pair[0]))
		s.stats[String(pair[1])] = 1.0
		if String(pair[0]) == "mirror": s.ship_module.step(1.0 / 60.0) # its disc exists
		var near := rock(s, s.player + Vector2(120, 0))
		s.hurt(1000.0)
		check(not s.dying, "%s %s: the fatal hit is held off" % pair)
		check(is_equal_approx(s.invincible, s.REVIVE_INVULN), "%s %s: exactly 1 s untouchable (%.2f)" % [pair[0], pair[1], s.invincible])
		check(Vector2(near.velocity).x > 0.0 or near.hp <= 0.0 or bool(near.get("held_until", -1.0) > s.elapsed), "%s %s: the meteor beside it is pushed away" % pair)
	# 스펙터 spends a hacked meteor.
	var sp := fresh("spectre")
	sp.stats["perk_spectre_backup"] = 1.0
	var ally := rock(sp, sp.player + Vector2(0, -200))
	ally.hacked_left = 50
	var pushed := rock(sp, sp.player + Vector2(120, 0))
	sp.hurt(1000.0)
	check(not sp.dying and is_equal_approx(sp.invincible, sp.REVIVE_INVULN) and Vector2(pushed.velocity).x > 0.0, "spectre 백업 복원: 1 s, pushed")
	# 순간 동결 pushes as well now, then freezes.
	var sw := fresh("swift")
	sw.stats["perk_ice_revive"] = 1.0
	var iced := rock(sw, sw.player + Vector2(120, 0))
	sw.hurt(1000.0)
	for f in int(round((sw.SwiftKit.STASIS_TIME + 0.1) * 60.0)): sw.advance_frame(1.0 / 60.0, Vector2.ZERO, sw.player, false)
	check(not sw.dying and (Vector2(iced.get("ice_velocity", Vector2.ZERO)).x > 0.0 or Vector2(iced.velocity).x > 0.0), "순간 동결: the meteors around are pushed (and frozen)")
	print("REVIVE_RULES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
