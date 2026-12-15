extends SceneTree
## Verifies the 20->24 Ship Roster Expansion (Colossus, Seraphim, Venom, Flasker),
## Fire 0.5s Fixed Max-HP Rework, Exclusive Poison Attribute, Universal Space Mid-Ult Cancel,
## and Zephyr 100% Ultimate Invulnerability.

const State = preload("res://scripts/core/run_state.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
const PilotState = preload("res://scripts/mp/pilot_state.gd")

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func _fresh(ship: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 42)
	s.apply_ship(ship)
	s.spawning = false
	s.treasure_next = INF
	s.player = Vector2(640, 400)
	s.invincible = 0.0
	return s

func _step(s: RefCounted, seconds: float, firing: bool = false, move: Vector2 = Vector2.ZERO) -> void:
	var frames := int(ceil(seconds / 0.05))
	for _i in frames:
		s.advance_frame(0.05, move, Vector2(640, 200), firing)

func _rock(s: RefCounted, pos: Vector2, hp: float = 1000.0, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(pos, kind)
	e.max_hp = hp
	e.hp = hp
	e.speed = 60.0
	e.entered = true
	e.velocity = Vector2.ZERO
	return e

func verify() -> void:
	# 1. Fire Rework: Fixed 0.5s tick, pure Max-HP proportional (independent of ship attack power)
	var sf1 := _fresh("flare")
	var sf2 := _fresh("flare")
	sf2.stats["damage"] = 10.0 # huge attack buff should NOT change pure max-HP burn!
	var b1 := _rock(sf1, Vector2(400, 200), 1000.0)
	var b2 := _rock(sf2, Vector2(400, 200), 1000.0)
	b1.burn_time = 3.0
	b2.burn_time = 3.0
	_step(sf1, 0.25)
	check(is_equal_approx(float(b1.hp), 1000.0), "Fire burn deals 0 damage before 0.5s fixed tick (hp=%.2f)" % float(b1.hp))
	_step(sf1, 0.30) # crosses 0.5s
	_step(sf2, 0.55)
	check(float(b1.hp) < 1000.0 and is_equal_approx(float(b1.hp), float(b2.hp)),
		"Fire burn ticks at 0.5s with pure max-HP damage independent of attack (%.2f vs %.2f)" % [float(b1.hp), float(b2.hp)])

	# 2. Poison Attribute: non-stacking duration refresh, fast 0.15s current-HP tick, exclusive pool
	var sp := _fresh("venom")
	var pe := _rock(sp, Vector2(640, 200), 1000.0)
	sp.Effects.apply_poison(sp, pe, 3.0)
	sp.Effects.apply_poison(sp, pe, 3.0) # re-hit refreshes, does NOT stack
	check(is_equal_approx(float(pe.poison_time), 3.0), "Poison does not stack duration (%.2f)" % float(pe.poison_time))
	_step(sp, 0.20)
	check(float(pe.hp) < 1000.0, "Poison ticks fast (0.15s) dealing current-HP damage (hp=%.2f)" % float(pe.hp))
	var so_orion := _fresh("orion")
	check(CardLines.odds(String(so_orion.attribute)).get("독", 0.0) == 0.0, "Orion cannot roll exclusive Poison cards")
	check(float(CardLines.odds(String(sp.attribute)).get("독", 0.0)) > 0.20, "Venom rolls exclusive Poison cards (%.2f)" % float(CardLines.odds(String(sp.attribute)).get("독", 0.0)))

	# 3. Universal Space Mid-Ultimate Cancel: Titan immediate Fortress Burst + shield restore
	var st := _fresh("titan")
	st.shield = 0.0
	st.shield_lock = 5.0
	var te := _rock(st, st.player + Vector2(180, 0), 5000.0)
	st.ult_charge = 100.0
	check(st.try_ultimate() and st.ult_fortress > 0.0, "Titan activates Iron Fortress")
	_step(st, 0.45)
	check(st.try_ultimate() and st.ult_fortress <= 0.0, "Titan pressing Space cancels Iron Fortress early")
	check(float(te.hp) < 5000.0 and st.shield > 0.0, "Titan early cancel fires Fortress Burst & restores shield immediately")

	# 4. Zephyr (phantom) 100% Invulnerability during Ultimate
	var sz := _fresh("phantom")
	var _ze := _rock(sz, sz.player + Vector2(120, 0), 5000.0)
	sz.ult_charge = 100.0
	sz.shield = 0.0
	sz.shield_lock = 99.0
	var hp_before := float(sz.hp)
	sz.try_ultimate()
	sz.invincible = 0.0 # even if raw invincible were stripped, module hooks block all damage
	sz.hurt(999.0)
	check(is_equal_approx(float(sz.hp), hp_before) and sz.ship_module.shot_misses({}) and sz.ship_module.on_laser(1, {}),
		"Zephyr is 100% invulnerable to hits, shots, and lasers during ultimate")

	# 5. Colossus: HP 300, Shield 0, damage-taken ult charge only, ult heal+overflow & +5% perm max_hp
	var sc := _fresh("colossus")
	check(is_equal_approx(sc.max_hp, 300.0) and sc.stat("shield") <= 0.0, "Colossus starts at 300 HP / 0 Shield")
	check(sc.ship_module.attack_factor() > 1.15 and sc.ship_module.bonus_crit() > 0.05, "Colossus max HP boosts attack & crit")
	sc.add_ult(50.0)
	check(is_equal_approx(sc.ult_charge, 0.0), "Colossus blocks normal passive/kill ult charge")
	sc.hurt(150.0)
	check(is_equal_approx(sc.ult_charge, 50.0), "Colossus taking 150 dmg charges 50%% ult (%.1f)" % sc.ult_charge)
	sc.hp = 80.0 # <= 30% of 300 -> Berserk!
	check(sc.ship_module.rate_factor() >= 1.50 and sc.ship_module.speed_factor() >= 1.30, "Colossus <=30% HP activates Berserk (+50% rate, +30% speed)")
	var hp_still := float(sc.hp)
	_step(sc, 0.50)
	check(float(sc.hp) > hp_still, "Colossus standing still regenerates HP")
	sc.hp = 250.0
	sc.invincible = 0.0
	sc.hurt(150.0)
	check(sc.ult_ready() and not sc.dying, "Colossus taking 300 total dmg reaches 100%% ult while alive")
	var ce := _rock(sc, sc.player + Vector2(100, 0), 5000.0)
	sc.hp = 290.0
	check(sc.try_ultimate() and sc.ship_module.ult_left() > 0.0, "Colossus casts Giant's Roar")
	sc.invincible = 0.0
	sc.hurt(80.0) # converts to heal (10 hp) + 70 overflow crimson shockwave!
	check(is_equal_approx(sc.hp, 300.0) and float(ce.hp) < 5000.0, "Colossus ult absorbs hit into heal + overflow shockwave")
	_step(sc, 0.45)
	check(sc.try_ultimate(), "Colossus cancels ult early via Space")
	check(sc.max_hp > 314.0, "Colossus ult end permanently raises max_hp by +5%% (%.1f)" % sc.max_hp)

	# 6. Seraphim: Overhealth caps, 5-pierce beam, curved ally heal, ult boss-cap vs Rusher 100%
	var ss := _fresh("seraphim")
	var ally := PilotState.new()
	ally.index = 1
	ally.max_hp = 100.0
	ally.hp = 50.0
	ally.pos = ss.player + Vector2(160, 0)
	ss.coop_pilots = 2
	ss.pilots = [PilotState.new(), ally]
	ss.add_overhealth(999.0, 1.0)
	check(is_equal_approx(ss.overhealth, ss.max_hp), "Seraphim self overhealth caps at 100% max_hp")
	var se_rusher := _rock(ss, ss.player + Vector2(0, -140), 1000.0, 26)
	se_rusher.pos = ss.player + Vector2(0, -140)
	se_rusher.hp = 500.0
	se_rusher.untargetable = false
	se_rusher.speed = 0.0
	se_rusher.rush_stage = ""
	var se_boss := _rock(ss, ss.player + Vector2(80, -140), 10000.0, 13)
	se_boss.pos = ss.player + Vector2(80, -140)
	se_boss.hp = 9900.0
	se_boss.untargetable = false
	se_boss.speed = 0.0
	ss.boss_intro = 0.0
	ss.ship_module.fire(se_rusher, 1.0)
	check(ss.ship_module.heal_bolts.size() == 1, "Seraphim beam hit spawns curved heal bolt to co-op ally")
	_step(ss, 0.40)
	check(ally.hp > 50.0, "Seraphim curved heal bolt heals co-op ally (hp=%.1f bolts=%d elapsed=%.2f over=%s)" % [ally.hp, ss.ship_module.heal_bolts.size(), ss.elapsed, str(ss.over)])
	se_rusher.pos = ss.player + Vector2(0, -140)
	se_boss.pos = ss.player + Vector2(80, -140)
	ss.hp = 40.0
	ss.overhealth = 0.0
	ss.ult_charge = 100.0
	ss.try_ultimate()
	check(is_equal_approx(ss.hp, ss.max_hp), "Seraphim ult instantly heals self to 100%% HP")
	for _p in 32:
		se_rusher.pos = ss.player + Vector2(0, -140)
		se_boss.pos = ss.player + Vector2(80, -140)
		ss.advance_frame(0.05, Vector2.ZERO, Vector2(640, 200), false)
	var r_hp_pre := float(se_rusher.hp)
	var b_hp_pre := float(se_boss.hp)
	check(ss.try_ultimate(), "Seraphim Space cancel immediately detonates Sanctuary")
	var r_dmg := r_hp_pre - float(se_rusher.hp)
	var b_dmg := b_hp_pre - float(se_boss.hp)
	check(r_dmg > 300.0, "Seraphim ult deals FULL detonation damage to Dimensional Rusher (%.1f)" % r_dmg)
	check(b_dmg <= se_boss.max_hp * 0.065, "Seraphim ult caps real Boss detonation damage (%.1f)" % b_dmg)

	# 7. Venom: 2-stage hook dart, 5s mark spread, 3 infinite + 15s temp fogs, enemy flee
	var sv := _fresh("venom")
	sv.start_upgrade = "su_venom_catalyst"
	var ve1 := _rock(sv, sv.player + Vector2(0, -160), 5000.0)
	var ve2 := _rock(sv, sv.player + Vector2(110, -160), 5000.0)
	sv.ship_module.fire(ve1, 1.0)
	_step(sv, 0.65)
	check(float(ve1.get("venom_mark_until", -1.0)) > sv.elapsed and float(ve2.get("poison_time", 0.0)) > 0.0,
		"Venom 2-stage hook shot marks & spreads Poison to nearby enemies")
	for _k in 4:
		sv.ult_charge = 100.0
		sv.try_ultimate()
	check(sv.ship_module.fogs.size() == 4 and bool(sv.ship_module.fogs[2].infinite) and not bool(sv.ship_module.fogs[3].infinite),
		"Venom allows 3 infinite fogs and makes the 4th temporary (15s)")
	ve1.pos = Vector2(sv.ship_module.fogs[0].pos) + Vector2(30, 0)
	_step(sv, 0.15)
	check(float(ve1.get("fog_flee_until", -1.0)) > sv.elapsed, "Enemy inside Venom fog loses aggro & enters flee state")

	# 8. Flasker: overlapping puddles stack 2x attack dmg, right-click skips ult puddles, ult auto-detonates
	var sl := _fresh("flasker")
	var fe := _rock(sl, sl.player + Vector2(0, -160), 5000.0)
	sl.ship_module._spawn_regular_puddle(fe.pos, 100.0)
	sl.ship_module._spawn_regular_puddle(fe.pos, 100.0)
	_step(sl, 0.10)
	check(float(fe.hp) < 4850.0, "Two overlapping Flasker puddles stack attack-damage ticks (hp=%.1f)" % float(fe.hp))
	sl.ult_charge = 100.0
	sl.try_ultimate()
	check(sl.ship_module.puddles.size() == 7, "Flasker ult adds 5 giant puddles alongside 2 regular puddles")
	check(sl.ship_module.ship_action(sl.player), "Flasker right-click (the game's ship_action path) detonates regular puddles")
	check(sl.ship_module.puddles.size() == 5, "Flasker right-click NEVER detonates Ultimate puddles (5 remain)")
	check(not sl.ship_module.ship_action(sl.player), "Flasker right-click with no regular puddle does nothing (falls through to other right-click uses)")
	_step(sl, 0.45)
	check(sl.try_ultimate() and sl.ship_module.puddles.is_empty(), "Flasker ult end/cancel auto-detonates all 5 giant puddles")

	# 9. Enriched SU1..5 mechanics for Colossus, Seraphim, Venom & Flasker
	# Colossus permanent no-shield + SU1..5
	var c_su := _fresh("colossus")
	c_su.stats["shield"] = 80.0
	c_su.shield = 80.0
	_step(c_su, 0.05)
	check(c_su.stat("shield") == 0.0 and c_su.shield == 0.0, "Colossus permanently enforces 0 shield")
	c_su.start_upgrade = "su_colossus_titan_blood"
	check(c_su.ship_module.bonus_crit_dmg() >= 23.9, "Colossus SU1 grants +12%% crit dmg per 100 max HP (%.1f)" % c_su.ship_module.bonus_crit_dmg())
	c_su.start_upgrade = "su_colossus_bastion_stance"
	var c_ally := PilotState.new()
	c_ally.index = 1; c_ally.max_hp = 100.0; c_ally.hp = 40.0; c_ally.pos = c_su.player + Vector2(-100, 0)
	c_su.coop_pilots = 2; c_su.pilots = [PilotState.new(), c_ally]
	var c_e := _rock(c_su, c_su.player + Vector2(120, 0), 5000.0)
	_step(c_su, 0.30)
	check(c_ally.hp > 40.0 and float(c_e.hp) < 5000.0, "Colossus SU2 0.25s stand-still pulse heals ally (%.1f) & damages enemy (%.1f)" % [c_ally.hp, float(c_e.hp)])
	c_su.start_upgrade = "su_colossus_bloodlust"
	c_su.hp = 210.0 # 70% <= 75%
	check(c_su.ship_module.rate_factor() >= 1.75, "Colossus SU3 triggers 75%% HP Berserk with +75%% fire rate")
	c_su.start_upgrade = "su_colossus_vengeance"
	c_su.ult_charge = 0.0; c_su.invincible = 0.0
	c_su.hurt(100.0)
	check(c_su.ult_charge > 57.0, "Colossus SU4 boosts hit ult charge by +75%% (%.1f)" % c_su.ult_charge)
	c_su.ult_charge = 100.0; c_su.try_ultimate()
	check(is_equal_approx(c_su.ship_module.ult_total(), 3.0), "Colossus SU4 shortens ult duration to 3.0s")
	var c_su5 := _fresh("colossus")
	c_su5.start_upgrade = "su_colossus_eternal_roar"
	c_su5.ult_charge = 100.0; c_su5.try_ultimate()
	check(is_equal_approx(c_su5.ship_module.ult_total(), 10.0) and c_su5.ship_module.force_crit(), "Colossus SU5 lasts 10s with guaranteed crit")
	check(c_su5.ship_module._crit_scale() >= 2.0, "Colossus SU5 ult shock waves & still pulses crit too (x%.2f)" % c_su5.ship_module._crit_scale())
	var c_plain := _fresh("colossus")
	check(is_equal_approx(c_plain.ship_module._crit_scale(), 1.0), "Colossus waves do not crit outside SU5 ult")

	# Seraphim SU2 solo dmg + SU3 2-pierce -> next shot 2 aux beams + SU4 enemy shot heals self & ally + SU5 uncapped ult refund
	var s_su := _fresh("seraphim")
	var base_beam := float(s_su.ship_module._beam_damage())
	s_su.start_upgrade = "su_seraphim_benevolence"
	s_su.overhealth = 40.0
	check(float(s_su.ship_module._beam_damage()) > base_beam * 1.50, "Seraphim SU2 buffs solo beam dmg + overhealth bonus dmg")
	s_su.start_upgrade = "su_seraphim_prism"
	var p1 := _rock(s_su, s_su.player + Vector2(0, -120), 5000.0)
	var _p2 := _rock(s_su, s_su.player + Vector2(0, -240), 5000.0)
	s_su.ship_module.fire(p1, 1.0)
	check(bool(s_su.ship_module._prism_ready), "Seraphim SU3 charges prism after piercing >=2 enemies")
	s_su.ship_module.beams.clear()
	s_su.ship_module.fire(p1, 1.0)
	check(s_su.ship_module.beams.size() >= 5, "Seraphim SU3 next shot fires main + 2 auxiliary side beams (%d segs)" % s_su.ship_module.beams.size())
	s_su.start_upgrade = "su_seraphim_halo"
	var s_ally := PilotState.new()
	s_ally.index = 1; s_ally.max_hp = 100.0; s_ally.hp = 40.0; s_ally.pos = s_su.player + Vector2(200, 0)
	s_su.coop_pilots = 2; s_su.pilots = [PilotState.new(), s_ally]
	s_su.ult_charge = 100.0; s_su.try_ultimate()
	s_su.hp = 60.0
	var caught: bool = s_su.ship_module.catch_shot({"pos": s_su.player, "radius": 6.0, "damage": 25.0}, s_su.player + Vector2(0, -10))
	# a regular shot would hit for 25 x HOSTILE_SCALE 1.4 = 35, so it heals 35 (2026-12-15: heal = the damage it would have done)
	check(caught and is_equal_approx(s_su.hp, 95.0) and is_equal_approx(s_ally.hp, 75.0),
		"Seraphim SU4 enemy shot heals BOTH self (%.1f) and ally (%.1f) for shot damage" % [s_su.hp, s_ally.hp])
	s_su.hp = 60.0
	s_ally.hp = 40.0
	var boss_caught: bool = s_su.ship_module.catch_shot({"pos": s_su.player, "radius": 6.0, "damage": 25.0, "source": 13}, s_su.player + Vector2(0, -10))
	check(boss_caught and is_equal_approx(s_su.hp, 85.0) and is_equal_approx(s_ally.hp, 65.0),
		"Seraphim SU4 boss shot (unscaled) heals for its own damage (%.1f / %.1f)" % [s_su.hp, s_ally.hp])
	check(is_equal_approx(float(s_su.ship_module.on_damage_taken_scale()), 1.0), "Seraphim SU4 sanctuary has no hidden damage cut (not in its description)")

	# Venom SU3 mark = 20% slow (not the 40% chill), SU4 boss = 35% slow, shared slow helper keeps the stronger slow
	var v_mk := _fresh("venom")
	v_mk.start_upgrade = "su_venom_contagion"
	var vm := _rock(v_mk, v_mk.player + Vector2(0, -200), 5000.0)
	v_mk.ship_module._apply_mark(vm, 0)
	check(is_equal_approx(float(vm.get("slow_power", 0.0)), 0.20) and float(vm.get("chill_until", -1.0)) <= v_mk.elapsed,
		"Venom SU3 mark slows by 20%% (slow=%.2f)" % float(vm.get("slow_power", 0.0)))
	check(is_equal_approx(v_mk.Freeze.time_scale(v_mk, vm), 0.80), "Venom SU3 marked enemy moves at 80%% speed")
	v_mk.Effects.apply_slow(v_mk, vm, 0.10, 5.0)
	check(is_equal_approx(float(vm.slow_power), 0.20), "Weaker slow never overrides a stronger running slow")
	v_mk.Effects.apply_slow(v_mk, vm, 0.45, 0.5)
	check(is_equal_approx(float(vm.slow_power), 0.45), "Stronger slow replaces a weaker one")

	# Venom SU2 3-split + SU4 <=12% poisoned auto-execute + SU5 5 infinite fogs
	var v_su := _fresh("venom")
	v_su.start_upgrade = "su_venom_toxic_burst"
	var vx := _rock(v_su, v_su.player + Vector2(150, 0), 1000.0)
	vx.hp = 100.0 # 10% <= 12%
	v_su.Effects.apply_poison(v_su, vx, 3.0)
	_step(v_su, 0.10)
	check(float(vx.hp) <= 0.0, "Venom SU4 auto-executes poisoned non-boss enemy <= 12%% HP")
	v_su.start_upgrade = "su_venom_miasma"
	for _f in 5:
		v_su.ult_charge = 100.0; v_su.try_ultimate()
	check(v_su.ship_module.fogs.size() == 5 and bool(v_su.ship_module.fogs[4].infinite), "Venom SU5 allows 5 permanent infinite fogs")

	# Flasker SU2: 2 overlapping puddles = 2.4x one puddle's tick, 3 = 4.2x (crit off for a clean ratio)
	var f_ratio := []
	for n in [1, 2, 3]:
		var fw := _fresh("flasker")
		fw.start_upgrade = "su_flasker_wide"
		fw.stats["crit"] = -1.0
		var fwe := _rock(fw, fw.player + Vector2(0, -160), 100000.0)
		for _q in n:
			fw.ship_module._spawn_regular_puddle(fwe.pos, 100.0)
		_step(fw, 0.10)
		f_ratio.append(100000.0 - float(fwe.hp))
	check(f_ratio[0] > 0.0 and absf(f_ratio[1] / f_ratio[0] - 2.4) < 0.15 and absf(f_ratio[2] / f_ratio[0] - 4.2) < 0.25,
		"Flasker SU2 overlap: 2 puddles %.2fx, 3 puddles %.2fx of one (want 2.4x / 4.2x)" % [f_ratio[1] / maxf(0.001, f_ratio[0]), f_ratio[2] / maxf(0.001, f_ratio[0])])
	# Flasker SU1 puddle slow is 20%
	var fa := _fresh("flasker")
	fa.start_upgrade = "su_flasker_acid"
	var fae := _rock(fa, fa.player + Vector2(0, -160), 5000.0)
	fa.ship_module._spawn_regular_puddle(fae.pos, 100.0)
	_step(fa, 0.10)
	check(is_equal_approx(float(fae.get("slow_power", 0.0)), 0.20), "Flasker SU1 puddle slows by 20%% (slow=%.2f)" % float(fae.get("slow_power", 0.0)))

	# Flasker SU1 bounce + SU3 uncapped domino + SU4 uncapped shield/ult refund + SU5 7 ult puddles
	var f_su := _fresh("flasker")
	f_su.start_upgrade = "su_flasker_overflow"
	f_su.shield = 0.0; f_su.ult_charge = 0.0
	for _k in 15:
		f_su.ship_module._spawn_regular_puddle(f_su.player + Vector2(float(_k) * 10.0, -100.0), 50.0)
	check(f_su.ship_module.puddles.size() == 15, "Flasker SU4 raises max regular puddles to 15")
	f_su.ship_module.ship_action(f_su.player)
	check(is_equal_approx(f_su.ult_charge, 30.0), "Flasker SU4 refunds +2%% ult per puddle with NO CAP (15*2=30%%, got %.1f)" % f_su.ult_charge)
	f_su.start_upgrade = "su_flasker_deluge"
	f_su.ult_charge = 100.0; f_su.try_ultimate()
	check(f_su.ship_module.puddles.size() == 7, "Flasker SU5 drops 7 giant ultimate puddles")

	print("SHIPS_24_ROSTER checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
