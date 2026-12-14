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
		check(list.size() == 12, "%s has 12 special upgrades across non-5 & 5-multiple levels" % sid)
		check(ShipTraits.active_mods(sid, 0).is_empty() and ShipTraits.active_mods(sid, 2).is_empty(),
			"%s Lv.0..2 has empty trait mods (baseline parity)" % sid)
		check(not ShipTraits.at_level(sid, 3).is_empty() and not ShipTraits.at_level(sid, 12).is_empty(),
			"%s has special upgrades on non-multiple-of-5 levels (Lv.3, Lv.12)" % sid)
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

	# Verify fresh Lv.0 profile yields empty run_mods
	var p := MetaProfile.ensure({})
	check(MetaProfile.run_mods(p, "orion").is_empty(), "fresh Lv.0 profile yields empty run_mods")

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

	# 9. Non-5-multiple Tactical Special Upgrades Live Combat Verification
	# Titan Lv.3 close_dmg (+15% within 260px), Lv.8 dash_atk (+22% for 2s after dash), Lv.12 bonus_shots (+1 shot!)
	var ti3 := _make_run("titan", 3)
	var ti12 := _make_run("titan", 12)
	var near_e: Dictionary = ti3.spawn_enemy(ti3.player + Vector2(120, 0), 2)
	var far_e: Dictionary = ti3.spawn_enemy(ti3.player + Vector2(520, 0), 2)
	near_e.hp = 500.0; near_e.max_hp = 500.0
	far_e.hp = 500.0; far_e.max_hp = 500.0
	ti3.Effects.damage(ti3, near_e, 100.0, false)
	ti3.Effects.damage(ti3, far_e, 100.0, false)
	check((500.0 - float(near_e.hp)) > (500.0 - float(far_e.hp)) * 1.12, "Titan Lv.3 close_dmg deals +15%% bonus damage to nearby enemies")
	var atk_before: float = ti12.attack_damage()
	ti12.try_dash(Vector2.RIGHT, ti12.player + Vector2(200, 0))
	check(ti12.dash_atk_timer > 0.0 and ti12.attack_damage() > atk_before * 1.20, "Titan Lv.8 dash_atk boosts attack by +22%% after dash")
	var volley_target: Dictionary = ti12.spawn_enemy(ti12.player + Vector2(300, 0), 0)
	var b0: int = ti0._volley(volley_target, 1.0)
	var b12: int = ti12._volley(volley_target, 1.0)
	check(b12 == b0 + 1, "Titan Lv.12 bonus_shots increases main gun shots by +1 (%d -> %d)" % [b0, b12])

	# Piercer Lv.3 far_dmg (+18% at >=420px) & Orion Lv.3 first_hit_dmg (+18% on >=90% HP) & Reaper Lv.3 low_hp_dmg (+22% on <=35% HP)
	var pi3 := _make_run("piercer", 3)
	var p_near: Dictionary = pi3.spawn_enemy(pi3.player + Vector2(150, 0), 2)
	var p_far: Dictionary = pi3.spawn_enemy(pi3.player + Vector2(500, 0), 2)
	p_near.hp = 500.0; p_near.max_hp = 500.0
	p_far.hp = 500.0; p_far.max_hp = 500.0
	pi3.Effects.damage(pi3, p_near, 100.0, false)
	pi3.Effects.damage(pi3, p_far, 100.0, false)
	check((500.0 - float(p_far.hp)) > (500.0 - float(p_near.hp)) * 1.15, "Piercer Lv.3 far_dmg deals +18%% bonus damage at >=420px")

	var or3 := _make_run("orion", 3)
	var full_e: Dictionary = or3.spawn_enemy(or3.player + Vector2(300, 0), 2)
	var mid_e: Dictionary = or3.spawn_enemy(or3.player + Vector2(300, 0), 2)
	full_e.hp = 500.0; full_e.max_hp = 500.0
	mid_e.hp = 300.0; mid_e.max_hp = 500.0
	or3.Effects.damage(or3, full_e, 100.0, false)
	or3.Effects.damage(or3, mid_e, 100.0, false)
	check((500.0 - float(full_e.hp)) > (300.0 - float(mid_e.hp)) * 1.15, "Orion Lv.3 first_hit_dmg deals +18%% to >=90%% HP enemies")

	var rp3 := _make_run("reaper", 3)
	var low_e: Dictionary = rp3.spawn_enemy(rp3.player + Vector2(300, 0), 2)
	var high_e: Dictionary = rp3.spawn_enemy(rp3.player + Vector2(300, 0), 2)
	low_e.hp = 150.0; low_e.max_hp = 500.0
	high_e.hp = 400.0; high_e.max_hp = 500.0
	rp3.Effects.damage(rp3, low_e, 50.0, false)
	rp3.Effects.damage(rp3, high_e, 50.0, false)
	check((150.0 - float(low_e.hp)) > (400.0 - float(high_e.hp)) * 1.18, "Reaper Lv.3 low_hp_dmg deals +22%% to <=35%% HP enemies")

	print("SHIP_TRAITS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
