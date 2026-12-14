extends SceneTree
## P8-09 (User Rework): Verifies all 84 Ship Level Traits (14 ships x 6 milestones at Lv.5..30),
## Lv.0 baseline parity, single-stat level-up rotations, and REAL combat mechanical upgrades
## (Phantom 4->5 daggers, Titan +1 dash cell, Splitter 4->5 burst, Swarm +1 drone, Reaper +2 scythes,
## Spectre +1 hack slot, Orion 50% starting ult).

const Ships = preload("res://scripts/core/ships.gd")
const ShipTraits = preload("res://scripts/meta/ship_traits.gd")
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const State = preload("res://scripts/core/run_state.gd")

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func _make_run(ship: String, ship_lv: int) -> RefCounted:
	var p := MetaProfile.ensure({})
	p.ship_levels[ship] = ship_lv
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 77)
	s.apply_ship(ship)
	s.apply_meta_mods(MetaProfile.run_mods(p, ship))
	s.spawning = false
	return s

func verify() -> void:
	check(ShipTraits.total_count() == 168, "total ship level special upgrades == 168 (got %d)" % ShipTraits.total_count())
	var seen_ids := {}
	var seen_names := {}
	for sid: String in Ships.ids():
		var list := ShipTraits.of(sid)
		if list.is_empty(): continue # new ships with deferred traits
		check(list.size() == 12, "%s has 12 special upgrades across non-5 & 5-multiple levels" % sid)
		check(ShipTraits.active_mods(sid, 0).is_empty() and ShipTraits.active_mods(sid, 2).is_empty(),
			"%s Lv.0..2 has empty trait mods (baseline parity)" % sid)
		check(not ShipTraits.at_level(sid, 3).is_empty() and not ShipTraits.at_level(sid, 12).is_empty(),
			"%s has special upgrades on non-multiple-of-5 levels (Lv.3, Lv.12)" % sid)
		var full_mods := ShipTraits.active_mods(sid, 30)
		check(not (full_mods.has("close_dmg") and full_mods.has("far_dmg")),
			"%s never has BOTH close_dmg and far_dmg" % sid)
		# Verify single-stat rotation at Lv.1
		var m1 := MetaProgression.ship_level_mods(1, sid)
		check(m1.size() == 1, "%s Lv.1 raises exactly 1 playstyle stat (got %d)" % [sid, m1.size()])
		for i in list.size():
			var entry: Dictionary = list[i]
			var lv := int(entry.lv)
			check(lv == ShipTraits.MILESTONES[i], "%s trait %d unlocks at Lv.%d" % [sid, i, ShipTraits.MILESTONES[i]])
			var tid := String(entry.id)
			var tname := String(entry.name)
			check(not seen_ids.has(tid), "unique trait id %s" % tid)
			check(not seen_names.has(tname), "unique trait name %s" % tname)
			seen_ids[tid] = true
			seen_names[tname] = true
			check(not Dictionary(entry.mods).is_empty(), "%s Lv.%d has non-empty mods" % [sid, lv])

	# Verify fresh Lv.0 profile yields only starter center #13 atk Lv.1 (+1.8% damage)
	var p := MetaProfile.ensure({})
	var fm := MetaProfile.run_mods(p, "orion")
	check(fm.size() == 1 and absf(float(fm.get("damage", 0.0)) - 0.018) < 0.0001, "fresh Lv.0 profile yields only starter center #13 atk Lv.1")

	# --- Real Combat Mechanical Trait Verifications ---
	# 1. Phantom Lv.15: 4 daggers -> 5 daggers! & Lv.5: 4 -> 5 dash cells! & Lv.30: 40 -> 52 ult blinks!
	var ph0 := _make_run("phantom", 0)
	var ph15 := _make_run("phantom", 15)
	var ph30 := _make_run("phantom", 30)
	check(ph15.max_stamina() > ph0.max_stamina(), "Phantom Lv.5+ adds +1 dash stamina cell")
	var e0: Dictionary = ph0.spawn_enemy(Vector2(700, 360), 0)
	var e15: Dictionary = ph15.spawn_enemy(Vector2(700, 360), 0)
	ph0.ship_module.fire(e0, 0.016)
	ph15.ship_module.fire(e15, 0.016)
	check(ph0.ship_module.throws.size() + 1 == 4, "Phantom Lv.0 throws 4 daggers")
	check(ph15.ship_module.throws.size() + 1 == 5, "Phantom Lv.15 throws 5 daggers! (4연발 -> 5연발)")
	ph30.ship_module.ultimate()
	check(int(ph30.ship_module.ult_left_blinks) == 52, "Phantom Lv.30 ult blinks 40 -> 52")

	# 2. Titan Lv.5: +1 dash stamina cell (2 -> 3) & Lv.30: +1.5s fortress
	var ti0 := _make_run("titan", 0)
	var ti30 := _make_run("titan", 30)
	check(ti30.max_stamina() == ti0.max_stamina() + State.CELL, "Titan Lv.5+ adds +1 dash stamina cell")
	ti30.ship_module.ultimate()
	check(absf(float(ti30.ult_fortress) - (ti30.Ultimates.FORTRESS_TIME + 1.5)) < 0.01, "Titan Lv.30 fortress lasts +1.5s")

	# 3. Splitter Lv.15: 4-shot burst -> 5-shot burst
	var sp0 := _make_run("splitter", 0)
	var sp15 := _make_run("splitter", 15)
	sp0.volleys = 3
	sp15.volleys = 3
	check(sp0.ship_module.extra_shots() == 3 and sp15.ship_module.extra_shots() == 4, "Splitter Lv.15 burst increases 4 -> 5 shots")

	# 4. Swarm Lv.5: 3 -> 4 starting drones
	var sw0 := _make_run("swarm", 0)
	var sw5 := _make_run("swarm", 5)
	check(int(sw5.stat("drone")) == int(sw0.stat("drone")) + 1, "Swarm Lv.5 adds +1 starting drone (3 -> 4)")

	# 5. Reaper Lv.5: +2 scythe cap (10 -> 12) & Lv.30: +1 red scythe (3 -> 4)
	var rp0 := _make_run("reaper", 0)
	var rp30 := _make_run("reaper", 30)
	check(rp30.ship_module.cap_count() == rp0.ship_module.cap_count() + 2, "Reaper Lv.5 increases scythe cap 10 -> 12")
	rp30.ship_module.ultimate()
	check(int(rp30.ship_module.red_left) == 4, "Reaper Lv.30 increases red scythes 3 -> 4")

	# 6. Spectre Lv.5: +1 hack slot (5 -> 6)
	var sc0 := _make_run("spectre", 0)
	var sc5 := _make_run("spectre", 5)
	check(sc5.ship_module.hack_slots() == sc0.ship_module.hack_slots() + 1, "Spectre Lv.5 adds +1 concurrent hack slot")

	# 7. Orion Lv.30: starts with 50% ultimate gauge charged
	var or30 := _make_run("orion", 30)
	check(absf(float(or30.ult_charge) - 50.0) < 0.01, "Orion Lv.30 starts sortie with 50% ultimate gauge")

	# 8. Mirror Lv.30: +1 ghost disc (3 -> 4)
	var mr0 := _make_run("mirror", 0)
	var mr30 := _make_run("mirror", 30)
	check(mr30.ship_module.ghost_count() == mr0.ship_module.ghost_count() + 1, "Mirror Lv.30 adds +1 ghost disc")

	# 9. Bespoke Non-5-Multiple Ship Strength Verifications (No Mismatches!)
	check(not ShipTraits.active_mods("flare", 30).has("bonus_shots"), "Flare never gets useless bonus_shots")
	check(not ShipTraits.active_mods("titan", 30).has("dash_atk"), "Titan never gets mismatched dash_atk")

	# Titan: Lv.3 close_dmg (+16% within 260px), Lv.8 ram_damage (+50%), Lv.12 bonus_shots (+1), Lv.18 shield absorb -> ult
	var ti3 := _make_run("titan", 3)
	var ti8 := _make_run("titan", 8)
	var ti12 := _make_run("titan", 12)
	var ti18 := _make_run("titan", 18)
	var near_e: Dictionary = ti3.spawn_enemy(ti3.player + Vector2(120, 0), 2)
	var far_e: Dictionary = ti3.spawn_enemy(ti3.player + Vector2(520, 0), 2)
	near_e.hp = 500.0; near_e.max_hp = 500.0
	far_e.hp = 500.0; far_e.max_hp = 500.0
	ti3.Effects.damage(ti3, near_e, 100.0, false)
	ti3.Effects.damage(ti3, far_e, 100.0, false)
	check((500.0 - float(near_e.hp)) > (500.0 - float(far_e.hp)) * 1.14, "Titan Lv.3 close_dmg deals +16%% bonus damage to nearby enemies")
	var ram0: float = ti0.ShipKits.ram_damage(ti0) / maxf(0.01, float(ti0.attack_damage()))
	var ram8: float = ti8.ShipKits.ram_damage(ti8) / maxf(0.01, float(ti8.attack_damage()))
	check(ram8 > ram0 * 1.45, "Titan Lv.8 mech_ram_dmg boosts ramming damage multiplier by +50%%")
	var volley_target: Dictionary = ti12.spawn_enemy(ti12.player + Vector2(300, 0), 0)
	var b0: int = ti0._volley(volley_target, 1.0)
	var b12: int = ti12._volley(volley_target, 1.0)
	check(b12 == b0 + 1, "Titan Lv.12 bonus_shots increases main gun shots by +1 (%d -> %d)" % [b0, b12])
	var u_before: float = float(ti18.ult_charge)
	ti18.ship_module.on_shield_absorbed(10.0)
	check(float(ti18.ult_charge) > u_before, "Titan Lv.18 shield absorb charges ultimate gauge")

	# Flare: Lv.8 burn_target_dmg (+20%), Lv.12 wide flame cone (+30%), Lv.27 flame_factor (+20%)
	var fl0 := _make_run("flare", 0)
	var fl12 := _make_run("flare", 12)
	var fl27 := _make_run("flare", 27)
	check(fl12.flame_half_angle() > fl0.flame_half_angle() * 1.25, "Flare Lv.12 widens flame cone angle by +30%%")
	check(fl27.ship_module.flame_factor() > fl0.ship_module.flame_factor() * 1.18, "Flare Lv.27 boosts base flame DPS by +20%%")
	var burn_e: Dictionary = fl12.spawn_enemy(fl12.player + Vector2(350, 0), 2)
	var dry_e: Dictionary = fl12.spawn_enemy(fl12.player + Vector2(350, 0), 2)
	burn_e.hp = 500.0; burn_e.max_hp = 500.0; burn_e.burn_time = 2.0
	dry_e.hp = 500.0; dry_e.max_hp = 500.0; dry_e.burn_time = 0.0
	fl12.Effects.damage(fl12, burn_e, 100.0, false)
	fl12.Effects.damage(fl12, dry_e, 100.0, false)
	check((500.0 - float(burn_e.hp)) > (500.0 - float(dry_e.hp)) * 1.18, "Flare Lv.8 burn_target_dmg deals +20%% to burning enemies")

	# Orion: Lv.3 focus attack bonus (+15%) & Lv.8 faster focus (2.0s instead of 3.0s)
	var or0 := _make_run("orion", 0)
	var or8 := _make_run("orion", 8)
	or0.elapsed = 2.5; or0.last_hit_at = 0.0
	or8.elapsed = 2.5; or8.last_hit_at = 0.0
	check(not or0.ShipKits.focused(or0) and or8.ShipKits.focused(or8), "Orion Lv.8 activates focus at 2.0s instead of 3.0s")
	or0.elapsed = 4.0
	check(or8.ShipKits.attack_factor(or8) > or0.ShipKits.attack_factor(or0) + 0.14, "Orion Lv.3 boosts focus attack factor by +15%%")

	# Phantom: Lv.3 dash_atk (+25%) & Lv.8 +1 dagger bounce (3 -> 4)
	var ph8 := _make_run("phantom", 8)
	var p_atk0: float = ph8.attack_damage()
	ph8.try_dash(Vector2.RIGHT, ph8.player + Vector2(200, 0))
	check(ph8.dash_atk_timer > 0.0 and ph8.attack_damage() > p_atk0 * 1.22, "Phantom Lv.3 dash_atk boosts attack by +25%% after blink")
	var b_test := {"pierce": 0, "damage": 10.0}
	ph8.ship_module.shaped(b_test)
	check(int(b_test.get("bounces", 0)) == 4, "Phantom Lv.8 increases dagger bounces 3 -> 4")

	# Mirror: Lv.3 +22% disc size, Lv.12 +1 disc, Lv.18 +25% disc speed
	var mr18 := _make_run("mirror", 18)
	check(mr18.ship_module.disc_count() == mr0.ship_module.disc_count() + 1, "Mirror Lv.12 adds +1 base disc")
	check(mr18.ship_module.disc_radius() > mr0.ship_module.disc_radius() * 1.20, "Mirror Lv.3 enlarges disc radius +22%%")

	# Graviton Lv.8 +0.5s singularity duration, Spectre Lv.8 +25% hack length & Lv.18 +30% burst, Oracle Lv.18 +12% slow, Lumen Lv.12 +0.30 ramp
	var gv0 := _make_run("graviton", 0)
	var gv8 := _make_run("graviton", 8)
	check(absf(gv8.ship_module.base_time() - (gv0.ship_module.base_time() + 0.5)) < 0.01, "Graviton Lv.8 extends singularity duration +0.5s")
	var sc18 := _make_run("spectre", 18)
	check(sc18.ship_module.hack_length_factor() > sc0.ship_module.hack_length_factor() * 1.24, "Spectre Lv.8 extends hack length +25%%")
	check(sc18.ship_module.hack_burst_factor() > sc0.ship_module.hack_burst_factor() * 1.28, "Spectre Lv.18 boosts hack release burst +30%%")
	var oc0 := _make_run("oracle", 0)
	var oc18 := _make_run("oracle", 18)
	check(oc18.ship_module.zone_slow() > oc0.ship_module.zone_slow() + 0.10, "Oracle Lv.18 increases slow zone slow ratio +12%%")
	var lu0 := _make_run("lumen", 0)
	var lu12 := _make_run("lumen", 12)
	check(lu12.ship_module.ramp_max() > lu0.ship_module.ramp_max() + 0.29, "Lumen Lv.12 raises beam ramp_max +0.30")
	var sw27 := _make_run("swarm", 27)
	check(sw27.ship_module.drone_rate() > sw0.ship_module.drone_rate() * 1.35, "Swarm Lv.3+Lv.15 stacks drone fire rate boost")
	check(sw27.Synergy.summon_scale(sw27) > sw0.Synergy.summon_scale(sw0) + 0.24, "Swarm Lv.27 boosts summon_scale +25%%")

	# Piercer Lv.3 far_dmg (+20% at >=420px) & Reaper Lv.3 low_hp_dmg (+24% on <=35% HP)
	var pi3 := _make_run("piercer", 3)
	var p_near: Dictionary = pi3.spawn_enemy(pi3.player + Vector2(150, 0), 2)
	var p_far: Dictionary = pi3.spawn_enemy(pi3.player + Vector2(500, 0), 2)
	p_near.hp = 500.0; p_near.max_hp = 500.0
	p_far.hp = 500.0; p_far.max_hp = 500.0
	pi3.Effects.damage(pi3, p_near, 100.0, false)
	pi3.Effects.damage(pi3, p_far, 100.0, false)
	check((500.0 - float(p_far.hp)) > (500.0 - float(p_near.hp)) * 1.18, "Piercer Lv.3 far_dmg deals +20%% bonus damage at >=420px")

	var rp3 := _make_run("reaper", 3)
	var low_e: Dictionary = rp3.spawn_enemy(rp3.player + Vector2(300, 0), 2)
	var high_e: Dictionary = rp3.spawn_enemy(rp3.player + Vector2(300, 0), 2)
	low_e.hp = 150.0; low_e.max_hp = 500.0
	high_e.hp = 400.0; high_e.max_hp = 500.0
	rp3.Effects.damage(rp3, low_e, 50.0, false)
	rp3.Effects.damage(rp3, high_e, 50.0, false)
	check((150.0 - float(low_e.hp)) > (400.0 - float(high_e.hp)) * 1.20, "Reaper Lv.3 low_hp_dmg deals +24%% to <=35%% HP enemies")

	print("SHIP_TRAITS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
