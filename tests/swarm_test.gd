extends SceneTree
## 스웜 (2026-12-12, docs/ai/MOBILE_PLAN.md): drones from the start, 벌집 mini drones, the three start upgrades, 군단 호출 and the four
## perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Swarm = preload("res://scripts/ships/swarm.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 9)
	s.apply_ship("swarm")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e

func verify() -> void:
	var s := fresh()
	check(s.Ships.ids().has("swarm") and s.ship_module != null, "스웜 exists with its module")
	check(s.drone_count() == 3, "three drones from the start (%d)" % s.drone_count())
	check(is_equal_approx(float(s.ShipKits.weapon("swarm").damage), 1.15 * 0.5), "the main gun is half of 오리온's")
	# 벌집: kills make small drones, four at most, gone after 6 s.
	for k in 6:
		var weak := rock(s, Vector2(300 + 60 * k, 200), 1.0)
		weak.hp = 0.0
		step(s, 1.0 / 60.0, false)
	check(s.ship_module.minis.size() == Swarm.MINI_CAP, "kills bring small drones, %d at most (%d)" % [Swarm.MINI_CAP, s.ship_module.minis.size()])
	var target := rock(s, Vector2(640, 300))
	var bullets_before: int = s.bullets.size()
	step(s, 1.0)
	check(s.bullets.filter(func(b: Dictionary) -> bool: return bool(b.get("drone", false))).size() > 0, "the drones shoot")
	step(s, Swarm.MINI_LIFE)
	check(s.ship_module.minis.is_empty(), "small drones leave after %.0f s" % Swarm.MINI_LIFE)
	check(bullets_before >= 0 and target.hp < target.max_hp, "the target takes hits")
	# 자폭 편대: a dive every 10 s, 300% to the target, +15% damage taken for 4 s, back after 1 s.
	s = fresh("su_swarm_dive")
	target = rock(s, Vector2(640, 300))
	var dove := false
	var away_seen := false
	for f in int(11.0 * 60.0):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, s.player + Vector2(0, -300), false)
		if not s.ship_module.dive.is_empty():
			away_seen = away_seen or s.drone_count() == 2
		if float(target.get("vuln_until", -1.0)) > float(s.elapsed): dove = true
	check(dove and away_seen, "a drone dives, leaves its place and marks the target")
	check(is_equal_approx(float(target.vuln), Swarm.DIVE_VULN), "+15% damage taken")
	var plain := rock(s, Vector2(200, 200))
	var marked := rock(s, Vector2(1000, 200))
	marked.vuln = 0.15; marked.vuln_until = float(s.elapsed) + 4.0
	s.Effects.damage(s, plain, 100.0)
	s.Effects.damage(s, marked, 100.0)
	check(absf((marked.max_hp - marked.hp) - 115.0) < 0.01 and absf((plain.max_hp - plain.hp) - 100.0) < 0.01, "a marked enemy takes 15% more")
	# 방어 드론: guards fly into incoming shots, three blocks each, back 6 s after falling.
	s = fresh("su_swarm_guard")
	s.max_hp = 100.0; s.hp = 100.0; s.shield = 0.0
	step(s, 0.2, false)
	check(s.ship_module.guards.size() == Swarm.GUARDS, "three guard drones")
	for k in 4:
		s.hostile.append({"pos": s.player + Vector2(-200.0 + 130.0 * float(k), -260.0), "velocity": (s.player - (s.player + Vector2(-200.0 + 130.0 * float(k), -260.0))).normalized() * 260.0, "damage": 5.0, "radius": 5.0, "source": 6, "age": 0.0})
	step(s, 1.5, false)
	var blocks := 0
	for guard: Dictionary in s.ship_module.guards: blocks += Swarm.GUARD_BLOCKS - int(guard.blocks)
	check(s.hostile.is_empty() and blocks >= 3, "the guards take incoming shots (%d blocks, %d shots left)" % [blocks, s.hostile.size()])
	check(s.hp >= 99.0, "and the ship is not hit (%.1f)" % s.hp)
	# 여왕벌: no main gun, two more drones, they fire 30% faster.
	s = fresh("su_swarm_queen")
	target = rock(s, Vector2(640, 300))
	step(s, 1.0)
	check(s.drone_count() == 5 and is_equal_approx(s.ship_module.drone_rate(), Swarm.QUEEN_RATE), "five drones firing 30% faster")
	check(s.bullets.filter(func(b: Dictionary) -> bool: return not bool(b.get("drone", false))).is_empty(), "and no main-gun shot")
	# 군단 호출: twice the drones and 50% faster for 6 s, then every drone charges.
	s = fresh()
	target = rock(s, Vector2(640, 300))
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate(), "fixture: the ultimate fires")
	check(s.drone_count() == 6 and is_equal_approx(s.ship_module.drone_rate(), Swarm.ULT_RATE), "the swarm doubles and fires faster")
	var hp_before: float = target.hp
	step(s, Swarm.ULT_TIME + 0.1, false)
	check(s.drone_count() == 3 and target.hp < hp_before, "it ends with a charge (%.0f damage)" % (hp_before - target.hp))
	# Perks.
	s = fresh()
	var both := rock(s, Vector2(640, 300))
	s.stats["perk_swarm_focus"] = 1.0
	s.ship_module.on_hit({"drone": false}, both)
	check(is_equal_approx(s.ship_module.damage_factor({"drone": true}, both), 1.0 + Swarm.FOCUS_BONUS), "집중 사격: +50% on a shared target")
	var drones_only := rock(s, Vector2(400, 300))
	s.ship_module.on_hit({"drone": true}, drones_only)
	check(is_equal_approx(s.ship_module.damage_factor({"drone": true}, drones_only), 1.0 + Swarm.FOCUS_BONUS), "drones among themselves count too (여왕벌)")
	s.stats["perk_swarm_rate"] = 1.0
	check(is_equal_approx(s.ship_module.rate_factor(), 1.0 + 0.05 * 3.0), "군집 가속: +5% a drone")
	s.stats["perk_swarm_lasers"] = 1.0
	step(s, 1.2, false)
	check(s.beams.size() > 0, "레이저 드론 fire beams")
	s = fresh()
	s.stats["perk_swarm_sacrifice"] = 1.0
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0
	s.hurt(1000.0)
	check(not s.dying and is_equal_approx(s.hp, 50.0) and int(s.stat("drone")) == 0, "군단 희생: the drones go, the ship lives at half health")
	step(s, Swarm.SACRIFICE_REBUILD * 3.0 + 0.2, false)
	check(int(s.stat("drone")) == 3, "and the drones come back one by one (%d)" % int(s.stat("drone")))
	check(s.Synergy.pairs_for("swarm")[20][0].id == "perk_swarm_focus", "스웜 has its own perks")
	print("SWARM checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
