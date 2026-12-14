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
const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")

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
	# Full unhit ultimate detonation (5s shrink + 1s blackout -> nuke)
	var ns2 := _fresh("nova_core")
	var far_e := _rock(ns2, ns2.player + Vector2(720, 0), 2000.0)
	far_e.held_until = 999.0 # disable normal AI drift so only Supernova's inward pull moves it
	ns2.ult_charge = 100.0
	ns2.try_ultimate()
	var dist_before := Vector2(ns2.player).distance_to(Vector2(far_e.pos))
	for _i in 240: ns2.advance_frame(1.0 / 60.0, Vector2.ZERO, far_e.pos, false) # 4.0s shrink
	check(Vector2(ns2.player).distance_to(Vector2(far_e.pos)) < dist_before and float(far_e.hp) < 2000.0,
		"supernova shrinking boundary pulls outside enemies inward and ticks 1% HP")
	for _i in 180: ns2.advance_frame(1.0 / 60.0, Vector2.ZERO, far_e.pos, false) # finish 5s shrink + 1s blackout -> nuke!
	check(int(ns2.ship_module.ult_phase) == 0 and float(far_e.hp) < 1200.0,
		"supernova completes 5s shrink + 1s blackout and unleashes massive supernova detonation")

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
	# Unified 50-tier Pro Pass + Daily (4+2) / Weekly (6+4) Quests
	check(SeasonPass.MAX_TIER == 50 and SeasonPass.TIERS.size() == 50 and SeasonPass.total_pro_gems() == 1000,
		"unified pro pass has 50 tiers and pays exactly 1,000 gems total (got %d)" % SeasonPass.total_pro_gems())
	var dq_std := SeasonPass.DAILY_QUESTS.filter(func(q: Dictionary) -> bool: return not bool(q.pro)).size()
	var dq_pro := SeasonPass.DAILY_QUESTS.filter(func(q: Dictionary) -> bool: return bool(q.pro)).size()
	var wq_std := SeasonPass.WEEKLY_QUESTS.filter(func(q: Dictionary) -> bool: return not bool(q.pro)).size()
	var wq_pro := SeasonPass.WEEKLY_QUESTS.filter(func(q: Dictionary) -> bool: return bool(q.pro)).size()
	check(dq_std == 4 and dq_pro == 2 and wq_std == 6 and wq_pro == 4,
		"pass quests match exact counts: daily 4+2, weekly 6+4")
	SeasonPass.add_xp(pa, 600)
	check(SeasonPass.current_tier(pa) == 2 and bool(SeasonPass.claim_track(pa, 1, "free").ok), "season pass tiers & free reward claim work")
	SeasonPass.record_run_quests(pa, fake_norm, "2026-12-15", "2026-W50")
	check(not bool(SeasonPass.claim_quest(pa, "dq_pro_run_1", "2026-12-15", "2026-W50").ok), "pro daily quest is locked before Pro Pass")
	pa["gems"] = 2500
	var pro_res := SeasonPass.unlock_pro(pa, true)
	check(bool(pro_res.ok) and int(pro_res.cost) == 2000 and SeasonPass.current_tier(pa) == 12,
		"pro pass costs 2,000 gems and grants exact +10 instant tiers (tier %d)" % SeasonPass.current_tier(pa))
	var cash_p := MetaProfile.ensure({})
	var cash_res := SeasonPass.unlock_pro(cash_p, false)
	check(bool(cash_res.ok) and int(cash_res.krw) == SeasonPass.PRO_KRW_PRICE and SeasonPass.current_tier(cash_p) == 10,
		"pro pass can also be purchased with cash for +10 instant tiers")
	var bonus_xp := SeasonPass.add_xp(cash_p, 100, true)
	check(int(bonus_xp.xp_gained) == 150, "pro pass grants +50%% pass XP bonus (100 -> %d)" % int(bonus_xp.xp_gained))
	var q_claim := SeasonPass.claim_quest(pa, "dq_pro_run_1", "2026-12-15", "2026-W50")
	check(bool(q_claim.ok) and int(q_claim.xp_gained) == 330,
		"pro daily quest claims cleanly with +50%% XP bonus (220 -> %d)" % int(q_claim.xp_gained))
	var chests_before := (pa.get("pending_chests", []) as Array).size()
	check(bool(SeasonPass.claim_track(pa, 4, "pro").ok) and (pa.get("pending_chests", []) as Array).size() == chests_before + 1,
		"pro pass tier 4 enqueues epic pro chest cleanly")
	# 30-day automatic season reset check
	var p30 := MetaProfile.ensure({})
	SeasonPass.ensure(p30, "2026-12-15", "2026-W50", SeasonPass.CYCLE_EPOCH_DAY)
	SeasonPass.unlock_pro(p30, false)
	SeasonPass.claim_track(p30, 1, "free")
	check(SeasonPass.current_tier(p30) == 10 and SeasonPass.is_pro(p30), "cycle 1 pro pass active at tier 10")
	SeasonPass.ensure(p30, "2027-01-14", "2027-W02", SeasonPass.CYCLE_EPOCH_DAY + 30)
	check(int(p30.season_pass.cycle) == 2 and int(p30.season_pass.xp) == 0 and not bool(p30.season_pass.pro) and (p30.season_pass.claimed_free as Array).is_empty(),
		"season pass auto-resets xp, pro, and claimed rewards after 30 days")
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
	var ve_back: Dictionary = vp.spawn_enemy(vp.player + Vector2(-105, 0), 0)
	ve_back.hp = 5000.0; ve_back.max_hp = 5000.0; ve_back.speed = 0.0
	var ve_front: Dictionary = vp.spawn_enemy(vp.player + Vector2(105, 0), 0)
	ve_front.hp = 5000.0; ve_front.max_hp = 5000.0; ve_front.speed = 0.0
	vp.ship_module._cleave_cd = 0.0
	vp.ship_module.fire(ve_front, 0.016)
	check(float(ve_back.hp) < 5000.0, "valkyrie perk_valkyrie_30a hits enemies behind ship (360-deg cleave)")

	# Eclipse Tier 30 A (쌍극 과부하): 3.0s dual fire + 0.5 dash cell restore
	var ep := _fresh("eclipse")
	ep.stats["perk_eclipse_30a"] = 1.0
	ep.stamina = 0.0
	ep.ship_module.ship_action(ep.player)
	check(float(ep.ship_module._dual_timer) >= 2.9 and float(ep.stamina) >= float(ep.CELL) * 0.49,
		"eclipse perk_eclipse_30a enables 3.0s dual fire and restores 0.5 dash cell")

	# --- 7. All 15 New Ship Start Upgrades + Valkyrie Base Rework + Eclipse Pre-Boss Detonation ---
	# 7A. Nova Core SU1..SU5
	var nc1 := _fresh("nova_core"); nc1.start_upgrade = "su_nova_core_fast"
	var nc0 := _fresh("nova_core")
	check(nc1.ship_module._charge_rate() > nc0.ship_module._charge_rate() * 1.30 and nc1.ship_module._estimated_damage(0.15) > nc0.ship_module._estimated_damage(0.15),
		"nova_core SU1 boosts charge speed +35% and raises partial-charge floor to 100%")

	var nc2 := _fresh("nova_core"); nc2.start_upgrade = "su_nova_core_intercept"
	nc2.ult_charge = 0.0
	for k in 5: nc2.hostile.append({"pos": nc2.player + Vector2(120 + k * 25, 0), "vel": Vector2.LEFT * 100.0, "radius": 8.0})
	nc2.ship_module._release_laser(Vector2.RIGHT, 1.0)
	var exp_ult := 0.5 * 5.0 * float(nc2.Ultimates.charge_rate("nova_core"))
	check(nc2.hostile.is_empty() and absf(float(nc2.ult_charge) - exp_ult) < 0.05,
		"supernova SU2 grants +0.5%% ult per intercepted shot with no cap (got %.2f, exp %.2f)" % [float(nc2.ult_charge), exp_ult])

	var nc3 := _fresh("nova_core"); nc3.start_upgrade = "su_nova_core_still"
	nc3.velocity = Vector2.ZERO
	check(absf(nc3.ship_module.on_damage_taken_scale() - 0.70) < 0.01 and absf(nc3.ship_module._max_charge() - 1.25) < 0.01,
		"nova_core SU3 grants -30% DR and 125% max charge while standing still")
	nc3.velocity = Vector2(200, 0)
	check(nc3.ship_module._still_bonus() >= 1.22, "nova_core SU3 keeps 50% still-haste efficiency while moving")

	var nc4 := _fresh("nova_core"); nc4.start_upgrade = "su_nova_core_overcharge"
	nc4.velocity = Vector2(200, 0)
	check(absf(nc4.ship_module._max_charge() - 1.50) < 0.01 and nc4.ship_module._estimated_damage(1.50) > nc0.ship_module._estimated_damage(1.0) * 1.50,
		"nova_core SU4 raises max charge to 150% at all times with +55% final damage")

	var nc5 := _fresh("nova_core"); nc5.start_upgrade = "su_nova_core_collapse"
	nc5.ult_charge = 100.0
	nc5.try_ultimate()
	check(absf(float(nc5.ship_module.ult_timer) - 2.5) < 0.01 and not nc5.ship_module.block_dash(),
		"supernova SU5 shortens shrink from 5.0s to 2.5s and lifts dash block")
	nc5.ship_module.on_player_hit(10.0)
	check(int(nc5.ship_module.ult_phase) == 1, "nova_core SU5 blocks first ult hit-cancel")
	nc5.ship_module.on_player_hit(10.0)
	check(int(nc5.ship_module.ult_phase) == 0, "nova_core SU5 still cancels on second hit")

	# 7B. Valkyrie Base Rework & SU1..SU5
	var vk0 := _fresh("valkyrie")
	check(absf(float(vk0.max_hp) - 60.0) < 0.1, "valkyrie base HP is 60")
	check(absf(vk0.ship_module.on_damage_taken_scale() - 0.70) < 0.01, "valkyrie has -30% DR while shield > 0")
	vk0.shield = 0.0
	check(absf(vk0.ship_module.on_damage_taken_scale() - 1.0) < 0.01, "valkyrie loses intrinsic DR when shield is depleted")
	check(not vk0.ship_module.ship_action(vk0.player + Vector2(100, 0)), "valkyrie cannot throw axe with 0 player axes")
	check(vk0.ship_module.excluded({"effect": "pierce"}), "valkyrie excludes pierce cards")

	var vk1 := _fresh("valkyrie"); vk1.start_upgrade = "su_valkyrie_twin"
	check(absf(float(vk1.ship_module.CLEAVE_RANGE) - 128.0) < 0.01 and absf(float(vk1.ship_module.CLEAVE_DMG) - 1.95) < 0.01,
		"valkyrie base cleave is compact 128px (slightly wider than 96px orbit) with 195% base damage")
	var vt := _rock(vk1, vk1.player + Vector2(155, 0), 5000.0) # within +30% range (166.4px)
	vk1.ship_module._cleave_cd = 0.0
	vk1.ship_module.fire(vt, 0.016)
	var hp_after_1 := float(vt.hp)
	for _i in 10: vk1.advance_frame(1.0 / 60.0, Vector2.ZERO, vt.pos, false)
	check(hp_after_1 < 5000.0 and float(vt.hp) < hp_after_1, "valkyrie SU1 reaches +30% range and fires twin 2-hit cleave")

	var vk2 := _fresh("valkyrie"); vk2.start_upgrade = "su_valkyrie_thorns"
	check(absf(vk2.ship_module.on_damage_taken_scale() - 0.40) < 0.01, "valkyrie SU2 grants total -60% DR while shield active")
	var vram := _rock(vk2, vk2.player + Vector2(40, 0), 5000.0)
	vk2.ship_module.on_ram(vram, 10.0)
	check(float(vram.hp) < 5000.0, "valkyrie SU2 counters ram contact with 200% attack damage")

	var vk3 := _fresh("valkyrie"); vk3.start_upgrade = "su_valkyrie_pierce"
	vk3.ship_module.player_axes = 1
	var vp1 := _rock(vk3, vk3.player + Vector2(100, 0), 5000.0)
	var vp2 := _rock(vk3, vk3.player + Vector2(220, 0), 5000.0)
	check(vk3.ship_module.ship_action(vp1.pos) and int(vk3.ship_module.player_axes) == 0, "valkyrie throw consumes 1 orbiting axe")
	for _i in 30: vk3.advance_frame(1.0 / 60.0, Vector2.ZERO, vp1.pos, false)
	check(float(vp1.hp) < 5000.0 and float(vp2.hp) < 5000.0, "valkyrie SU3 thrown axe infinitely pierces multiple enemies")

	var vk4 := _fresh("valkyrie"); vk4.start_upgrade = "su_valkyrie_orbit"
	var vo := _rock(vk4, vk4.player + Vector2(120, 0), 5000.0)
	vk4.ship_module.enemy_marks[int(vo.id)] = 1
	vk4.ult_charge = 100.0; vk4.try_ultimate()
	check(int(vk4.ship_module.player_axes) == 12 and int(vk4.ship_module.enemy_marks[int(vo.id)]) == 6,
		"valkyrie SU4 raises caps to 12 player axes and 6 enemy marks")

	var vk5 := _fresh("valkyrie"); vk5.start_upgrade = "su_valkyrie_vortex"
	check(absf(vk5.ship_module.ult_charge_factor() - 1.40) < 0.01 and absf(vk5.ship_module.ult_total() - 2.0) < 0.01,
		"valkyrie SU5 sets ult duration 2.0s and +40% ult charge rate")
	var vu := _rock(vk5, vk5.player + Vector2(180, 0), 5000.0)
	vk5.ult_charge = 100.0; vk5.try_ultimate()
	check(vk5.ship_module.catch_shot({}, Vector2.ZERO) and vk5.ship_module.on_laser(1, {}),
		"valkyrie SU5 blocks shots and lasers during 2s ult")
	for _i in 12: vk5.advance_frame(1.0 / 60.0, Vector2.ZERO, vu.pos, false)
	check((not vk5.ship_module.thrown_axes.is_empty() or int(vk5.ship_module.enemy_marks.get(int(vu.id), 0)) == 4) and int(vk5.ship_module.player_axes) == 8,
		"valkyrie SU5 auto-throws free mark axes without consuming own orbiting axes")

	# 7C. Eclipse SU1..SU5 & Pre-Boss Auto-Detonation (excluding dimensional rusher 26)
	var ec1 := _fresh("eclipse"); ec1.start_upgrade = "su_eclipse_fluid"
	ec1.ship_module.ship_action(ec1.player)
	check(float(ec1.ship_module.switch_lock) == 0.0 and absf(ec1.ship_module._ramp_factor() - 1.0) < 0.01,
		"eclipse SU1 gives 0s switch lockout and 0s ramp time")

	var ec2 := _fresh("eclipse"); ec2.start_upgrade = "su_eclipse_trail"
	var et2 := _rock(ec2, ec2.player + Vector2(160, 0), 5000.0)
	ec2.ship_module._fire_light_beam(et2, 1.0)
	check(not ec2.ship_module.light_trails.is_empty() and absf(float(ec2.ship_module.light_trails[0].life) - 0.50) < 0.01,
		"eclipse SU2 extends light trail duration to 0.50s")

	var ec3 := _fresh("eclipse"); ec3.start_upgrade = "su_eclipse_curve"
	for k in 4: _rock(ec3, ec3.player + Vector2(150 + k * 40, -80 + k * 50), 5000.0)
	ec3.ship_module._fire_dark_volley(ec3.enemies[0], 1.0)
	check(ec3.ship_module.dark_shots.size() == 4, "eclipse SU3 fires 4 simultaneous curved dark shots")

	var ec4 := _fresh("eclipse"); ec4.start_upgrade = "su_eclipse_resonance"
	for k in 6: _rock(ec4, ec4.player + Vector2(140 + k * 35, 30), 5000.0)
	ec4.ship_module._spawn_chained_dark_shot(ec4.player, int(ec4.enemies[0].id))
	check(not ec4.ship_module.dark_shots.is_empty() and (ec4.ship_module.dark_shots[0].chain as Array).size() == 5,
		"eclipse SU4 increases chained dark shot targets to 5")

	var ec5 := _fresh("eclipse"); ec5.start_upgrade = "su_eclipse_domino"
	ec5.ult_charge = 100.0; ec5.try_ultimate()
	check(absf(float(ec5.ship_module.ult_time) - 6.0) < 0.01, "eclipse SU5 raises ult base duration to 6.0s")
	ec5.ship_module.eclipse_zones.append({"pos": Vector2(400, 300), "radius": 88.0, "tick": 0.1})
	ec5.ship_module.eclipse_zones.append({"pos": Vector2(520, 300), "radius": 88.0, "tick": 0.1})
	# Dimensional rusher (26) must NOT trigger auto-detonation!
	ec5.ship_module.on_boss_spawning(26)
	check(ec5.ship_module.eclipse_zones.size() == 2, "eclipse SU5 does NOT detonate zones for dimensional rusher (kind 26)")
	# Real boss (13/14) MUST auto-detonate zones before boss enters!
	var boss_explosions := [0]
	ec5.effect.connect(func(kind: String, _at: Vector2, _dir: Vector2, _sz: float) -> void:
		if kind == "enemy_explosion": boss_explosions[0] = int(boss_explosions[0]) + 1)
	ec5.ship_module.on_boss_spawning(13)
	check(ec5.ship_module.eclipse_zones.is_empty() and int(boss_explosions[0]) == 2,
		"eclipse SU5 auto-detonates all existing zones right before real boss spawns")

	# --- 8. Lobby Theme Live Preview, CodexBook Modal Crash Guard & Profile Preview ---
	LobbyTheme.preview_theme_id = "christmas_eve"
	var p_xmas := LobbyTheme.palette(pa)
	check(String(p_xmas.id) == "christmas_eve" and String(p_xmas.atmosphere) == "snow",
		"LobbyTheme.preview_theme_id overrides active lobby palette and atmosphere")
	LobbyTheme.preview_theme_id = ""
	check(String(LobbyTheme.palette(pa).id) == String(pa.get("ui_theme", "cyber_violet")),
		"clearing LobbyTheme.preview_theme_id restores equipped theme")

	var codex: Control = load("res://scripts/ui/modal_codex.gd").new()
	root.add_child(codex)
	for tab_i in 4:
		codex.select_tab(tab_i)
	check(codex._subtab == 3 and codex._panel_view != null and codex._panel_view.book != null and codex._panel_view.book.entries.size() == Ships.ids().size(),
		"ModalCodex hosts exact in-game PanelView + CodexBook across all 4 tabs including 17-ship Upgrades")
	codex.queue_free()

	var prof_modal: Control = load("res://scripts/ui/modal_profile.gd").new()
	root.add_child(prof_modal)
	prof_modal.preview_name_style("drive_solar")
	prof_modal.preview_card("card_royal")
	check(prof_modal._preview_style_id == "drive_solar" and prof_modal._preview_card_id == "card_royal" and prof_modal._reset_preview_btn.visible,
		"ModalProfile previews unowned Drive Nameplate and Profile Card live in banner")
	prof_modal.clear_preview()
	check(prof_modal._preview_style_id == "" and prof_modal._preview_card_id == "" and not prof_modal._reset_preview_btn.visible,
		"ModalProfile clear_preview restores equipped state")
	prof_modal.queue_free()

	# --- 9. Supernova Rename/Pierce/Ult-Rate, Valkyrie Orbit/Hold/Auto-Aim, Eclipse Dark Buff, Fire Spread Cap & Orbit Block ---
	check(String(Ships.by_id("nova_core").name) == "슈퍼노바", "nova_core renamed to 슈퍼노바")
	var sn_chk := _fresh("nova_core")
	check(sn_chk.ShipKits.excluded("nova_core", {"effect": "pierce"}) and absf(float(sn_chk.Ultimates.charge_rate("nova_core")) - 0.425) < 0.001,
		"supernova excludes pierce cards via KIT and has 100% slower ult rate (0.425)")

	# Valkyrie: hold-RMB throw, auto-aim nearest enemy when cursor is away, enlarged ult axes, enemy orbit hurts others not host & scales with meteor radius
	var vk_new := _fresh("valkyrie")
	vk_new.ship_module.player_axes = 2
	var v_near := _rock(vk_new, vk_new.player + Vector2(180, 0), 5000.0)
	v_near.radius = 20.0
	var v_big := _rock(vk_new, vk_new.player + Vector2(180, 60), 5000.0)
	v_big.radius = 60.0
	check(vk_new.ship_module._enemy_orbit_radius(v_big) > vk_new.ship_module._enemy_orbit_radius(v_near) + 30.0,
		"valkyrie enemy orbiting axe radius scales with meteor size")
	check(vk_new.ship_module.ship_action_held(vk_new.player + Vector2(-400, -400)), "valkyrie hold-RMB throws axe")
	check(Vector2(vk_new.ship_module.thrown_axes[0].vel).x > 0.0, "valkyrie auto-aims nearest enemy when cursor is away from enemies")
	vk_new.ship_module.thrown_axes.clear()
	vk_new.ship_module.player_axes = 0
	vk_new.ship_module.enemy_marks[int(v_near.id)] = 4
	v_big.pos = v_near.pos + Vector2(vk_new.ship_module._enemy_orbit_radius(v_near), 0)
	for _i in 30: vk_new.advance_frame(1.0 / 60.0, Vector2.ZERO, vk_new.player, false)
	check(absf(float(v_near.hp) - 5000.0) < 0.01 and float(v_big.hp) < 5000.0,
		"valkyrie enemy-attached orbiting axes do NOT damage host enemy and DO slash neighboring enemies")
	var base_sc: float = vk_new.ship_module._player_axe_scale()
	vk_new.ult_charge = 100.0; vk_new.try_ultimate()
	check(vk_new.ship_module._player_axe_scale() > base_sc * 1.4, "valkyrie ult enlarges player orbiting axes")

	# Eclipse Dark mode: focuses all 3 shots onto a lone enemy & strong Dark damage
	var ec_dark := _fresh("eclipse")
	var solo_e := _rock(ec_dark, ec_dark.player + Vector2(220, 0), 5000.0)
	ec_dark.ship_module._fire_dark_volley(solo_e, 1.0)
	check(ec_dark.ship_module.dark_shots.size() == 3 and float(ec_dark.ship_module.DARK_DMG) >= 1.3,
		"eclipse dark mode fires all 3 curved shots even onto a lone enemy with buffed damage")

	# Fire spread legendary card capped at 1 & Rotating satellite intercepts hostile shots
	var fs_cap := 0
	for c: Dictionary in sn_chk.pool:
		if String(c.get("id", "")) == "fire_spread": fs_cap = int(c.get("cap", 0))
	check(fs_cap == 1, "fire_spread legendary card cap reduced from 3 to 1")
	var orb_s := _fresh("orion")
	orb_s.stats["orbit"] = 1.0
	orb_s.hostile.append({"pos": orb_s.player + Vector2(orb_s.Effects.ORBIT_RADIUS, 0), "vel": Vector2.LEFT * 50.0, "radius": 6.0})
	orb_s.Effects.skills(orb_s, 0.016, {}, Vector2.ZERO)
	check(orb_s.hostile.is_empty(), "buffed rotating satellite intercepts hostile bullets")

	print("NEW_SHIPS_AND_META_V2 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
