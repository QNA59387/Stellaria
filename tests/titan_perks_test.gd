extends SceneTree
## 타이탄's own perks (MASTER_PLAN_V2 P3-04; docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md): 파편 산탄, 돌격 장갑, 요새 포격, 불굴.
## Headless.
const State = preload("res://scripts/core/run_state.gd")
const Titan = preload("res://scripts/ships/titan.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func fresh(upgrade: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("titan")
	s.start_upgrade = upgrade
	s.spawning = false; s.treasure_next = INF; s.elapsed = 200.0
	s.max_hp = 1.0e9; s.hp = 1.0e9
	s.stats["crit"] = -1.0
	s.aim_assist = false
	s.player = Vector2(640, 560)
	return s
func step(s: RefCounted, seconds: float, firing: bool = true, mouse: Vector2 = Vector2(640, 300)) -> void:
	for f in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, mouse, firing)
		if s.cards.size() > 0: s.cards.clear()
func rock(s: RefCounted, at: Vector2, hp: float = 1.0e7, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.max_hp = hp; e.hp = hp; e.speed = 0.0; e.entered = true
	return e
func lost(e: Dictionary) -> float:
	return float(e.max_hp) - float(e.hp)
func near(a: float, b: float, share: float = 0.01) -> bool:
	return absf(a - b) <= absf(b) * share + 0.01
func book(s: RefCounted, key: String) -> float:
	return float(s.damage_book.get(key, 0.0))
func pellet(damage: float, at: Vector2, hit: Dictionary, pierce: int = 0, travel: float = 0.0) -> Dictionary:
	return {"pos": at, "velocity": Vector2.UP * 442.0, "damage": damage, "radius": 4.0, "hit": hit, "pierce": pierce, "age": 0.0, "crit": false, "drone": false,
		"falloff": [110.0, 245.0, 0.5], "travel": travel}
## A dash straight up from the ship's place, run to its end and one tick past (the throw).
func dash(s: RefCounted) -> void:
	s.stamina = 100.0
	s.try_dash(Vector2.UP, Vector2(640, 0))
	for f in 14: s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)

