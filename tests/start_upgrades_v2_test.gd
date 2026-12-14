extends SceneTree
## P3-08..10: All 28 Start Upgrades 4 (Lv.10) & 5 (Lv.20) across all 14 ships + 5 Core Reworks, headless.
const State = preload("res://scripts/core/run_state.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Freeze = preload("res://scripts/combat/freeze.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const Graviton = preload("res://scripts/ships/graviton.gd")

var checks := 0
var failures := 0

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func fresh(ship: String, up: String = "") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 42)
	s.apply_ship(ship)
	s.start_upgrade = up
	s._enforce_ship_caps()
	s.spawning = false
	s.treasure_next = INF
	s.elapsed = 100.0
	s.stats["crit"] = -1.0
	s.player = Vector2(640, 520)
	return s

func rock(s: RefCounted, at: Vector2, hp: float = 1.0e6, kind: int = 0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, kind)
	e.pos = at; e.hp = hp; e.max_hp = hp; e.speed = 0.0; e.velocity = Vector2.ZERO; e.entered = true
	return e

func step(s: RefCounted, seconds: float, move: Vector2 = Vector2.ZERO, firing: bool = false, mouse: Vector2 = Vector2(640, 260)) -> void:
	for i in int(round(seconds * 60.0)):
		s.advance_frame(1.0 / 60.0, move, mouse, firing)
		if not s.cards.is_empty(): s.cards.clear()

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	# 0. Roster & unlock levels (for all ships with finalized 5 start upgrades)
	for sid: String in Ships.ids():
		var ups: Array = StartUpgrades.of(sid)
		if ups.is_empty(): continue
		check(ups.size() == 5, "%s has 5 start upgrades" % sid)
		check(StartUpgrades.unlock_level_of(ups[0], 0) == 0, "%s SU1 unlock Lv.0" % sid)
		check(StartUpgrades.unlock_level_of(ups[3], 3) == 10, "%s SU4 unlock Lv.10" % sid)
		check(StartUpgrades.unlock_level_of(ups[4], 4) == 20, "%s SU5 unlock Lv.20" % sid)
		check(not StartUpgrades.unlocked(sid, String(ups[3].id), 9, false), "%s SU4 locked at Lv.9" % sid)
		check(StartUpgrades.unlocked(sid, String(ups[3].id), 10, false), "%s SU4 unlocked at Lv.10" % sid)
		check(not StartUpgrades.unlocked(sid, String(ups[4].id), 19, false), "%s SU5 locked at Lv.19" % sid)
		check(StartUpgrades.unlocked(sid, String(ups[4].id), 20, false), "%s SU5 unlocked at Lv.20" % sid)

	# 1. Core rework: Piercer seeker flies straight when target dies (no retarget)
	var ps := fresh("piercer")
	var t1 := rock(ps, Vector2(640, 320), 100.0)
	var t2 := rock(ps, Vector2(820, 320), 1000.0)
	ps.seekers.append({"pos": Vector2(640, 480), "velocity": Vector2.UP * 360.0, "damage": 20.0, "life": 3.0, "gen": 0, "target_id": int(t1.id)})
	t1.hp = 0.0
	ps.enemies.erase(t1)
	Synergy.step_seekers(ps, 0.2)
	check(ps.seekers.size() == 1 and bool(ps.seekers[0].get("lost", false)) and absf(Vector2(ps.seekers[0].velocity).x) < 1.0, "seeker flies straight when locked target dies instead of retargeting")

	# 2. Orion 4 & 5
	var o4 := fresh("orion", "su_orion_echo")
	var oe := rock(o4, Vector2(640, 300))
	for k in 4:
		o4.stamina = 60.0; o4.dash_time = 0.0
		o4.try_dash(Vector2.RIGHT, Vector2(700, 520))
	check(o4.ship_module.echoes.size() == 4, "orion SU4 unlimited time echoes (%d)" % o4.ship_module.echoes.size())
	step(o4, 1.3, Vector2.ZERO, false)
	check(oe.hp < oe.max_hp, "orion SU4 echoes fire at enemies")
	var o5 := fresh("orion", "su_orion_nova")
	var ne := rock(o5, Vector2(640, 300))
	o5.hp = o5.max_hp
	o5.aim = Vector2.UP
	var hp0: float = ne.hp
	o5._volley(ne, 1.0)
	o5._volley(ne, 1.0)
	check(not o5.beams.is_empty() and ne.hp < hp0, "orion SU5 fires 175% plasma laser on 2nd full-HP volley")
	o5.beams.clear()
	o5.ship_module.on_rewind_complete(true)
	check(not o5.beams.is_empty(), "orion SU5 fires bonus laser on rewind HP heal")

	# 3. Flare 4 & 5
	var f4 := fresh("flare", "su_flare_lava")
	var fe := rock(f4, f4.player + Vector2(0, -140))
	f4.aim = Vector2.UP
	f4.flame_on = true
	for k in 5: f4.ship_module.on_flame_tick(0.4)
	check(f4.ship_module.lava_pools.size() == 5, "flare SU4 unlimited lava puddles (%d)" % f4.ship_module.lava_pools.size())
	var f5 := fresh("flare", "su_flare_melt")
	var me := rock(f5, Vector2(640, 300), 10000.0)
	me.burn_time = 5.0; me.burn = 0.0
	check(is_equal_approx(f5.ship_module.damage_factor({"flame": true}, me), 1.4), "flare SU5 +40% flame damage vs burning")
	me.hp = 5000.0; me.melt_burn_t = 3.5
	step(f5, 0.3, Vector2.ZERO, false)
	check(me.hp < 5000.0, "flare SU5 white-heat deals missing HP damage")

	# 4. Splitter 4 & 5
	var sp4 := fresh("splitter", "su_splitter_ring")
	var sr := rock(sp4, Vector2(640, 360))
	sp4.volleys = 3 # next extra_shots increments to 4 -> burst pull!
	sp4._volley(sr, 1.0)
	check(sp4.bullets.size() == 20, "splitter SU4 fires 20 shots in 360 deg on 4th pull (%d)" % sp4.bullets.size())
	check(sp4.ship_module._rings.size() == 1, "splitter SU4 registers electric arc ring")
	var sp5 := fresh("splitter", "su_splitter_surge")
	var se := rock(sp5, Vector2(640, 360))
	for k in 20: sp5.ship_module.on_hit({"crit": true}, se)
	check(is_equal_approx(sp5.ship_module.rate_factor(), 1.80), "splitter SU5 20 crit stacks = +80% fire rate")
	var se0: float = se.hp
	step(sp5, 0.35, Vector2.ZERO, false)
	check(se.hp < se0, "splitter SU5 strikes chain lightning at 20 stacks")

	# 5. Titan 4 & 5
	var ti4 := fresh("titan", "su_titan_siege")
	step(ti4, 1.2, Vector2.ZERO, false)
	check(ti4.ship_module.siege_active, "titan SU4 activates after 1s standing still")
	check(is_equal_approx(ti4.ship_module.on_damage_taken_scale(), 0.70), "titan SU4 -30% damage taken")
	check(ti4.ship_module.extra_full_taps() == 1, "titan SU4 fires twice per pull (no atk bonus)")
	check(is_equal_approx(ti4.ship_module.falloff_reach_factor(), 1.30), "titan SU4 +30% falloff reach")
	check(is_equal_approx(ti4.ship_module.shield_regen_factor(), 1.50), "titan SU4 +50% shield regen")
	var ti5 := fresh("titan", "su_titan_citadel")
	var te := rock(ti5, Vector2(640, 300))
	ti5.shield = 50.0; ti5.invincible = 0.0
	ti5.hurt(20.0)
	check(ti5.ship_module._missiles.is_empty() and is_equal_approx(ti5.ship_module.citadel_stored, 20.0), "titan SU5 stores absorbed damage without firing before shield break")
	ti5.invincible = 0.0
	ti5.hurt(40.0) # breaks remaining 30 shield
	check(ti5.ship_module._missiles.size() == 6, "titan SU5 launches 6 missiles on shield break")
	step(ti5, 1.0, Vector2.ZERO, false)
	check(te.hp < te.max_hp, "titan SU5 missiles home and damage enemies")

	# 6. Swift 4 & 5
	var sw4 := fresh("swift", "su_swift_gust")
	var swe := rock(sw4, sw4.player + Vector2(60, 0))
	sw4.ship_module.on_dash_end()
	check(swe.hp < swe.max_hp and Freeze.frozen(swe), "swift SU4 dash completion frost burst damages and freezes")
	var sw5 := fresh("swift", "su_swift_resonance")
	var s1 := rock(sw5, Vector2(640, 300), 100.0)
	var s2 := rock(sw5, Vector2(700, 300), 1000.0)
	sw5.stamina = 10.0
	sw5.ship_module.on_shatter(s1)
	check(s2.hp < s2.max_hp and Freeze.frozen(s2), "swift SU5 shatter fires freezing ice shards")
	sw5.ship_module.on_shatter_kill(s1)
	check(sw5.stamina > 10.0 + sw5.max_stamina() * 0.45, "swift SU5 shatter kill restores 50% max stamina")

	# 7. Piercer 4 & 5
	var pi4 := fresh("piercer", "su_piercer_chain")
	var pa := rock(pi4, Vector2(580, 300))
	var pb := rock(pi4, Vector2(720, 300))
	var b4 := {"damage": 10.0, "hit": {}, "drone": false}
	pi4.ship_module.on_hit(b4, pa)
	pi4.ship_module.on_hit(b4, pb)
	check(pi4.ship_module._chains.size() == 1 and is_equal_approx(float(pa.get("vuln", 0.0)), 0.20), "piercer SU4 links pierced enemies with vuln")
	var dist0 := Vector2(pa.pos).distance_to(Vector2(pb.pos))
	step(pi4, 0.3, Vector2.ZERO, false)
	check(Vector2(pa.pos).distance_to(Vector2(pb.pos)) < dist0 - 20.0, "piercer SU4 pulls chained enemies together")
	var pi5 := fresh("piercer", "su_piercer_abyss")
	var pe := rock(pi5, Vector2(640, 300), 1000.0)
	for k in 4:
		pi5.bullets.clear()
		pi5._volley(pe, 1.0)
	check(pi5.bullets.size() >= 1 and bool(pi5.bullets[0].get("abyss", false)), "piercer SU5 every 4th volley fires Abyss Lance")

	# 8. Swarm 4 & 5
	var sm4 := fresh("swarm", "su_swarm_bee")
	var bnorm := rock(sm4, Vector2(640, 380), 1000.0, 6)
	var bboss := rock(sm4, Vector2(780, 380), 10000.0, 13)
	step(sm4, 0.1, Vector2.ZERO, false)
	check(sm4.ship_module.bee_drones.size() == 2, "swarm SU4 spawns 50%% BeeDrones (%d for 3 drones)" % sm4.ship_module.bee_drones.size())
	sm4.ship_module._apply_bee_poison(bnorm, float(sm4.elapsed))
	sm4.ship_module._apply_bee_poison(bboss, float(sm4.elapsed))
	check(float(bnorm.get("bee_poison_until", -1.0)) > sm4.elapsed and float(bnorm.get("seal_until", -1.0)) > sm4.elapsed, "swarm SU4 poisons normal enemy: random wander + attack sealed")
	check(float(bboss.get("bee_poison_until", -1.0)) <= 0.0 and float(bboss.get("seal_until", -1.0)) <= 0.0, "swarm SU4 does NOT restrict boss movement or attacks")
	sm4.bullets.clear(); bnorm.hp = bnorm.max_hp; bboss.hp = bboss.max_hp
	sm4.drone_timer = 99.0
	step(sm4, 0.35, Vector2.ZERO, false)
	check(is_equal_approx(bnorm.max_hp - bnorm.hp, 50.0), "swarm SU4 normal enemy takes 5% max HP per 0.3s")
	check(is_equal_approx(bboss.max_hp - bboss.hp, 10.0), "swarm SU4 boss takes 0.1% max HP per 0.3s")
	var sm5 := fresh("swarm", "su_swarm_hive")
	var he := rock(sm5, Vector2(640, 340), 1000.0)
	for k in 10: sm5.ship_module.on_hit({"drone": false}, he)
	check(sm5.ship_module.hive_zones.size() == 1 and bool(he.get("hive_marked", false)), "swarm SU5 10-shot cooldown spawns 180px pheromone zone and marks permanently")
	var dshot := {"drone": true, "crit": false}
	var df: float = float(sm5.ship_module.damage_factor(dshot, he))
	check(bool(dshot.crit) and df >= 2.0, "swarm SU5 drones deal guaranteed crit to marked enemies")

	# 9. Lumen 4 & 5
	var lu4 := fresh("lumen", "su_lumen_mirror")
	var le := rock(lu4, Vector2(640, 340), 5000.0)
	check(is_equal_approx(lu4.ship_module.sat_power_scale(), 1.0), "lumen SU4 satellites at 100% power when main ramp is 0%")
	lu4.ship_module.fire(le, 0.01)
	lu4.ship_module.slots[0].ramp_time = 2.0
	check(is_equal_approx(lu4.ship_module.sat_power_scale(), 0.25), "lumen SU4 satellites drop to 25% minimum at full main ramp")
	var lu5 := fresh("lumen", "su_lumen_collapse")
	check(is_equal_approx(lu5.ship_module.ramp_time(), 1.0), "lumen SU5 full ramp takes 1.0s")
	var ldying := rock(lu5, Vector2(640, 340), 10.0)
	var lnorm := rock(lu5, Vector2(300, 340), 1000.0)
	var lboss := rock(lu5, Vector2(900, 340), 10000.0, 13)
	lu5.ship_module._killed({"target_id": int(ldying.id)}, ldying, 0.0, true)
	check(is_equal_approx(lnorm.max_hp - lnorm.hp, 50.0) and float(lnorm.get("burn_time", 0.0)) >= 0.99, "lumen SU5 full-ramp kill hits screen normals for 5% max HP + 1s burn")
	check(is_equal_approx(lboss.max_hp - lboss.hp, 100.0), "lumen SU5 full-ramp kill hits bosses for 1% max HP")

	# 10. Mirror base ult (3 ghosts) + SU 4 (7 ghosts + 30% ult) + SU 5 (30 HP, 50 Shield, 5 fatal reflects, strips HP cards)
	var mi0 := fresh("mirror")
	check(mi0.ship_module.ghost_count() == 3, "mirror base ult spawns 3 ghost discs")
	var mi4 := fresh("mirror", "su_mirror_hall")
	check(mi4.ship_module.ghost_count() == 7 and is_equal_approx(mi4.ship_module.ult_charge_factor(), 1.3), "mirror SU4 spawns 7 ghost discs + 30% ult charge")
	var mi5 := fresh("mirror", "su_mirror_karma")
	check(is_equal_approx(mi5.max_hp, 30.0) and is_equal_approx(mi5.stat("shield"), 50.0), "mirror SU5 caps HP=30 and Shield=50")
	check(not mi5.card_compatible({"id": "hp_0", "effect": "hp"}) and not mi5.card_compatible({"id": "line_hp", "effect": "hp_pct"}), "mirror SU5 excludes pure HP cards")
	var heart_list: Array[Dictionary] = [{"id": "heart", "effect": "heart", "description": "최대 체력 +100, 공격력 +80%, 초당 체력 재생 +2"}]
	mi5._sanitize_offered_cards(heart_list)
	check(not String(heart_list[0].description).contains("최대 체력"), "mirror SU5 strips HP text from compound ATK+HP card")
	mi5._apply_card_effects({"id": "heart", "effect": "heart", "value": 1.0})
	check(is_equal_approx(mi5.max_hp, 30.0), "mirror SU5 keeps max HP locked at 30 after compound card")
	var cutter := rock(mi5, Vector2(640, 340), 100000.0, 26)
	mi5.shield = 0.0; mi5.invincible = 0.0
	mi5.hurt(999.0, true, int(cutter.id))
	check(not mi5.dying and cutter.hp <= 0.0 and mi5.ship_module.karma_left == 4, "mirror SU5 reflects lethal hit and kills 차원 추격자 outright")
	var mboss := rock(mi5, Vector2(640, 300), 10000.0, 13)
	mi5.invincible = 0.0
	mi5.hurt(999.0, true, int(mboss.id))
	check(not mi5.dying and is_equal_approx(mboss.hp, 7500.0) and mi5.ship_module.karma_left == 3, "mirror SU5 cuts boss by 25% max HP on lethal reflection")

	# 11. Reaper SU 4 & 5
	var re4 := fresh("reaper", "su_reaper_orbit")
	var rfoe := rock(re4, Vector2(640, 440), 10000.0)
	re4.ship_module._throw(Vector2(640, 360), 1.0)
	step(re4, 0.4, Vector2.ZERO, false)
	re4.ship_module.ship_action(Vector2.ZERO)
	check(not re4.ship_module.scythes.is_empty() and int(re4.ship_module.scythes[0].state) == re4.ship_module.ORBIT, "reaper SU4 recalled scythes orbit ship first")
	var re5 := fresh("reaper", "su_reaper_feast")
	re5.ult_charge = re5.Ultimates.MAX
	re5.try_ultimate()
	check(re5.ship_module.red_left == 5 and is_equal_approx(re5.ship_module.ult_charge_factor(), 1.3), "reaper SU5 5 red scythes + 30% ult charge")

	# 12. Oracle SU 4 & 5
	var or4 := fresh("oracle", "su_oracle_warp")
	var orf := rock(or4, Vector2(640, 300), 1000.0)
	or4.hostile.append({"pos": or4.player + Vector2(30, 0), "velocity": Vector2.ZERO, "damage": 5.0, "radius": 5.0, "age": 0.0, "owner": int(orf.id)})
	step(or4, 1.6, Vector2.ZERO, false)
	check(or4.hostile.is_empty() and or4.bullets.size() >= 1, "oracle SU4 evaporates hostile shot after 1.5s in zone and counter-fires")
	var or5 := fresh("oracle", "su_oracle_constellation")
	var c1 := rock(or5, Vector2(540, 300), 10000.0)
	var c2 := rock(or5, Vector2(740, 300), 10000.0)
	var c3 := rock(or5, Vector2(640, 460), 10000.0)
	var cin := rock(or5, Vector2(640, 350), 10000.0)
	for target: Dictionary in [c1, c2, c3]:
		for h in 5: or5.ship_module.on_hit({"drone": false, "src": "main"}, target)
	check(cin.hp < cin.max_hp and Freeze.frozen(cin), "oracle SU5 3 constellation marks detonate triangle dealing 450% + 1.5s freeze")

	# 13. Phantom SU 4 & 5
	var ph4 := fresh("phantom", "su_phantom_cross")
	var pfe := rock(ph4, Vector2(720, 440), 10000.0)
	ph4.ship_module._add_image(Vector2(640, 360), false)
	ph4.ship_module.images[0].time = 0.3
	ph4.player = Vector2(640, 520)
	ph4.ship_module.pending_dir = Vector2.RIGHT
	ph4.ship_module._do_blink()
	check(pfe.hp < pfe.max_hp and is_equal_approx(float(ph4.ship_module.images[0].time), ph4.ship_module.IMAGE_TIME), "phantom SU4 cross arc hits enemies and resets afterimage duration")
	var ph5 := fresh("phantom", "su_phantom_dance")
	ph5.ship_module.blink_at = float(ph5.elapsed)
	ph5.ship_module.fire(rock(ph5, Vector2(640, 340)), 0.016)
	check(ph5.ship_module.throws.size() + ph5.bullets.size() == 6, "phantom SU5 throws 6 daggers for 2s after blink")

	# 14. Graviton SU 4 & 5
	var gr4 := fresh("graviton", "su_graviton_slingshot")
	gr4.ship_module.open(Vector2(640, 420), 1.0)
	gr4.ship_module.shells.append({"pos": Vector2(640, 420), "to": Vector2(640, 200), "vel": Vector2.UP * 430.0, "share": 1.0, "gone": false})
	gr4.ship_module._step_shells(0.016)
	check(not gr4.ship_module.shells.is_empty() and bool(gr4.ship_module.shells[0].get("boosted", false)), "graviton SU4 slingshot boosts shell passing singularity")
	var gr5 := fresh("graviton", "su_graviton_whitehole")
	gr5.hostile.append({"pos": Vector2(640, 320), "velocity": Vector2.ZERO, "damage": 10.0, "radius": 5.0, "age": 0.0})
	gr5.ship_module.open(Vector2(640, 320), 1.0)
	gr5.ship_module.open(Vector2(650, 320), 1.0)
	gr5.ship_module.singularities[0].left = 0.01
	step(gr5, 0.05, Vector2.ZERO, false)
	check(gr5.hostile.is_empty() and is_equal_approx(gr5.ship_module.rate_factor(), 1.35) and is_equal_approx(gr5.ship_module.speed_bonus_factor(), 1.35), "graviton SU5 merged collapse clears shots and grants +35% speed/rate")

	# 15. Spectre SU 4 & 5
	var sc4 := fresh("spectre", "su_spectre_worm")
	var w1 := rock(sc4, Vector2(640, 300), 10.0)
	var w2 := rock(sc4, Vector2(700, 300), 1000.0)
	var w3 := rock(sc4, Vector2(580, 300), 1000.0)
	w1.virus = true; w1.hp = 0.0
	sc4.ship_module.on_kill(w1)
	check(bool(w2.get("virus", false)) and bool(w3.get("virus", false)), "spectre SU4 spreads virus to 2 nearby enemies on death")
	var sc5 := fresh("spectre", "su_spectre_overclock")
	for k in 6:
		var hk := rock(sc5, Vector2(400 + 60 * k, 300), 1000.0)
		hk.hacked_left = 10
	check(is_equal_approx(sc5.ship_module.attack_bonus_factor(), 1.72), "spectre SU5 uncapped +12% atk per hacked enemy (6 = +72%)")
	check(is_equal_approx(sc5.ship_module.shield_regen_factor(), 2.20), "spectre SU5 uncapped +20% shield regen per hacked enemy (6 = +120%)")
	sc5.ship_module.ult_time = 4.0
	sc5.ult_charge = 10.0
	sc5.ship_module.on_enemy_killed_by_hack({})
	check(is_equal_approx(sc5.ult_charge, 15.0), "spectre SU5 grants +5% ult gauge on hacked-ally kill even during active ultimate")

	print("START_UPGRADES_V2 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
