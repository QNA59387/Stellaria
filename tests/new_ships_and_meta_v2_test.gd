extends SceneTree
## Unit test suite for Batch 3-6 features:
## - Nova Core (Grid #3 exclusive unlock & level-up, hold-charge/partial/full-charge bullet-shoot laser,
##   standing-still haste, 3s shrinking ult + inverse-distance 1% tick + inward pull + 1s blackout + nuke + hit-cancel + no-dash)
## - Valkyrie (low HP high armor -28% DR, 180° cleave, enemy marks max 4, player axes max 8, aim-assist crit throw, 3s ult max & revert)
## - Eclipse (instant Light/Dark toggle, 0.5s lock + 3s ramp, 0.2s Light trail, 3-target S-curve Dark shots,
##   Light<->Dark cross-combos U-turn & 3-chain, 4s Eclipse ult with +0.50/+0.49s kill extensions & persistent zones)
## - Rebalanced Achievements (Reaper 10,000 kills, Valkyrie Normal Mid, Oracle Normal Final, Eclipse Impossible Final)
## - Season Pass, Player Profile Drive cosmetics, Christmas theme & Mailbox.

const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const BaseUpgrades = preload("res://scripts/meta/base_upgrades.gd")
const Achievements = preload("res://scripts/meta/achievements.gd")
const DailyShop = preload("res://scripts/meta/daily_shop.gd")
const PlayerProfile = preload("res://scripts/meta/player_profile.gd")
const SeasonPass = preload("res://scripts/meta/season_pass.gd")
const Mailbox = preload("res://scripts/meta/mailbox.gd")

var checks := 0
var failures := 0

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func _fresh(ship_id: String) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 4242)
	s.spawning = false
	s.apply_ship(ship_id)
	return s

