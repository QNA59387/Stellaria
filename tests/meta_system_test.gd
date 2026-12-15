extends SceneTree
## P8-03..15: Comprehensive test suite for Meta Progression Backend + F2P progression simulation.

const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const BaseUpgrades = preload("res://scripts/meta/base_upgrades.gd")
const SkillTree = preload("res://scripts/meta/skill_tree.gd")
const Chests = preload("res://scripts/meta/chests.gd")
const Achievements = preload("res://scripts/meta/achievements.gd")
const DailyShop = preload("res://scripts/meta/daily_shop.gd")
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const Ships = preload("res://scripts/core/ships.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const State = preload("res://scripts/core/run_state.gd")

var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("verify")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + msg)

func _fake_run(ship: String, diff: String, elapsed: float, kills: int, score: int, combo: int, mid_boss: Variant, final_boss: Variant, rift_rewards: Array = []) -> Dictionary:
	return {
		"ship_id": ship,
		"difficulty_id": diff,
		"elapsed": elapsed,
		"kills": kills,
		"score": score,
		"max_combo": combo,
		"mid_boss_time": mid_boss,
		"final_boss_time": final_boss,
		"rift_rewards": rift_rewards,
	}

func verify() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261214

	# --- 1. Fresh Profile & Baseline Parity ---
	var p: Dictionary = MetaProfile.ensure({})
	check(int(p.coins) == 0 and int(p.gems) == 0 and int(p.tickets) == 0, "fresh profile starts with 0 coins/gems/tickets")
	check(Economy.is_unlocked(p, "orion", false), "orion is unlocked by default")
	check(not Economy.is_unlocked(p, "flare", false), "coin ship flare starts locked")
	check(not Economy.is_unlocked(p, "phantom", false), "gem ship phantom starts locked")
	check(not Economy.is_unlocked(p, "reaper", false), "achievement ship reaper starts locked")
	check(Economy.is_unlocked(p, "reaper", true), "unlock_all dev switch unlocks every ship")
	var fresh_mods := MetaProfile.run_mods(p, "orion")
	check(fresh_mods.size() == 1 and absf(float(fresh_mods.get("damage", 0.0)) - 0.018) < 0.0001, "fresh profile grants only starter center #13 atk Lv.1 (+1.8% damage)")

	# --- 2. Ship Unlock Catalog & Pricing ---
	var kinds := {"default": 0, "coin": 0, "gem": 0, "ach": 0, "grid": 0}
	for id: String in Ships.ids():
		var info := Economy.unlock_info(id)
		var k := String(info.kind)
		kinds[k] = int(kinds.get(k, 0)) + 1
	check(int(kinds.default) == 1 and int(kinds.coin) == 14 and int(kinds.gem) == 4 and int(kinds.ach) == 4 and int(kinds.grid) == 1,
		"ship catalog split: 1 default + 14 coin + 4 gem + 4 ach + 1 grid (got %s)" % [kinds])
	check(int(Economy.unlock_info("bastion").coins) == 10000 and int(Economy.unlock_info("virus").coins) == 3000 and int(Economy.unlock_info("mirror").coins) == 3000 and int(Economy.unlock_info("colossus").coins) == 3000 and int(Economy.unlock_info("seraphim").coins) == 3000 and int(Economy.unlock_info("venom").coins) == 3000 and int(Economy.unlock_info("flasker").coins) == 3000 and int(Economy.unlock_info("chronos").gems) == 600,
		"premium coin ships bastion(10000C) / 6x 3000C ships and gem ship chronos(600★) priced accurately")

	# --- 3. Coins, Difficulty Mults, Rift Bounties & First-Run Floor + Vouchers ---
	var r1 := _fake_run("orion", "normal", 300.0, 120, 42000, 80, 180.0, null, [{"kind": "bounty_coins", "amount": 150}])
	var c_norm := Economy.run_coins(r1, 0.0)
	check(int(c_norm.total) == 385, "normal 5m(190) + mid_boss(45) + rift(150) = 385 coins (got %d)" % int(c_norm.total))
	var r1_imp := _fake_run("orion", "impossible", 300.0, 120, 42000, 80, 180.0, null)
	check(int(Economy.run_coins(r1_imp, 0.0).total) == 705, "impossible 3.0x coin mult (round(235*3.0)=705, got %d)" % int(Economy.run_coins(r1_imp, 0.0).total))
	var settle1 := MetaProfile.settle_run(p, r1, true, rng)
	check(int(p.coins) >= 385 and int(settle1.first_run_topup) == 0, "first-run floor 250 does not over-topup when earned >= 250")
	p["coins"] = 2000
	var coins_before_buy := int(p.coins)
	var buy_flare := Economy.buy_ship(p, "flare", "coins")
	check(bool(buy_flare.ok) and int(p.coins) == coins_before_buy - 1500 and Economy.is_unlocked(p, "flare", false), "can buy flare for 1,500 coins")
	var r2 := _fake_run("flare", "easy", 60.0, 30, 5000, 20, null, null)
	var settle2 := MetaProfile.settle_run(p, r2, true, rng)
	check(int(settle2.first_run_topup) == 0, "first-run floor only fires once per profile")
	check(not bool(Economy.buy_ship(p, "phantom", "coins").ok), "gem-only ship cannot be bought with coins")
	p["gems"] = 600
	var buy_phantom := Economy.buy_ship(p, "phantom", "gems")
	check(bool(buy_phantom.ok) and int(p.gems) == 0 and Economy.is_unlocked(p, "phantom", false), "gem ship phantom unlocks for 600 gems")
	check(not bool(Economy.buy_ship(p, "reaper", "gems").ok), "achievement ship reaper cannot be bought with gems")
	# Voucher & Milestone check: Easy mid-boss grants a coin-ship voucher
	var p_ms: Dictionary = MetaProfile.ensure({})
	var r_easy_mid := _fake_run("orion", "easy", 180.0, 60, 18000, 40, 120.0, null)
	var ms_res := Economy.evaluate_milestones(p_ms, r_easy_mid)
	check(ms_res.size() == 1 and int(p_ms.ship_vouchers) == 1, "easy mid-boss milestone grants 1 coin-ship voucher")
	var v_lux := Economy.use_ship_voucher(p_ms, "bastion")
	var v_mir := Economy.use_ship_voucher(p_ms, "mirror")
	check(not bool(v_lux.ok) and not bool(v_mir.ok) and int(p_ms.ship_vouchers) == 1, "free 1,500C voucher blocked on 10,000C bastion and 3,000C mirror")
	var v_buy := Economy.use_ship_voucher(p_ms, "flare")
	check(bool(v_buy.ok) and int(p_ms.ship_vouchers) == 0 and Economy.is_unlocked(p_ms, "flare", false), "voucher unlocks 1,500C coin ship for free")
	# Auto-sell check: owning all 7 1,500C ships auto-sells any voucher for 1,500 coins!
	var p_auto: Dictionary = MetaProfile.ensure({})
	for sid: String in ["flare", "splitter", "titan", "swift", "piercer", "swarm", "lumen"]:
		Economy.grant_ship(p_auto, sid)
	var conv := Economy.add_ship_vouchers(p_auto, 2)
	check(int(conv.converted) == 2 and int(conv.coins) == 3000 and int(p_auto.ship_vouchers) == 0 and int(p_auto.coins) == 3000,
		"when all 1,500C coin ships are owned, vouchers auto-sell for 1,500 coins each")

	# --- 4. PC Free Daily Rewards & 1.2x Gem Rate ---
	check(Economy.scale_gems(20, false) == 20 and Economy.scale_gems(20, true) == 24, "PC gem rate is 1.2x")
	var daily_g := Economy.claim_daily_free_gems(p, true, "2026-12-14")
	check(bool(daily_g.ok) and int(daily_g.gems) == 30, "PC daily free gems = ceil(25*1.2) = 30")
	check(not bool(Economy.claim_daily_free_gems(p, true, "2026-12-14").ok), "daily free gems claimable once per day")
	var dxp := Economy.activate_double_xp(p, "2026-12-14")
	check(bool(dxp.ok) and int(dxp.charges_left) == 1, "PC 2x XP activates and decrements daily charges")
	var daily_next := Economy.claim_daily_free_gems(p, true, "2026-12-15")
	check(bool(daily_next.ok), "daily free gems reset on next day")

	# --- 5. Ship Levels (0..30), Single-Stat Rotation, Level-up Rewards, SU4/SU5 Unlocks, Pooled SP & Account Level ---
	var p_prog: Dictionary = MetaProfile.ensure({})
	check(MetaProgression.ship_level(p_prog, "orion") == 0, "fresh unlocked ship starts at Lv.0")
	check(MetaProgression.total_skill_points(p_prog) == 0, "1 unlocked ship at Lv.0 = 0 SP")
	var ups := StartUpgrades.of("orion")
	check(not StartUpgrades.unlocked("orion", String(ups[3].id), 9, false), "SU4 locked at ship Lv.9")
	check(StartUpgrades.unlocked("orion", String(ups[3].id), 10, false), "SU4 unlocked at ship Lv.10")
	check(not StartUpgrades.unlocked("orion", String(ups[4].id), 19, false), "SU5 locked at ship Lv.19")
	check(StartUpgrades.unlocked("orion", String(ups[4].id), 20, false), "SU5 unlocked at ship Lv.20")
	var lv1 := MetaProgression.add_ship_xp(p_prog, "orion", 105, true)
	check(int(lv1.level_after) == 1 and int(lv1.reward_coins) > 0 and int(lv1.reward_gems) == 0, "Lv.0->1 grants coins & 0 gems (gems only every 5 levels)")
	check(MetaProgression.ship_level_mods(1, "orion").size() == 1, "each ship level-up raises exactly ONE stat (not all stats)")
	var lv10 := MetaProgression.add_ship_xp(p_prog, "orion", 6000, true)
	check(int(lv10.level_after) >= 10 and bool(lv10.su4_unlocked) and int(lv10.reward_tickets) >= 2 and int(lv10.reward_gems) > 0,
		"crossing Lv.5 & Lv.10 grants gems, base upgrade tickets, and flags su4_unlocked")
	var lv20 := MetaProgression.add_ship_xp(p_prog, "orion", 25000, true)
	check(int(lv20.level_after) >= 20 and bool(lv20.su5_unlocked), "gaining ship XP crosses Lv.20 and flags su5_unlocked")
	var lv30 := MetaProgression.add_ship_xp(p_prog, "orion", 200000, true)
	check(int(lv30.level_after) == 30 and MetaProgression.ship_level(p_prog, "orion") == 30, "ship level caps cleanly at 30")
	check(MetaProgression.total_skill_points(p_prog) == 30, "Lv.30 single ship grants 30 SP")
	Economy.grant_ship(p_prog, "flare")
	check(MetaProgression.ship_level(p_prog, "flare") == 0 and MetaProgression.total_skill_points(p_prog) == 30, "new ship starts at Lv.0 (0 SP until leveled)")
	MetaProgression.add_ship_xp(p_prog, "flare", 120, true)
	check(MetaProgression.total_skill_points(p_prog) == 31, "leveling second ship to Lv.1 adds +1 SP to shared pool")
	var acct := MetaProgression.add_account_xp(p_prog, 4000, true)
	check(int(acct.level_after) >= 5 and int(acct.reward_tickets) >= 1 and int(acct.reward_gems) > 0,
		"account Lv.5+ grants coins, PC-scaled gems, and >=1 base upgrade ticket")

	# --- 6. 5x5 Adjacent-Unlock Base Upgrades + Probability Disclosure + Ticket + Targeted Gem Buy + Tile #3 ---
	check(BaseUpgrades.UPGRADES.size() == 25, "5x5 grid has 25 permanent base upgrades")
	var p_bu: Dictionary = MetaProfile.ensure({"coins": 5000, "gems": 500, "tickets": 2})
	check(BaseUpgrades.level_of(p_bu, "atk") == 1 and BaseUpgrades.tile_state(p_bu, "atk") == "owned", "center tile #13 (atk) starts owned at Lv.1")
	check(BaseUpgrades.tile_state(p_bu, "hp") == "frontier" and BaseUpgrades.tile_state(p_bu, "crit_dmg") == "locked", "orthogonal neighbors are frontier (orange) and corners are locked (white)")
	check(BaseUpgrades.eligible_ids(p_bu).size() == 5, "initial draw pool has 5 tiles (center + 4 orthogonal neighbors)")
	check(BaseUpgrades.random_coin_cost(p_bu) == BaseUpgrades.RANDOM_COIN_BASE, "first random draw costs base coin price")
	var probs := BaseUpgrades.probabilities(p_bu)
	var prob_sum := 0.0
	for entry: Dictionary in probs: prob_sum += float(entry.prob)
	check(absf(prob_sum - 1.0) < 0.0001 and absf(float(probs[12].prob) - (1.0 / 9.0)) < 0.0001 and absf(float(probs[11].prob) - (2.0 / 9.0)) < 0.0001, "probabilities over 5 initial reachable tiles give frontier 2x weight (1/9 owned, 2/9 each orange)")
	check(not bool(BaseUpgrades.buy_targeted(p_bu, "crit_dmg").ok), "locked corner tile cannot be targeted-bought before reaching it")
	var d_coin := BaseUpgrades.draw_random(p_bu, false, rng)
	var expected_next := BaseUpgrades.RANDOM_COIN_BASE + maxi(0, BaseUpgrades.unlocked_count(p_bu) - 1) * BaseUpgrades.RANDOM_COIN_UNLOCK_STEP + BaseUpgrades.drawn_levels(p_bu) * BaseUpgrades.RANDOM_COIN_DRAW_STEP
	check(bool(d_coin.ok) and int(d_coin.cost) == BaseUpgrades.RANDOM_COIN_BASE and BaseUpgrades.random_coin_cost(p_bu) == expected_next,
		"random coin draw uses hybrid unlocked-tile + gentle draw-step pricing")
	var d_tkt := BaseUpgrades.draw_random(p_bu, true, rng)
	check(bool(d_tkt.ok) and int(p_bu.tickets) == 1 and int(d_tkt.cost) == 0, "ticket draw spends 1 ticket and 0 coins")
	var t_buy := BaseUpgrades.buy_targeted(p_bu, "hp")
	check(bool(t_buy.ok) and BaseUpgrades.level_of(p_bu, "hp") >= 1 and BaseUpgrades.tile_state(p_bu, "pierce_dmg") == "frontier",
		"buying an orange frontier tile turns it red and expands its neighbors to orange")
	# Higher level gives bigger delta
	var atk_entry := BaseUpgrades.by_id("atk")
	check(BaseUpgrades.level_delta(atk_entry, 10) > BaseUpgrades.level_delta(atk_entry, 1), "higher base upgrade levels give larger stat increments")
	# Max out atk -> probability becomes 0 and rest renormalize to 1.0
	p_bu.base_upgrades["atk"] = 20
	var probs2 := BaseUpgrades.probabilities(p_bu)
	var p_atk := 1.0
	var p_sum2 := 0.0
	for entry: Dictionary in probs2:
		if String(entry.id) == "atk": p_atk = float(entry.prob)
		p_sum2 += float(entry.prob)
	check(p_atk == 0.0 and absf(p_sum2 - 1.0) < 0.0001, "maxed base upgrade drops to 0% and remaining reachable sum to 100%")

	# --- 7. Shared Constellation Skill Tree (76 nodes, 4 branches, 5 presets, reset, Gem Capstones, 3x Pass Sync, Meta Cap) ---
	check(SkillTree.NODES.size() == 76, "skill tree has 76 nodes across 4 radiating branches (got %d)" % SkillTree.NODES.size())
	check(SkillTree.max_tree_cost() > 300, "total SP tree depth (%d SP) provides deep progression" % SkillTree.max_tree_cost())
	var p_st: Dictionary = MetaProfile.ensure({"gems": 1000})
	MetaProgression.add_ship_xp(p_st, "orion", 30000) # high SP
	check(not bool(SkillTree.invest(p_st, "atk_2").ok), "cannot invest in child node before prerequisite")
	check(bool(SkillTree.invest(p_st, "atk_1").ok), "investing in root node succeeds")
	check(bool(SkillTree.invest(p_st, "atk_2").ok), "child node unlocks once prerequisite >= 1")
	check(SkillTree.spent_points(p_st) == 2, "spent points = 2")
	# 3x Speed Pass sync check
	p_st["passes"] = {"speed_3x": true}
	check(SkillTree.node_level(p_st, "spd_3x_full") == 1 and MetaProfile.max_speed_tier(p_st) == 3, "shop speed_3x pass auto-completes skill tree spd_3x_full node")
	# Destroy shield upgradeable Lv.1..3
	check(int(SkillTree.node_by_id("tac_destroy_shield").cap) == 3, "destroy shield skill node is upgradeable up to Lv.3")
	# Branch-End Gem Capstone survives SP preset reset
	p_st.skill_tree.presets[0]["atk_apex"] = 1
	var gem_cap := SkillTree.invest(p_st, "gem_apex_attack")
	check(bool(gem_cap.ok) and int(gem_cap.gem_cost) == 60 and SkillTree.node_level(p_st, "gem_apex_attack") == 1, "branch-end gem capstone purchases with 60 gems")
	var pre1 := SkillTree.unlock_preset(p_st)
	check(bool(pre1.ok) and int(pre1.cost) == 50 and SkillTree.spent_points(p_st) == 0 and SkillTree.node_level(p_st, "gem_apex_attack") == 1,
		"preset 2 costs 50 gems, starts fresh SP, and keeps permanent gem capstones")
	check(SkillTree.select_preset(p_st, 0) and SkillTree.spent_points(p_st) == 3, "switching back to preset 1 restores allocation")
	var rst := SkillTree.reset_active(p_st)
	check(bool(rst.ok) and int(rst.cost) == 10 and SkillTree.spent_points(p_st) == 0 and SkillTree.node_level(p_st, "gem_apex_attack") == 1,
		"reset costs 10 gems, refunds active SP, and preserves permanent gem capstones")
	var capped := SkillTree.clamp_meta_mods({"damage": 5.0, "dmg_reduce": 0.9, "hp": 999.0})
	check(absf(float(capped.damage) - float(SkillTree.META_CAPS.damage)) < 0.001
		and absf(float(capped.dmg_reduce) - float(SkillTree.META_CAPS.dmg_reduce)) < 0.001
		and absf(float(capped.hp) - float(SkillTree.META_CAPS.hp)) < 0.001, "Meta Cap clamps excessive combined stats")

	# --- 8. 7-Tier Boss & Elite Rift Chests ---
	var p_ch: Dictionary = MetaProfile.ensure({})
	var r_boss := _fake_run("orion", "hard", 600.0, 500, 250000, 220, 180.0, 480.0, [{"kind": "elite_chest"}])
	var drops := Chests.run_drops(r_boss, rng)
	check(drops.size() == 3, "mid boss + final boss + 1 elite rift = 3 chests dropped")
	Chests.enqueue(p_ch, drops)
	var opened := Chests.open_at(p_ch, 0, "orion", true, rng)
	check(bool(opened.ok) and int(opened.coins) > 0 and int(opened.gems) > 0 and int(opened.xp) > 0 and Chests.pending(p_ch).size() == 2,
		"opening a chest grants coins/gems/xp and removes it from queue")

	# --- 9. Achievements & Rebalanced Unlocks (Reaper 10k, Valkyrie Normal Mid, Oracle Normal Final) ---
	var p_ach: Dictionary = MetaProfile.ensure({})
	var r_ach := _fake_run("orion", "normal", 650.0, 10200, 320000, 520, 180.0, 480.0)
	var unlocked_achs := Achievements.record_run_and_evaluate(p_ach, r_ach)
	check(unlocked_achs.size() >= 6, "big run unlocks multiple permanent achievements (got %d)" % unlocked_achs.size())
	check(Economy.is_unlocked(p_ach, "reaper", false), "10,000 kills achievement auto-unlocks reaper")
	check(Economy.is_unlocked(p_ach, "oracle", false) and Economy.is_unlocked(p_ach, "valkyrie", false), "normal mid+final boss kills auto-unlock valkyrie & oracle")
	var cl := Achievements.claim(p_ach, "ach_unlock_reaper", true)
	check(bool(cl.ok) and int(cl.gems) == 60 and not bool(Achievements.claim(p_ach, "ach_unlock_reaper", true).ok),
		"claiming reaper achievement grants PC-scaled 60 gems once (ceil(50*1.2))")
	check(Achievements.LIST.size() >= 29 and int(Chests.TIER_TABLE[6].gems[1]) == 20,
		"expanded 29+ achievements and Divine boss chest gems capped at 20")

	# --- 10. Daily Shop (6 slots, guaranteed 50% off, deterministic) & UI Themes ---
	var p_sh: Dictionary = MetaProfile.ensure({"coins": 5000, "gems": 1000})
	var items_a := DailyShop.daily_items(p_sh, "2026-12-14")
	var items_b := DailyShop.daily_items(p_sh, "2026-12-14")
	check(items_a.size() == 6 and String(items_a[0].title) == String(items_b[0].title), "daily shop has 6 deterministic slots for same date")
	var has_50 := false
	var has_ach_ship := false
	for it: Dictionary in items_a:
		if int(it.discount) == 50: has_50 = true
		if String(it.kind) == "ship" and String(Economy.unlock_info(String(it.ship_id)).kind) == "ach": has_ach_ship = true
	check(has_50, "daily shop always includes a guaranteed 50% off slot")
	check(not has_ach_ship, "daily shop excludes achievement-only ships")
	var buy_slot := DailyShop.buy_daily(p_sh, 2, "2026-12-14", rng)
	check(bool(buy_slot.ok) and not bool(DailyShop.buy_daily(p_sh, 2, "2026-12-14", rng).ok), "daily shop slot can be purchased once per day")
	var buy_theme := DailyShop.buy_or_equip_theme(p_sh, "solar_gold")
	check(bool(buy_theme.ok) and int(buy_theme.cost) == 200 and String(p_sh.active_theme) == "solar_gold", "purchasing & equipping UI theme works")

	# --- 11. RunState.apply_meta_mods Live Combat Wiring ---
	var catalog: Dictionary = root.get_node("App").source_catalog
	var s_base := State.new()
	s_base.setup(catalog, 100)
	s_base.apply_ship("orion")
	var s_meta := State.new()
	s_meta.setup(catalog, 100)
	s_meta.apply_ship("orion")
	s_meta.apply_meta_mods({"hp": 50.0, "shield": 40.0, "damage": 0.25, "dmg_reduce": 0.15, "boss_dmg": 0.30, "ult": 0.20, "perk": 0.25})
	check(absf(s_meta.max_hp - (s_base.max_hp + 50.0)) < 0.01, "apply_meta_mods boosts max_hp")
	check(absf(s_meta.shield - (s_base.shield + 40.0)) < 0.01, "apply_meta_mods boosts shield")
	check(s_meta.attack_damage() > s_base.attack_damage(), "apply_meta_mods boosts attack_damage")
	s_base.add_ult(20.0)
	s_meta.add_ult(20.0)
	check(s_meta.ult_charge > s_base.ult_charge, "apply_meta_mods boosts ultimate charge rate")
	s_base.add_perk_gauge(20.0)
	s_meta.add_perk_gauge(20.0)
	check(s_meta.perk_gauge > s_base.perk_gauge, "apply_meta_mods boosts perk gauge rate")

	# --- 12. P8-15 F2P Progression Simulation (45 normal 8-min runs across 15 days, $0 spent) ---
	var f2p: Dictionary = MetaProfile.ensure({})
	for day in range(1, 16):
		var dkey := "2026-12-%02d" % day
		Economy.claim_daily_free_gems(f2p, true, dkey)
		for run_i in 3:
			if run_i < 2: Economy.activate_double_xp(f2p, dkey)
			var mid: Variant = 190.0 if day >= 2 else null
			var fin: Variant = 460.0 if day >= 5 else null
			var sim_r := _fake_run("orion", "normal", 480.0, 260, 80000 + day * 15000, 120 + day * 10, mid, fin)
			MetaProfile.settle_run(f2p, sim_r, true, rng)
			while not Chests.pending(f2p).is_empty():
				Chests.open_at(f2p, 0, "orion", true, rng)
			for row: Dictionary in Achievements.rows(f2p, true):
				if bool(row.completed) and not bool(row.claimed):
					Achievements.claim(f2p, String(row.id), true)
	check(MetaProgression.ship_level(f2p, "orion") >= 20, "F2P 15-day simulation reaches ship Lv.20+ (SU5 unlocked) (got Lv.%d)" % MetaProgression.ship_level(f2p, "orion"))
	check(int(f2p.coins) >= 35000, "F2P 15-day simulation earns >=35,000 coins (got %d)" % int(f2p.coins))
	check(int(f2p.gems) >= 1800 and int(f2p.gems) <= 3000, "F2P 15-day simulation earns balanced gem total (1,800..3,000, enough for gem ships; got %d)" % int(f2p.gems))
	check(Economy.difficulty_stars(f2p, "normal") >= 2 and Economy.total_stars(f2p) >= 4, "difficulty stars accumulate cleanly across mid/final/1M milestones")
	check(Economy.is_unlocked(f2p, "reaper", false) and Economy.is_unlocked(f2p, "oracle", false), "F2P simulation unlocks both achievement ships")

	# --- 13. Level-Scaled Stat Growth & Solo Revive (10 Gems / 1 Ad; Blocked in Co-op & Versus) ---
	var st1 := MetaProgression.level_stat_step("titan", 1)
	var st16 := MetaProgression.level_stat_step("titan", 16)
	var st26 := MetaProgression.level_stat_step("titan", 26)
	check(String(st1.stat) == "damage" and float(st16.step) > float(st1.step) and float(st26.step) > float(st16.step),
		"stat increment scales upward with ship level (Lv.1=%.3f < Lv.16=%.3f < Lv.26=%.3f)" % [float(st1.step), float(st16.step), float(st26.step)])
	var titan_mods := MetaProgression.ship_level_mods(5, "titan")
	check(titan_mods.has("damage") and titan_mods.has("rate") and titan_mods.has("crit_dmg"),
		"Titan stat rotation is diversified (includes damage/rate/crit_dmg, not pure defense)")

	var p_rev := MetaProfile.ensure({})
	p_rev["gems"] = 15
	var buy_ok := Economy.buy_revive(p_rev)
	check(bool(buy_ok.ok) and int(p_rev.gems) == 5, "solo gem revive deducts 10 gems (15 -> 5)")
	var buy_fail := Economy.buy_revive(p_rev)
	check(not bool(buy_fail.ok) and int(p_rev.gems) == 5, "gem revive rejected when gems < 10")

	var s_solo := State.new()
	s_solo.setup(catalog, 101)
	s_solo.apply_ship("orion")
	s_solo.allow_continue_prompt = true
	check(s_solo.can_offer_continue() and s_solo.can_ad_revive(), "solo run allows continue & 1 free ad revive")
	s_solo.start_death()
	s_solo.advance_frame(5.0, Vector2.ZERO, Vector2.ZERO, false)
	check(s_solo.revive_prompt_open and not s_solo.over, "solo death pauses for continue prompt instead of finishing immediately")
	check(s_solo.revive_from_death("ad") and not s_solo.dying and s_solo.hp == s_solo.max_hp and s_solo.invincible >= 3.5, "solo ad revive restores full HP + 3.5s invuln")
	check(not s_solo.can_ad_revive() and not s_solo.can_offer_continue() and not s_solo.revive_from_death("gem"), "solo continue revive is strictly 1 time total (ad OR gem)")
	var s_gem := State.new()
	s_gem.setup(catalog, 104); s_gem.apply_ship("orion"); s_gem.allow_continue_prompt = true
	s_gem.start_death()
	check(s_gem.revive_from_death("gem") and s_gem.gem_revives_used == 1 and not s_gem.can_offer_continue(), "solo gem revive works once then locks further continue revives")

	var s_vs := State.new()
	s_vs.setup(catalog, 102)
	s_vs.match_mode = "versus"
	s_vs.allow_continue_prompt = true
	check(not s_vs.can_offer_continue() and not s_vs.can_ad_revive() and not s_vs.revive_from_death("gem"), "versus strictly blocks gem & ad revive")

	var s_coop := State.new()
	s_coop.setup(catalog, 103)
	s_coop.setup_coop(["orion", "flare"])
	s_coop.allow_continue_prompt = true
	check(not s_coop.can_offer_continue() and not s_coop.can_ad_revive() and not s_coop.revive_from_death("gem"), "coop strictly blocks gem & ad revive")

	print("META_SYSTEM checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