func verify() -> void:
	var s := fresh()
	var pairs: Dictionary = s.Synergy.pairs_for("titan")
	check((pairs[20] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_spall", "perk_ram_armor"], "타이탄's tier 2: 파편 산탄 / 돌격 장갑")
	check((pairs[30] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_siege_shell", "perk_indomitable"], "and tier 3: 요새 포격 / 불굴")
	check((pairs[10] as Array).map(func(p: Dictionary) -> String: return String(p.id)) == ["perk_dash", "perk_parry"], "tier 1 shared")
	check(["perk_spall", "perk_ram_armor", "perk_siege_shell", "perk_indomitable"].all(func(id: String) -> bool: return not s.Synergy.perk_by_id(id).is_empty()), "perk_by_id finds all four")
	check((s.Synergy.pairs_for("orion")[20] as Array)[0].id == "perk_boomerang" and (s.Synergy.pairs_for("splitter")[20] as Array)[0].id == "perk_chain_bolt", "other ships unchanged")
	check(s.ship_module != null and s.ship_module.get_script() == Titan, "타이탄 has its module")
	verify_spall()
	verify_ram()
	verify_shell()
	verify_indomitable()
	print("TITAN_PERKS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)

# --- 파편 산탄 --------------------------------------------------------------------------------------------------------------------
func verify_spall() -> void:
	var s := fresh()
	s.stats["perk_spall"] = 1.0
	var a := rock(s, Vector2(640, 300))
	var b := rock(s, Vector2(640, 300 - float(a.radius) - 30.0 - 30.0)) # B's near edge 30 px past A's far edge (B radius 30)
	b.pos = Vector2(640, 300 - float(a.radius) - 30.0 - float(b.radius))
	var shot := pellet(100.0, Vector2(640, 300 + float(a.radius)), {a.id: true})
	s.Effects.impact(s, shot, a)
	check(near(lost(b), 100.0), "파편 산탄: a pellet stopped on A sends two spalls on to B behind it, 50%% each (%.1f)" % lost(b))
	check(near(lost(a), 100.0), "A takes only the pellet (%.1f)" % lost(a))
	check(s.bullets.is_empty(), "spalls are not bullets")
	check(near(book(s, "perk_spall"), 100.0), "booked under 파편 산탄")
	# Through the real bullet loop, far: the pellet's falloff halves it, the spalls follow.
	s = fresh()
	s.stats["perk_spall"] = 1.0
	a = rock(s, Vector2(640, 300))
	b = rock(s, Vector2(640, 300 - float(a.radius) - 30.0 - 30.0))
	var far_shot := pellet(100.0, Vector2(640, 300 + float(a.radius) + 6.0), {}, 0, 300.0)
	s.bullets.append(far_shot)
	step(s, 1.0 / 60.0, false)
	check(near(lost(a), 50.0) and near(lost(b), 50.0), "travel 300: the pellet lands 50, the spalls 2 x 25 (A %.1f, B %.1f)" % [lost(a), lost(b)])
	# Out of reach, or off the cone.
	s = fresh()
	s.stats["perk_spall"] = 1.0
	a = rock(s, Vector2(640, 400))
	var far_back := rock(s, Vector2(640, 400 - float(a.radius) - 230.0 - 30.0))
	var aside := rock(s, Vector2(640, 400) + Vector2.UP.rotated(deg_to_rad(60.0)) * (float(a.radius) + 120.0))
	s.Effects.impact(s, pellet(100.0, Vector2(640, 400 + float(a.radius)), {a.id: true}), a)
	check(lost(far_back) == 0.0 and lost(aside) == 0.0, "nothing 230 px past A's edge or 60° off the heading (%.1f, %.1f)" % [lost(far_back), lost(aside)])
	# Two behind: one each.
	s = fresh()
	s.stats["perk_spall"] = 1.0
	a = rock(s, Vector2(640, 400))
	var first := rock(s, Vector2(640, 400 - float(a.radius) - 40.0 - 30.0))
	var second := rock(s, Vector2(660, 400 - float(a.radius) - 120.0 - 30.0))
	s.Effects.impact(s, pellet(100.0, Vector2(640, 400 + float(a.radius)), {a.id: true}), a)
	check(near(lost(first), 50.0) and near(lost(second), 50.0), "two behind: one spall each (%.1f, %.1f)" % [lost(first), lost(second)])
	# Without the perk.
	s = fresh()
	a = rock(s, Vector2(640, 400))
	b = rock(s, Vector2(640, 400 - float(a.radius) - 60.0))
	s.Effects.impact(s, pellet(100.0, Vector2(640, 400 + float(a.radius)), {a.id: true}), a)
	check(lost(b) == 0.0, "without the perk B is untouched")
	# Pierce 1: the pellet goes through A and spalls from behind the second rock.
	s = fresh()
	s.stats["perk_spall"] = 1.0
	a = rock(s, Vector2(640, 420))
	var c := rock(s, Vector2(640, 420 - float(a.radius) - 50.0 - 30.0))
	var past_c := rock(s, Vector2(640, Vector2(c.pos).y - float(c.radius) - 40.0 - 30.0))
	var spall_from: Array = []
	s.bullets.append(pellet(100.0, Vector2(640, 420 + float(a.radius) + 6.0), {}, 1))
	for f in 20: step(s, 1.0 / 60.0, false)
	check(lost(a) > 0.0 and lost(c) > 0.0 and near(lost(past_c), 2.0 * 0.5 * lost(c)), "pierce 1: the spalls come from behind the second rock (%.1f from %.1f)" % [lost(past_c), lost(c)])
	# The budget: 30 stops in one tick ask for 60 spalls, 40 fly.
	s = fresh()
	s.stats["perk_spall"] = 1.0
	a = rock(s, Vector2(640, 400))
	b = rock(s, Vector2(640, 400 - float(a.radius) - 60.0))
	for k in 30: s.Effects.impact(s, pellet(100.0, Vector2(640, 400 + float(a.radius)), {a.id: true}), a)
	check(near(lost(b), 40.0 * 50.0), "at most 40 spalls a tick (%.0f)" % lost(b))
	# On ice: each spall lands x2 and cracks it.
	s = fresh()
	s.stats["perk_spall"] = 1.0
	a = rock(s, Vector2(640, 400))
	b = rock(s, Vector2(640, 400 - float(a.radius) - 60.0))
	s.Freeze.freeze(s, b, 5.0)
	s.Effects.impact(s, pellet(100.0, Vector2(640, 400 + float(a.radius)), {a.id: true}), a)
	check(near(lost(b), 200.0) and int(b.get("freeze_hits", 0)) == 2, "B frozen: each spall x2, both crack it (%.1f, %d)" % [lost(b), int(b.get("freeze_hits", 0))])
	# A spall kill makes no 성간 파편탄 fragments.
	s = fresh()
	s.stats["perk_spall"] = 1.0
	s.stats["shrapnel"] = 1.0
	a = rock(s, Vector2(640, 400))
	b = rock(s, Vector2(640, 400 - float(a.radius) - 60.0), 10.0)
	var plain := pellet(100.0, Vector2(640, 400 + float(a.radius)), {a.id: true})
	plain.shrapnel = 0.0 # the pellet's own fragments are not the question
	s.Effects.impact(s, plain, a)
	step(s, 1.0 / 60.0, false)
	check(b.hp <= 0.0 and s.bullets.is_empty(), "a spall kill adds no bullets (%d)" % s.bullets.size())

# --- 돌격 장갑 --------------------------------------------------------------------------------------------------------------------
func ram_run(perk: bool, upgrade: String = "", shield: float = -1.0, kind: int = 0, at: Vector2 = Vector2(640, 480)) -> RefCounted:
	var s := fresh(upgrade)
	if perk: s.stats["perk_ram_armor"] = 1.0
	if shield >= 0.0: s.shield = shield
	s.invincible = 99.0
	rock(s, at, 1.0e7, kind)
	dash(s)
	return s
func verify_ram() -> void:
	var plain := ram_run(false)
	var armoured := ram_run(true)
	var plain_total := book(plain, "ram")
	var rams := int(round(plain_total / plain.ShipKits.ram_damage(plain)))
	check(plain_total > 0.0 and near(book(armoured, "ram") + book(armoured, "perk_ram_armor"), 2.0 * plain_total, 0.005), "돌격 장갑: a dash through a 중형 rams for twice as much (%d rams, %.0f -> %.0f)" % [rams, plain_total, book(armoured, "ram") + book(armoured, "perk_ram_armor")])
	var heavy_plain := ram_run(false, "su_titan_heavy", 100.0)
	var heavy := ram_run(true, "su_titan_heavy", 100.0)
	check(near(book(heavy, "ram") + book(heavy, "perk_ram_armor"), 4.5 * plain_total, 0.005), "with 초중 장갑 and the shield up: 4.5 x the plain ram (%.0f vs %.0f)" % [book(heavy, "ram") + book(heavy, "perk_ram_armor"), plain_total])
	check(near(book(heavy_plain, "ram"), 2.25 * plain_total, 0.005), "(초중 장갑 alone: 2.25 x)")
	# The cap on 돌격 장갑's extra hit: a big rock is rammed more often, the perk adds three at most.
	var big := ram_run(true, "", -1.0, 2)
	var unit: float = big.ShipKits.ram_damage(big)
	check(book(big, "perk_ram_armor") <= float(State.RAM_DASH_HITS) * unit + 0.5, "the extra hit keeps to %d rams a dash on one enemy (%.0f rams plain, %.0f extra)" % [State.RAM_DASH_HITS, book(big, "ram") / unit, book(big, "perk_ram_armor") / unit])
	if State.RAM_CAP_EVERY_SHIP:
		check(book(big, "ram") <= float(State.RAM_DASH_HITS) * unit + 0.5, "every ship: at most %d rams a dash on one enemy" % State.RAM_DASH_HITS)
	# Plain body contact (no dash): the same with and without the perk.
	var touch := [fresh(), fresh()]
	touch[1].stats["perk_ram_armor"] = 1.0
	for t: RefCounted in touch:
		t.invincible = 99.0
		rock(t, Vector2(640, 530))
		step(t, 1.0, false, Vector2(640, 0))
	check(book(touch[0], "ram") > 0.0 and near(book(touch[1], "ram"), book(touch[0], "ram")) and book(touch[1], "perk_ram_armor") == 0.0, "plain body contact is unchanged (%.0f vs %.0f)" % [book(touch[0], "ram"), book(touch[1], "ram")])
	# The throw: a rock 10 px left of an upward dash flies left and ahead at 900 px/s (중형), marked for the wall.
	var s := fresh()
	s.stats["perk_ram_armor"] = 1.0
	s.invincible = 99.0
	var left := rock(s, Vector2(630, 480))
	s.stamina = 100.0
	s.try_dash(Vector2.UP, Vector2(640, 0))
	for f in 30:
		s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
		if s.dash_time <= 0.0 and s.ship_module.rammed.is_empty(): break
	var v := Vector2(left.velocity)
	check(v.x < 0.0 and v.y < 0.0 and absf(v.length() - 900.0) <= 45.0 and float(left.get("shoved_until", -1.0)) > s.elapsed, "thrown aside and ahead at 900 (%.0f, %.0f: %.0f)" % [v.x, v.y, v.length()])
	# Into the left wall: 30% of its maximum health.
	s = fresh()
	s.stats["perk_ram_armor"] = 1.0
	s.invincible = 99.0
	s.player = Vector2(110, 560)
	var walled := rock(s, Vector2(95, 480))
	s.stamina = 100.0
	s.try_dash(Vector2.UP, Vector2(110, 0))
	for f in 90: s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(110, 0), false)
	check(book(s, "wall") >= 0.3 * float(walled.max_hp) * 0.999, "thrown into the wall: 30%% of its maximum health (%.0f)" % book(s, "wall"))
	# The mid boss: rammed for twice as much, never thrown.
	var boss_plain := fresh()
	var boss_run := fresh()
	boss_run.stats["perk_ram_armor"] = 1.0
	var bosses: Array = []
	for t: RefCounted in [boss_plain, boss_run]:
		t.invincible = 99.0
		var boss: Dictionary = t.spawn_enemy(Vector2(640, 430), 13)
		boss.max_hp = 1.0e9; boss.hp = 1.0e9
		bosses.append(boss)
		dash(t)
	var boss_unit: float = boss_plain.ShipKits.ram_damage(boss_plain)
	var boss_extra := book(boss_run, "perk_ram_armor")
	check(boss_extra > 0.0 and boss_extra <= float(State.RAM_DASH_HITS) * boss_unit + 0.5, "the mid boss takes the extra ram (%.0f rams, %.0f extra)" % [book(boss_run, "ram") / boss_unit, boss_extra / boss_unit])
	check(float(bosses[1].get("shoved_until", -1.0)) <= boss_run.elapsed, "and is not thrown")
	# A hacked rock on the path is not rammed or thrown; one beside the path is left alone.
	s = fresh()
	s.stats["perk_ram_armor"] = 1.0
	s.invincible = 99.0
	var hacked := rock(s, Vector2(640, 480))
	hacked.hacked_left = 50.0
	var beside := rock(s, Vector2(820, 480))
	beside.velocity = Vector2.ZERO
	dash(s)
	check(lost(hacked) == 0.0 and float(hacked.get("shoved_until", -1.0)) <= s.elapsed, "a hacked rock is neither rammed nor thrown")
	check(Vector2(beside.velocity).length() < 1.0 and lost(beside) == 0.0, "a rock beside the path is untouched")
	# Without the perk: no throw.
	s = fresh()
	s.invincible = 99.0
	var unthrown := rock(s, Vector2(630, 480))
	dash(s)
	check(float(unthrown.get("shoved_until", -1.0)) <= s.elapsed, "without the perk nothing is thrown")
	# A second dash right after the first throws the first one's rocks at its start.
	s = fresh()
	s.stats["perk_ram_armor"] = 1.0
	s.invincible = 99.0
	var early := rock(s, Vector2(630, 480))
	s.stamina = 100.0
	s.try_dash(Vector2.UP, Vector2(640, 0))
	for f in 9: s.advance_frame(1.0 / 60.0, Vector2.ZERO, Vector2(640, 0), false)
	var marked: bool = not s.ship_module.rammed.is_empty()
	s.dash_time = 0.0 # the dash ends; the next one starts before the module's next tick
	s.try_dash(Vector2.RIGHT, Vector2(1280, 560))
	check(marked and float(early.get("shoved_until", -1.0)) > s.elapsed and s.ship_module.rammed.is_empty(), "a new dash throws the last one's rocks first")
	# 철벽 요새: a dash through a rock stores 40% of the maximum health once, not on every tick of overlap.
	s = fresh()
	s.stats["perk_ram_armor"] = 1.0
	s.max_hp = 200.0; s.hp = 200.0
	s.ult_fortress = 3.0
	rock(s, Vector2(640, 480))
	dash(s)
	check(near(s.ult_absorbed, 0.4 * s.max_hp), "철벽 요새: a dash through one rock stores 40%% once (%.0f)" % s.ult_absorbed)

# --- 요새 포격 --------------------------------------------------------------------------------------------------------------------
func shell_damage(s: RefCounted, units: float = 7.0) -> float:
	return float(s.attack_damage()) * float(s.ShipKits.weapon("titan").damage) * float(s.ShipKits.attack_factor(s)) * units * (1.0 + 0.35 * s.stat("plasma"))
func shells(s: RefCounted) -> Array:
	return s.bullets.filter(func(b: Dictionary) -> bool: return String(b.get("style", "")) == "titan_shell")
func verify_shell() -> void:
	var s := fresh()
	s.stats["perk_siege_shell"] = 1.0
	var a := rock(s, Vector2(640, 260))
	var b := rock(s, Vector2(640 + 90.0, 260))
	var c := rock(s, Vector2(640 + 260.0, 260))
	step(s, 1.0 / 60.0, true, Vector2(640, 260))
	var fired := shells(s)
	check(fired.size() == 1 and s.bullets.size() == 1, "요새 포격: one attack, one shell, no pellets (%d)" % s.bullets.size())
	var d := shell_damage(s)
	check(not fired.is_empty() and near(float(fired[0].damage), d, 0.0001), "the shell carries the seven pellets: %.2f (%.2f)" % [float(fired[0].damage) if not fired.is_empty() else -1.0, d])
	step(s, 1.5, false, Vector2(640, 260))
	check(near(lost(a), d) and near(lost(b), 0.6 * d) and lost(c) == 0.0, "A takes D, B beside it 60%%, C far off nothing (%.1f, %.1f, %.1f of %.1f)" % [lost(a), lost(b), lost(c), d])
	check(near(book(s, "perk_siege_shell"), 0.6 * d) and near(book(s, "main"), d), "the direct hit is booked as the gun, the splash as 요새 포격")
	# No falloff: the same rock 600 px away takes the same.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	s.player = Vector2(640, 690)
	var far_rock := rock(s, Vector2(640, 90))
	step(s, 1.0 / 60.0, true, Vector2(640, 90))
	step(s, 2.0, false, Vector2(640, 90))
	check(near(lost(far_rock), shell_damage(s)), "600 px away: the same D (%.1f)" % lost(far_rock))
	# Manual fire at nothing: it bursts at the cursor and the nearest enemy there takes it in full.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	s.fire_mode = "manual"
	var cursor := Vector2(900, 300)
	var e := rock(s, cursor + Vector2(100, 0))
	step(s, 1.0 / 60.0, true, cursor)
	var left_after: float = float(shells(s)[0].life_max) if not shells(s).is_empty() else 0.0
	step(s, left_after + 0.1, false, cursor)
	check(near(lost(e), shell_damage(s)) and shells(s).is_empty(), "manual fire at nothing: bursts at the cursor, E nearest takes D (%.1f)" % lost(e))
	# On-hit cards reach the direct target only.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	s.stats["incendiary"] = 1.0
	a = rock(s, Vector2(640, 260))
	b = rock(s, Vector2(640 + 90.0, 260))
	step(s, 1.0 / 60.0, true, Vector2(640, 260))
	step(s, 1.0, false, Vector2(640, 260))
	check(float(a.get("burn_time", 0.0)) > 0.0 and float(b.get("burn_time", 0.0)) <= 0.0, "성운 소이탄: A burns, B does not")
	# 이중 격발: a follow-up shell at 30%.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	s.stats["double_tap"] = 1.0
	rock(s, Vector2(640, 160))
	step(s, 1.0 / 60.0, true, Vector2(640, 160))
	for f in 8: step(s, 1.0 / 60.0, false, Vector2(640, 160))
	var pair := shells(s)
	check(pair.size() == 2 and near(float(pair[1].damage), float(pair[0].damage) * float(s.double_tap_damage_factor()), 0.0001), "이중 격발: a second shell at %.0f%% (%d shells)" % [100.0 * float(s.double_tap_damage_factor()), pair.size()])
	# No pierce cards with the perk.
	s = fresh()
	check(s.card_compatible({"id": "pierce", "effect": "pierce"}), "without it 타이탄 is offered pierce")
	s.stats["perk_siege_shell"] = 1.0
	check(not s.card_compatible({"id": "pierce", "effect": "pierce"}), "with it, not")
	# Plasma 3: D x 2.05 and the blast radius capped at 180.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	s.stats["plasma"] = 3.0
	s.fire_mode = "manual"
	cursor = Vector2(640, 300)
	var x := rock(s, cursor + Vector2(0, -100.0 - 30.0))
	var y := rock(s, cursor + Vector2(175.0 + 30.0, 0))
	var z := rock(s, cursor + Vector2(-195.0 - 30.0, 0))
	for r: Dictionary in [x, y, z]: r.radius = 30.0
	step(s, 1.0 / 60.0, true, cursor)
	var p3: Array = shells(s)
	check(not p3.is_empty() and near(float(p3[0].damage), 2.05 * shell_damage(fresh()), 0.0001) and near(float(p3[0].blast_radius), 180.0), "plasma 3: D x 2.05, radius 180")
	step(s, 1.5, false, cursor)
	check(near(lost(x), float(p3[0].damage)) and near(lost(y), 0.6 * float(p3[0].damage)) and lost(z) == 0.0, "175 px from the blast: hit; 195 px: not (%.0f, %.0f, %.0f)" % [lost(x), lost(y), lost(z)])
	# On ice: the splash x2 and a crack.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	a = rock(s, Vector2(640, 260))
	b = rock(s, Vector2(640 + 90.0, 260))
	s.Freeze.freeze(s, b, 5.0)
	step(s, 1.0 / 60.0, true, Vector2(640, 260))
	step(s, 1.0, false, Vector2(640, 260))
	d = shell_damage(s)
	check(near(lost(b), 2.0 * 0.6 * d) and int(b.get("freeze_hits", 0)) == 1, "B frozen: the splash x2, one crack (%.1f, %d)" % [lost(b), int(b.get("freeze_hits", 0))])
	# With 파편 산탄: two spalls fly on past the blast from the direct target; the blast's victims are skipped.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	s.stats["perk_spall"] = 1.0
	a = rock(s, Vector2(640, 300))
	b = rock(s, Vector2(640 + 90.0, 300))
	var f := rock(s, Vector2(640, 300 - float(a.radius) - 100.0 - 30.0))
	step(s, 1.0 / 60.0, true, Vector2(640, 300))
	step(s, 1.0, false, Vector2(640, 300))
	d = shell_damage(s)
	check(lost(f) >= 0.5 * d and near(lost(b), 0.6 * d), "with 파편 산탄: F behind A past the blast takes the spalls (%.1f), B only the splash (%.1f)" % [lost(f), lost(b)])
	# The mid boss's shards stop the shell without a burst.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	var boss: Dictionary = s.spawn_enemy(Vector2(640, 200), 13)
	boss.max_hp = 1.0e9; boss.hp = 1.0e9
	var shard: Vector2 = s.SpecialEnemies.boss_shards(boss, s.elapsed)[0]
	s.ship_module.volley({"id": int(boss.id), "pos": boss.pos}, 1.0, 7)
	var shell: Dictionary = s.bullets[0]
	shell.pos = shard + Vector2(0, 40)
	shell.velocity = Vector2.UP * 560.0
	shell.life_max = 10.0
	s._grid_build()
	var before := float(boss.hp)
	s.ship_module.step(1.0 / 60.0)
	# One pass of the bullet loop's checks: the shard block runs before any contact.
	var start := Vector2(shell.pos)
	shell.pos = start + Vector2(shell.velocity) * 0.08
	var blocked: bool = s._shard_block(shell, start)
	check(blocked and not s.bullets.has(shell) and float(boss.hp) == before, "a crystal shard of the mid boss stops the shell, the boss untouched")
	# 철벽 요새 holds fire.
	s = fresh()
	s.stats["perk_siege_shell"] = 1.0
	rock(s, Vector2(640, 260))
	s.ult_fortress = 3.0
	step(s, 0.5, true, Vector2(640, 260))
	check(shells(s).is_empty(), "no shells while 철벽 요새 stands")

# --- 불굴 -----------------------------------------------------------------------------------------------------------------------
func verify_indomitable() -> void:
	var s := fresh()
	s.stats["perk_indomitable"] = 1.0
	s.max_hp = 200.0; s.hp = 10.0; s.shield = 0.0; s.invincible = 0.0; s.shield_lock = 5.0
	s.ult_charge = 37.0
	var far_rock := rock(s, Vector2(640, 260))
	s.hurt(1000.0)
	step(s, 1.0 / 60.0, false)
	check(not s.dying and near(s.hp, 100.0), "불굴: back at half health (%.1f)" % s.hp)
	check(near(s.shield, float(s.stat("shield"))) and s.shield > 0.0 and s.shield_lock <= 0.0, "with a full shield (%.1f of %.1f)" % [s.shield, float(s.stat("shield"))])
	check(absf(s.ult_fortress - s.Ultimates.FORTRESS_TIME) < 0.05 and near(s.ult_charge, 37.0), "철벽 요새 runs its whole time, the gauge untouched (%.2f s, %.1f)" % [s.ult_fortress, s.ult_charge])
	var hp_now: float = s.hp
	var shield_now: float = s.shield
	var stored: float = s.ult_absorbed
	s.invincible = 0.0
	s.hurt(500.0)
	check(s.hp == hp_now and s.shield == shield_now and near(s.ult_absorbed - stored, 1250.0), "inside it a 500 hit is stored as 1250 (%.0f)" % (s.ult_absorbed - stored))
	step(s, 0.5, true, Vector2(640, 260))
	check(s.bullets.is_empty(), "and the gun holds fire")
	step(s, 2.7, false)
	check(s.ult_fortress <= 0.0 and lost(far_rock) >= 10.0 * float(s.attack_damage()) * 0.99 and near(s.shield, float(s.stat("shield"))), "after 3 s: the shockwave (%.0f) and a full shield" % lost(far_rock))
	# Casting the ultimate inside it: the whole time again, the store kept, a full burst.
	s = fresh()
	s.stats["perk_indomitable"] = 1.0
	s.max_hp = 200.0; s.hp = 10.0; s.shield = 0.0; s.invincible = 0.0
	s.hurt(1000.0)
	step(s, 0.5, false)
	s.invincible = 0.0
	s.hurt(100.0)
	var kept: float = s.ult_absorbed
	s.ult_charge = s.Ultimates.MAX
	check(s.try_ultimate() and near(s.ult_absorbed, kept) and not s.fortress_half and near(s.ult_fortress, s.Ultimates.FORTRESS_TIME), "the ultimate inside 불굴's fortress: 3 s again, %.0f kept" % kept)
	# 비상 요새: the ultimate cast inside it bursts at full power and refills the shield.
	s = fresh("su_titan_emergency")
	s.max_hp = 200.0; s.hp = 200.0
	s.shield = 1.0; s.shield_lock = 0.0; s.invincible = 0.0
	var victim := rock(s, Vector2(640, 260))
	s.hurt(5.0)
	check(s.ult_fortress > 0.0 and s.fortress_half, "(비상 요새 starts on the break)")
	s.ult_charge = s.Ultimates.MAX
	s.try_ultimate()
	check(not s.fortress_half and near(s.ult_fortress, s.Ultimates.FORTRESS_TIME), "the ultimate inside 비상 요새: a whole fortress")
	var power: float = s.Ultimates.fortress_power(s)
	step(s, 3.2, false)
	check(lost(victim) >= power * 0.99 and s.shield > 0.0, "its burst at full power (%.0f of %.0f) and the shield back" % [lost(victim), power])
	# A lethal hit through a full shield: 불굴 still catches it.
	s = fresh()
	s.stats["perk_indomitable"] = 1.0
	s.max_hp = 200.0; s.hp = 10.0; s.shield = float(s.stat("shield")); s.shield_lock = 0.0; s.invincible = 0.0
	s.hurt(75.0, true)
	check(not s.dying and near(s.hp, 100.0), "a lethal hit through the shield: 불굴 holds it off")
	# Every 120 s.
	s.invincible = 0.0
	s.ult_fortress = 0.0
	s.hp = 5.0; s.shield = 0.0
	s.elapsed += 60.0
	s.hurt(1000.0)
	check(s.dying, "not again within 120 s")