func _rock(s: RefCounted, at: Vector2, hp: float = 400.0) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 1)
	e.max_hp = hp
	e.hp = hp
	e.velocity = Vector2.ZERO
	return e

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	# --- 1. Grid #3 Exclusive Unlock & Level-Up for Nova Core ---
	var p := MetaProfile.ensure({"coins": 50000, "gems": 5000})
	# Path from center #13 (row 2 col 2 = atk) -> #8 (row 1 col 2 = perk) -> #3 (row 0 col 2 = nova_ship)
	check(not bool(BaseUpgrades.buy_targeted(p, "nova_ship").ok), "nova_ship #3 locked until adjacent #8 perk owned")
	check(bool(BaseUpgrades.buy_targeted(p, "perk").ok), "buying adjacent #8 perk succeeds")
	var unlock_nova := BaseUpgrades.buy_targeted(p, "nova_ship")
	check(bool(unlock_nova.ok) and Economy.is_unlocked(p, "nova_core", false) and MetaProgression.ship_level(p, "nova_core") == 0,
		"first hit on Grid #3 unlocks nova_core at Lv.0")
	var xp_try := MetaProgression.add_ship_xp(p, "nova_core", 50000, true)
	check(bool(xp_try.get("xp_locked", false)) and MetaProgression.ship_level(p, "nova_core") == 0,
		"nova_core NEVER gains levels from normal combat XP")
	var lv_nova := BaseUpgrades.buy_targeted(p, "nova_ship")
	check(bool(lv_nova.ok) and MetaProgression.ship_level(p, "nova_core") == 1,
		"second hit on Grid #3 raises nova_core ship level to Lv.1")

	# --- 2. Nova Core Combat & Ultimate ---
	var ns := _fresh("nova_core")
	ns.fire_mode = "manual"
	var ne := _rock(ns, ns.player + Vector2(220, 0), 500.0)
	# Standing still boosts rate_factor
	for _i in 90: ns.advance_frame(1.0 / 60.0, Vector2.ZERO, ne.pos, false)
	check(ns.ship_module.rate_factor() > 1.2, "nova_core standing still increases charge/attack rate")
	# Full charge intercepts enemy bullets
	ne.pos = ns.player + Vector2(260, 0)
	ns.hostile.append({"pos": ns.player + Vector2(140, 0), "vel": Vector2.ZERO, "velocity": Vector2.ZERO, "radius": 8.0, "damage": 10.0, "life": 5.0})
	for _i in 100:
		ne.pos = ns.player + Vector2(260, 0)
		ns.advance_frame(1.0 / 60.0, Vector2.ZERO, ne.pos, true)
	ns.advance_frame(1.0 / 60.0, Vector2.ZERO, ne.pos, false) # release LMB -> fires full charge!
	check(ns.hostile.is_empty() and float(ne.hp) < 500.0, "nova_core full-charge laser vaporizes enemy bullets and damages enemy")
	# Ultimate: blocks dash, pulls outside enemies inward & deals 1% HP, hit cancels it
	ns.ult_charge = 100.0
	ns.try_ultimate()
	check(not ns.try_dash(Vector2.RIGHT, ne.pos), "nova_core cannot dash during ultimate")
	ns.hurt(15.0)
	check(int(ns.ship_module.ult_phase) == 0, "nova_core ultimate cancels immediately when hit")
	# Full unhit ultimate detonation (3s shrink + 1s blackout -> nuke)
	var ns2 := _fresh("nova_core")
	var far_e := _rock(ns2, ns2.player + Vector2(720, 0), 2000.0)
	far_e.held_until = 999.0 # disable normal AI drift so only Nova Core's inward pull moves it
	ns2.ult_charge = 100.0
	ns2.try_ultimate()
	var dist_before := Vector2(ns2.player).distance_to(Vector2(far_e.pos))
	for _i in 120: ns2.advance_frame(1.0 / 60.0, Vector2.ZERO, far_e.pos, false) # 2.0s shrink
	check(Vector2(ns2.player).distance_to(Vector2(far_e.pos)) < dist_before and float(far_e.hp) < 2000.0,
		"nova_core shrinking boundary pulls outside enemies inward and ticks 1% HP")
	for _i in 150: ns2.advance_frame(1.0 / 60.0, Vector2.ZERO, far_e.pos, false) # finish shrink + 1s blackout -> nuke!
	check(int(ns2.ship_module.ult_phase) == 0 and float(far_e.hp) < 1200.0,
		"nova_core completes 1s blackout and unleashes massive supernova detonation")

	# --- 3. Valkyrie Combat & Ultimate ---
	var vs := _fresh("valkyrie")
	check(vs.ship_module.on_damage_taken_scale() < 0.75 and float(vs.stat("shield")) > 100.0 and float(vs.max_hp) < 90.0,
		"valkyrie has low HP, very high shield, and intrinsic armor DR")
	var ve := _rock(vs, vs.player + Vector2(110, 0), 1500.0)
	for _i in 50: vs.advance_frame(1.0 / 60.0, Vector2.ZERO, ve.pos, true)
	check(int(vs.ship_module.enemy_marks.get(int(ve.id), 0)) >= 1 and int(vs.ship_module.player_axes) >= 1,
		"valkyrie 180° axe cleave applies enemy mark and spawns player orbiting axe")
	var threw: bool = vs.ship_module.ship_action(ve.pos + Vector2(20, 10))
	check(threw and not vs.ship_module.thrown_axes.is_empty(), "valkyrie right-click throws aim-assisted axe")
	vs.ult_charge = 100.0
	vs.try_ultimate()
	check(int(vs.ship_module.player_axes) == 8 and int(vs.ship_module.enemy_marks.get(int(ve.id), 0)) == 4,
		"valkyrie ult instantly maxes player axes (8) and marked enemy axes (4)")
	for _i in 190: vs.advance_frame(1.0 / 60.0, Vector2.ZERO, ve.pos, false) # > 3.0s
	check(float(vs.ship_module.ult_time) <= 0.0 and int(vs.ship_module.player_axes) < 8,
		"valkyrie 3.0s ult reverts axe counts cleanly on end")

	# --- 4. Eclipse Combat, Cross-Mark Combos & Extending Ultimate ---
	var es := _fresh("eclipse")
	check(String(es.ship_module.stance) == "light", "eclipse starts in light stance")
	var ee1 := _rock(es, es.player + Vector2(180, 0), 1500.0)
	var ee2 := _rock(es, es.player + Vector2(220, 120), 1500.0)
	var ee3 := _rock(es, es.player + Vector2(190, -130), 1500.0)
	# Light mode fires fast laser + leaves 0.2s trail + applies Light Mark
	for _i in 20: es.advance_frame(1.0 / 60.0, Vector2.ZERO, ee1.pos, true)
	check(String(es.ship_module.marks.get(int(ee1.id), "")) == "light" and not es.ship_module.light_trails.is_empty(),
		"eclipse light mode applies light mark and leaves 0.2s damaging trail")
	# Switch to Dark -> 0.5s attack lock
	es.ship_module.ship_action(ee1.pos)
	check(String(es.ship_module.stance) == "dark" and float(es.ship_module.switch_lock) >= 0.49,
		"eclipse instant toggle enters dark stance with 0.5s attack lockout")
	# Wait out 0.5s lock & fire Dark volley at 3 targets -> hits Light-marked ee1 -> empowers into U-turn & flips to dark mark!
	var saw_dark_shots := false
	for _i in 90:
		es.advance_frame(1.0 / 60.0, Vector2.ZERO, ee1.pos, true)
		if es.ship_module.dark_shots.size() >= 2: saw_dark_shots = true
	check(saw_dark_shots and String(es.ship_module.marks.get(int(ee1.id), "")) == "dark",
		"eclipse dark mode fires multi-target curved bullets and flips light mark to dark mark")
	# Switch back to Light -> hits Dark-marked ee1 -> spawns chained Dark shot
	es.ship_module.ship_action(ee1.pos)
	var saw_chain := false
	for _i in 80:
		es.advance_frame(1.0 / 60.0, Vector2.ZERO, ee1.pos, true)
		for ds: Dictionary in es.ship_module.dark_shots:
			if String(ds.mode) == "chain": saw_chain = true
	check(saw_chain, "eclipse light hitting dark-marked enemy spawns 3-target chained dark bullet")
	# Eclipse Ultimate: base 4.0s, kill on Eclipse-marked enemy extends +0.50s then +0.49s & spawns zone
	es.ult_charge = 100.0
	es.try_ultimate()
	check(absf(float(es.ship_module.ult_time) - 4.0) < 0.01, "eclipse ult starts at 4.0s")
	es.ship_module.marks[int(ee2.id)] = "eclipse"
	es.ship_module.marks[int(ee3.id)] = "eclipse"
	var t0 := float(es.ship_module.ult_time)
	es.ship_module.on_kill(ee2)
	var t1 := float(es.ship_module.ult_time)
	es.ship_module.on_kill(ee3)
	var t2 := float(es.ship_module.ult_time)
	check(absf((t1 - t0) - 0.50) < 0.001 and absf((t2 - t1) - 0.49) < 0.001 and es.ship_module.eclipse_zones.size() == 2,
		"eclipse ult kills extend duration +0.50s then +0.49s and spawn persistent eclipse zones")

	# --- 5. Rebalanced Achievements, Profile Cosmetics, Season Pass, Christmas Theme, Mailbox ---
	var pa := MetaProfile.ensure({"gems": 1000})
	var fake_easy := {"difficulty_id": "easy", "kills": 2000, "score": 50000, "max_combo": 50, "elapsed": 300.0, "mid_boss_time": 120.0, "final_boss_time": 260.0}
	Achievements.record_run_and_evaluate(pa, fake_easy)
	check(not Economy.is_unlocked(pa, "reaper", false), "2,000 kills does NOT unlock reaper (now requires 10,000)")
	check(not Economy.is_unlocked(pa, "oracle", false) and not Economy.is_unlocked(pa, "valkyrie", false),
		"easy boss kills do NOT unlock normal-gated valkyrie/oracle")
	var fake_norm := {"difficulty_id": "normal", "kills": 8500, "score": 120000, "max_combo": 150, "elapsed": 400.0, "mid_boss_time": 150.0, "final_boss_time": 340.0}
	Achievements.record_run_and_evaluate(pa, fake_norm)
	check(Economy.is_unlocked(pa, "reaper", false) and Economy.is_unlocked(pa, "valkyrie", false) and Economy.is_unlocked(pa, "oracle", false),
		"10,000 kills + normal mid/final boss unlocks reaper, valkyrie, and oracle")
	var fake_imp := {"difficulty_id": "impossible", "kills": 500, "score": 300000, "max_combo": 200, "elapsed": 500.0, "mid_boss_time": 180.0, "final_boss_time": 420.0}
	Achievements.record_run_and_evaluate(pa, fake_imp)
	check(Economy.is_unlocked(pa, "eclipse", false), "impossible final boss unlocks eclipse")

	# Profile cosmetics + Season Pass + Christmas theme + Mailbox
	check(bool(PlayerProfile.buy_or_equip_name_style(pa, "drive_neon").ok), "drive nameplate purchase/equip works")
	check(bool(PlayerProfile.buy_or_equip_card(pa, "card_christmas").ok), "profile card purchase/equip works")
	check(String(DailyShop.theme_by_id("christmas_eve").atmosphere) == "snow", "christmas theme enables snow atmosphere")
	SeasonPass.add_xp(pa, 600)
	check(SeasonPass.current_tier(pa) == 2 and bool(SeasonPass.claim_tier(pa, 1, false).ok), "season pass tiers & free reward claim work")
	check(bool(SeasonPass.unlock_premium(pa).ok) and bool(SeasonPass.claim_tier(pa, 1, true).ok), "season pass premium unlock & claim work")
	check(Mailbox.unclaimed_count(pa) >= 1 and bool(Mailbox.claim(pa, "mail_welcome_v2").ok), "mailbox welcome reward claims cleanly")

	# --- 6. Ship Renames (제피르, 오버라이드; 리퍼, 발키리 kept) & 3 New Ships' Tier 30 A Perks ---
	check(String(Ships.by_id("phantom").name) == "제피르" and String(Ships.by_id("spectre").name) == "오버라이드",
		"phantom renamed to 제피르 and spectre renamed to 오버라이드")
	check(String(Ships.by_id("reaper").name) == "리퍼" and String(Ships.by_id("valkyrie").name) == "발키리",
		"reaper and valkyrie display names preserved")

	# Nova Core Tier 30 A (삼중 플라즈마): full charge spawns 3 beams
	var np := _fresh("nova_core")
	np.stats["perk_nova_core_30a"] = 1.0
	np.ship_module.beams.clear()
	np.ship_module._release_laser(Vector2.RIGHT, 1.0)
	check(np.ship_module.beams.size() == 3, "nova_core perk_nova_core_30a fires 3 plasma beams on full charge")

	# Valkyrie Tier 30 A (전장의 폭풍): 360-degree cleave + auto throw every 3rd cleave
	var vp := _fresh("valkyrie")
	vp.stats["perk_valkyrie_30a"] = 1.0
	var ve_back: Dictionary = vp.spawn_enemy(vp.player + Vector2(-140, 0), 0)
	ve_back.hp = 5000.0; ve_back.max_hp = 5000.0; ve_back.speed = 0.0
	var ve_front: Dictionary = vp.spawn_enemy(vp.player + Vector2(140, 0), 0)
	ve_front.hp = 5000.0; ve_front.max_hp = 5000.0; ve_front.speed = 0.0
	vp.ship_module._cleave_cd = 0.0
	vp.ship_module.fire(ve_front, 0.016)
	check(float(ve_back.hp) < 5000.0, "valkyrie perk_valkyrie_30a hits enemies behind ship (360-deg cleave)")

	# Eclipse Tier 30 A (쌍극 과부하): zero switch lockout & 2.5s dual timer
	var ep := _fresh("eclipse")
	ep.stats["perk_eclipse_30a"] = 1.0
	ep.ship_module.ship_action(ep.player)
	check(float(ep.ship_module.switch_lock) == 0.0 and float(ep.ship_module._dual_timer) >= 2.4,
		"eclipse perk_eclipse_30a removes switch lockout and enables 2.5s dual fire")

	print("NEW_SHIPS_AND_META_V2 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
