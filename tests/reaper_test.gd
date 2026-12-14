extends SceneTree
## 리퍼 (2026-12-12, docs/ai/MOBILE_PLAN.md): the lying scythes, the instants and the bleed, the recall, the cap of 10 (9 + 9 -> 8
## back), 처형 and its lines, a boss's bar ending, the three start upgrades, 처형의 시간 and the four perks. Headless.
const State = preload("res://scripts/core/run_state.gd")
const Reaper = preload("res://scripts/ships/reaper.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("reaper")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0 # no crits: the numbers below compare exact damage
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300)) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e
func count(m: RefCounted, state: int) -> int:
	return m.scythes.filter(func(one: Dictionary) -> bool: return int(one.state) == state and not bool(one.red)).size()

func verify() -> void:
	# --- a throw lies where it lands; throw + landing instants, then the bleed it keeps up ----------------------------
	var s := fresh()
	var m: RefCounted = s.ship_module
	check(m != null and m.own_gun(), "리퍼 throws its own scythes")
	var target := rock(s, Vector2(640, 300))
	step(s, 1.0 / 60.0)
	m.throw_timer = 99.0 # one throw only
	step(s, 0.6, false)
	check(s.bullets.filter(func(b: Dictionary) -> bool: return not bool(b.get("drone", false))).is_empty(), "no bullets")
	check(m.scythes.size() == 1 and int(m.scythes[0].state) == Reaper.LYING, "the scythe lies where it landed")
	check(m.scythes.size() == 1 and Vector2(m.scythes[0].pos).distance_to(target.pos) < 1.0, "on its target")
	var hit: float = m.hit_damage()
	var lost: float = target.max_hp - target.hp
	check(lost >= hit * 0.6 * 0.99 and lost <= hit * (0.6 + 2.0 * Reaper.BLEED) * 1.01, "throw and landing: 30%% + 30%% at once (%.1f of a %.1f hit)" % [lost, hit])
	target.hp = target.max_hp
	step(s, 3.0, false)
	lost = target.max_hp - target.hp
	check(float(target.reap_time) > Reaper.BLEED_TIME - 0.25, "a lying scythe keeps the bleed up")
	check(lost >= hit * Reaper.BLEED * 14.0 * 0.99 and lost <= hit * Reaper.BLEED * 16.0 * 1.01, "7.5%% every 0.2 s (%.1f in 3 s)" % lost)
	check(float(target.reap_time) <= Reaper.BLEED_TIME, "the bleed never runs longer than 3 s")
	# --- the recall: the way back hits again, then the bleed runs out ---------------------------------------------------
	target.hp = target.max_hp
	check(m.ship_action(Vector2.ZERO), "right click calls the scythes back")
	step(s, 1.0 / 60.0, false)
	check(count(m, Reaper.BACK) == 1, "it flies back")
	lost = target.max_hp - target.hp
	check(lost >= hit * 0.3 * 0.99 and lost <= hit * (0.3 + Reaper.BLEED) * 1.01, "and hits on the way (%.1f)" % lost)
	step(s, 0.6, false)
	check(m.scythes.is_empty(), "back at the ship")
	step(s, 3.2, false)
	check(float(target.reap_time) <= 0.0 and m.bleeding.is_empty(), "the bleed ends 3 s after the last touch")
	check(not m.ship_action(Vector2.ZERO), "nothing out: the button does nothing")
	# --- 10 at most: 9 lying + 9 more -> the 8 that do least come back as soon as they land --------------------------------
	s = fresh()
	m = s.ship_module
	s.stats["shots"] = 8.0
	check(m.throw_count() == 9, "shot-count cards throw more at once (%d)" % m.throw_count())
	var row: Array = []
	for k in 9: row.append(rock(s, Vector2(640.0 + (float(k) - 4.0) * Reaper.SPREAD, 300.0)))
	m._throw(Vector2(640, 300), 1.0)
	step(s, 0.6, false)
	check(m.lying_count() == 9, "nine lie on the row")
	var first_ids: Array = m.scythes.map(func(one: Dictionary) -> int: return int(one.id))
	m._throw(Vector2(640, 110), 1.0)
	step(s, 0.7, false)
	check(m.lying_count() == 10 and count(m, Reaper.BACK) == 8, "nine more: eight come back, ten lie (%d lying, %d back)" % [m.lying_count(), count(m, Reaper.BACK)])
	var lying_first := 0
	for one: Dictionary in m.scythes:
		if int(one.state) == Reaper.LYING and first_ids.has(int(one.id)): lying_first += 1
	check(lying_first == 9, "the ones on enemies stay, the empty ones come back (%d of the first nine lie)" % lying_first)
	s = fresh()
	m = s.ship_module
	for k in 11:
		m._throw(Vector2(160.0 + 90.0 * float(k), 200.0), 1.0)
		step(s, 0.1, false)
	step(s, 0.8, false)
	check(m.lying_count() == Reaper.CAP, "single throws stop at ten (%d)" % m.lying_count())
	# --- 연속 사격: a second throw at the next enemy --------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.stats["double_tap"] = 1.0
	var aimed := rock(s, Vector2(640, 300))
	var next := rock(s, Vector2(760, 300))
	step(s, 1.0 / 60.0)
	m.throw_timer = 99.0
	step(s, 0.7, false)
	check(m.scythes.size() == 2 and m.scythes.any(func(one: Dictionary) -> bool: return Vector2(one.pos).distance_to(next.pos) < 1.0), "연속 사격 throws again at the next enemy")
	# --- 처형 ------------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.max_hp = 1000.0; s.hp = 500.0
	var low := rock(s, Vector2(640, 300), 1000.0)
	low.hp = 100.0 + m.hit_damage() * Reaper.INSTANT * 0.5 # one instant takes it under 10%
	m._throw(Vector2(low.pos), 1.0)
	step(s, 0.6, false)
	check(not s.enemies.has(low), "an enemy left at 10% is executed")
	check(absf(s.hp - 510.0) < 0.5, "and the ship heals 1%% of its maximum health (%.1f)" % s.hp)
	check(is_equal_approx(s.Synergy.execute_threshold(s, 0.0), 0.1) and is_equal_approx(s.Synergy.execute_threshold(s, 0.0, true), 0.1), "the line: 10%, bosses 10%")
	s.stats["execute"] = 2.0
	check(is_equal_approx(s.Synergy.execute_threshold(s, 2.0), 0.6) and is_equal_approx(s.Synergy.execute_threshold(s, 2.0, true), 0.1), "cards take it to 60%, bosses stay at 10%")
	check(not s.card_compatible({"id": "exec_pct", "effect": "exec_pct"}), "no more execution cards at the cap")
	var up := fresh("su_reaper_executioner")
	up.stats["execute"] = 2.0
	check(up.card_compatible({"id": "exec_pct", "effect": "exec_pct"}), "처형 집행자: still offered at 60%")
	up.stats["exec_pct"] = 40.0
	check(is_equal_approx(up.Synergy.execute_threshold(up, 2.0), 0.8) and is_equal_approx(up.Synergy.execute_threshold(up, 2.0, true), 0.2), "처형 집행자: 80%, bosses 20%")
	var orion := State.new()
	orion.setup(root.get_node("App").source_catalog, 11)
	orion.apply_ship("orion")
	orion.stats["execute"] = 2.0
	check(is_equal_approx(orion.Synergy.execute_threshold(orion, 2.0), 0.5) and orion.Synergy.execute_threshold(orion, 2.0, true) == 0.0, "other ships: 50% and never a boss")
	# --- a boss's bar ends: the mid boss dies, the final boss's first bar evolves ------------------------------------------
	s = fresh()
	m = s.ship_module
	var mid: Dictionary = s.spawn_enemy(Vector2(640, 250), 13)
	mid.phase = 2 # already past its half (the phase change at 50% would freeze the world for a moment)
	mid.hp = mid.max_hp * 0.1 + 1.0
	m._throw(Vector2(mid.pos), 1.0)
	step(s, 0.6, false)
	check(not s.enemies.has(mid), "a boss at 10% is executed (the mid boss is beaten)")
	s = fresh()
	m = s.ship_module
	var final_boss: Dictionary = s.BossFlow.begin(s, 14)
	s.boss_intro = 0.0
	final_boss.pos = Vector2(640, 250)
	final_boss.entered = true
	final_boss.phase = 2
	final_boss.hp = final_boss.max_hp * 0.1 + 1.0
	m._throw(Vector2(final_boss.pos), 1.0)
	step(s, 0.6, false)
	check(s.enemies.has(final_boss) and int(final_boss.get("bar", 1)) == 2 and int(final_boss.phase) == 3, "the final boss's first bar ends: it evolves into phase 3 (bar %d, phase %d)" % [int(final_boss.get("bar", 1)), int(final_boss.phase)])
	# --- 영혼 수확 and 숨통 끊기 -------------------------------------------------------------------------------------------------
	var plain := fresh()
	var soul := fresh("su_reaper_soul")
	for pair: Array in [[plain, 0], [soul, 1]]:
		var run: RefCounted = pair[0]
		run.ult_charge = 0.0
		var weak := rock(run, Vector2(640, 300), 1000.0)
		weak.hp = 50.0
		run.ship_module._throw(Vector2(weak.pos), 1.0)
		step(run, 0.6, false)
	check(absf((soul.ult_charge - plain.ult_charge) - Reaper.SOUL_CHARGE) < 0.01, "영혼 수확: an execution charges 1%% of the ultimate (%.2f vs %.2f)" % [soul.ult_charge, plain.ult_charge])
	var finish := fresh("su_reaper_finish")
	var hurt_boss: Dictionary = finish.spawn_enemy(Vector2(640, 250), 13)
	hurt_boss.hp = hurt_boss.max_hp * 0.5
	check(is_equal_approx(finish.ship_module.damage_factor({}, hurt_boss), 1.75), "숨통 끊기: a boss at half health takes +75%")
	check(is_equal_approx(s.ship_module.damage_factor({}, hurt_boss), 1.0), "without it nothing")
	# --- 처형의 시간 ---------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and is_equal_approx(m.ult_left(), Reaper.ULT_TIME) and m.red_left == Reaper.ULT_SCYTHES, "처형의 시간: 10 s, three red scythes")
	var victim := rock(s, Vector2(640, 300))
	check(m.field_click(Vector2(640, 300)), "a left click throws one")
	step(s, 0.5, false)
	check(not s.enemies.has(victim), "an ordinary enemy it touches is executed, full health or not")
	var big: Dictionary = s.spawn_enemy(Vector2(400, 250), 13)
	big.max_hp = 1.0e6; big.hp = 1.0e6
	check(m.field_click(Vector2(big.pos)), "a second one")
	step(s, 0.5, false)
	check(big.max_hp - big.hp >= big.max_hp * Reaper.RED_BOSS_CUT and is_equal_approx(Reaper.RED_BOSS_CUT, 0.05), "a boss loses 5%% of its maximum health (%.0f)" % (big.max_hp - big.hp))
	check(float(big.get("reap_red", 0.0)) > 0.0, "and bleeds at 300%")
	step(s, Reaper.RED_STAY + Reaper.RED_FADE + 0.2, false)
	check(not m.scythes.any(func(one: Dictionary) -> bool: return bool(one.red)), "a landed red scythe fades after 1 s")
	check(m.red_left == 1 and m.ult_left() > 0.0, "one left to throw")
	step(s, Reaper.ULT_TIME, false)
	check(m.red_left == 0 and m.ult_left() == 0.0 and not m.field_click(Vector2(640, 300)), "not thrown in 10 s: gone")
	# --- perks ----------------------------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var plain_area: float = m.area()
	s.stats["perk_reaper_spin"] = 1.0
	check(is_equal_approx(m.area(), plain_area * 1.3), "회전 낫: lying scythes +30% area")
	s = fresh()
	m = s.ship_module
	s.max_hp = 1000.0; s.hp = 1000.0
	s.stats["perk_reaper_blood"] = 1.0
	step(s, 1.0 / 60.0, false)
	check(is_equal_approx(s.max_hp, 900.0), "피의 계약: maximum health -10%")
	s.hp = 500.0
	var bled := rock(s, Vector2(640, 300), 1000.0)
	bled.hp = 50.0
	m._throw(Vector2(bled.pos), 1.0)
	step(s, 0.6, false)
	check(absf(s.hp - 527.0) < 0.5, "and an execution heals 3%% (%.1f)" % s.hp)
	s = fresh()
	m = s.ship_module
	s.stats["perk_reaper_storm"] = 1.0
	check(m.cap_count() == Reaper.STORM_CAP, "낫 폭풍: fifteen lie")
	var stormed := rock(s, Vector2(640, 300))
	m._throw(Vector2(640, 300), 1.0)
	step(s, 0.6, false)
	stormed.hp = stormed.max_hp
	m.ship_action(Vector2.ZERO)
	step(s, 1.0 / 60.0, false)
	lost = stormed.max_hp - stormed.hp
	check(lost >= m.hit_damage() * 0.6 * 0.99 and lost <= m.hit_damage() * (0.6 + Reaper.BLEED) * 1.01, "and the way back hits twice as hard (%.1f)" % lost)
	s = fresh()
	m = s.ship_module
	s.stats["perk_reaper_evade"] = 1.0
	s.max_hp = 100.0; s.hp = 5.0; s.shield = 0.0; s.invincible = 0.0
	var doomed := rock(s, Vector2(640, 300), 1000.0)
	doomed.hp = 50.0
	var healthy := rock(s, Vector2(500, 300), 1000.0)
	s.hurt(1000.0)
	check(not s.dying and doomed.hp <= 0.0 and healthy.hp > 0.0, "죽음 회피: a fatal hit executes what is at its line, the ship lives")
	check(absf(s.hp - 51.0) < 0.5, "and comes back at half health plus the execution's heal (%.1f)" % s.hp)
	s.hp = 5.0; s.invincible = 0.0
	s.hurt(1000.0)
	check(s.dying, "once every 120 s")
	# --- review fixes (2026-12-12) ----------------------------------------------------------------------------------------
	s = fresh()
	m = s.ship_module
	var bled_twice := rock(s, Vector2(640, 300))
	m._bleed(bled_twice, false)
	step(s, Reaper.BLEED_TIME, false)
	m._bleed(bled_twice, false) # refreshed right as it ran out
	check(m.bleeding.size() == 1, "an enemy is on the bleed list once (%d)" % m.bleeding.size())
	bled_twice.hp = bled_twice.max_hp
	step(s, 2.0, false)
	lost = bled_twice.max_hp - bled_twice.hp
	check(lost >= m.hit_damage() * Reaper.BLEED * 9.0 * 0.99 and lost <= m.hit_damage() * Reaper.BLEED * 11.0 * 1.01, "and bleeds at the normal pace (%.1f in 2 s)" % lost)
	var ally := rock(s, Vector2(400, 300), 1000.0)
	m._bleed(ally, false)
	ally.hacked_left = 50
	ally.hp = 30.0
	step(s, 0.5, false)
	check(ally.hp > 0.0 and not m.bleeding.has(ally), "a meteor hacked while bleeding stops bleeding and is not executed")
	s.Effects.impact(s, m.shot({"pos": Vector2(ally.pos), "velocity": Vector2.UP * 300.0, "damage": 1.0, "radius": 4.0, "hit": {}, "pierce": 0, "age": 0.0, "crit": false, "src": "main"}), ally)
	check(ally.hp > 0.0, "a hit on a hacked ally under the line does not execute it")
	s.active_buffs["triple"] = 5.0
	check(m.throw_count() == 3, "the 다중 사격 pickup adds two scythes to a throw")
	# --- cards ------------------------------------------------------------------------------------------------------------
	s = fresh()
	check(not s.card_compatible({"id": "pierce", "effect": "pierce"}) and not s.card_compatible({"id": "homing", "effect": "homing"}), "scythes pass through everything: no pierce or homing cards")
	print("REAPER checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
