extends RefCounted
## Unified Meta Progression coordinator: initializes v2 profile keys, computes clamped
## combined run modifiers (ship level + 16 base upgrades + shared skill tree), and settles
## end-of-run rewards (coins + first-run floor, ship/account XP, chests, achievements).

const Ships = preload("res://scripts/core/ships.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const BaseUpgrades = preload("res://scripts/meta/base_upgrades.gd")
const SkillTree = preload("res://scripts/meta/skill_tree.gd")
const Chests = preload("res://scripts/meta/chests.gd")
const Achievements = preload("res://scripts/meta/achievements.gd")
const DailyShop = preload("res://scripts/meta/daily_shop.gd")
const ShipTraits = preload("res://scripts/meta/ship_traits.gd")
const Mailbox = preload("res://scripts/meta/mailbox.gd")
const PlayerProfile = preload("res://scripts/meta/player_profile.gd")
const SeasonPass = preload("res://scripts/meta/season_pass.gd")

static func ensure(profile: Dictionary) -> Dictionary:
	if not profile.has("coins"): profile["coins"] = 0
	if not profile.has("gems"): profile["gems"] = 0
	if not profile.has("tickets"): profile["tickets"] = 0
	if not profile.has("first_run_bonus_claimed"): profile["first_run_bonus_claimed"] = false
	if profile.get("unlocked_ships") is not Array: profile["unlocked_ships"] = [Ships.DEFAULT]
	var unlocked: Array = profile["unlocked_ships"]
	if Ships.DEFAULT not in unlocked: unlocked.insert(0, Ships.DEFAULT)
	if profile.get("ship_levels") is not Dictionary: profile["ship_levels"] = {Ships.DEFAULT: 0}
	if profile.get("ship_xp") is not Dictionary: profile["ship_xp"] = {Ships.DEFAULT: 0}
	for id: Variant in unlocked:
		var sid := Ships.safe_id(String(id))
		if not profile.ship_levels.has(sid): profile.ship_levels[sid] = 0
		if not profile.ship_xp.has(sid): profile.ship_xp[sid] = 0
	if int(profile.get("account_level", 0)) < 1: profile["account_level"] = 1
	if not profile.has("account_xp"): profile["account_xp"] = 0
	if profile.get("base_upgrades") is not Dictionary: profile["base_upgrades"] = {}
	BaseUpgrades.ensure(profile)
	SkillTree.ensure(profile)
	if profile.get("pending_chests") is not Array: profile["pending_chests"] = []
	Achievements.ensure(profile)
	if profile.get("owned_themes") is not Array: profile["owned_themes"] = ["cyber_violet"]
	if String(profile.get("active_theme", "")) == "": profile["active_theme"] = "cyber_violet"
	if profile.get("passes") is not Dictionary: profile["passes"] = {}
	Mailbox.ensure(profile)
	PlayerProfile.ensure(profile)
	SeasonPass.ensure(profile)
	Economy.auto_convert_excess_vouchers(profile)
	return profile

## Combined clamped stat modifiers for a sortie. Returns empty dictionary for a fresh Lv.1 profile
## with zero base upgrades and zero skill tree points so baseline snapshot parity is preserved.
static func run_mods(profile: Dictionary, ship_id: String) -> Dictionary:
	ensure(profile)
	var combined: Dictionary = {}
	var slv := MetaProgression.ship_level(profile, ship_id)
	var sources: Array = [
		MetaProgression.ship_level_mods(slv, ship_id),
		ShipTraits.active_mods(ship_id, slv),
		BaseUpgrades.stat_mods(profile),
		SkillTree.stat_mods(profile),
	]
	for src: Variant in sources:
		if src is not Dictionary: continue
		for key: Variant in (src as Dictionary):
			var k := String(key)
			combined[k] = float(combined.get(k, 0.0)) + float((src as Dictionary)[key])
	return SkillTree.clamp_meta_mods(combined)

static func total_coin_bonus_pct(profile: Dictionary, ship_id: String) -> float:
	return float(run_mods(profile, ship_id).get("coin_gain", 0.0))

static func max_speed_tier(profile: Dictionary) -> int:
	ensure(profile)
	if Economy.has_pass(profile, "speed_3x"): return 3 # 3x unlocked via shop pass (synced with Skill Tree)
	var mods := SkillTree.stat_mods(profile)
	if float(mods.get("speed_3x", 0.0)) > 0.0: return 3
	if float(mods.get("speed_2x_full", 0.0)) > 0.0: return 2
	return 1

## Settles a finished solo run (skipped for tutorial / versus / coop).
static func settle_run(profile: Dictionary, state: Variant, pc_mode: bool = true, rng: RandomNumberGenerator = null) -> Dictionary:
	ensure(profile)
	var ship_id := Ships.safe_id(String(state.get("ship_id")))
	var coin_bonus := total_coin_bonus_pct(profile, ship_id)
	var coin_info := Economy.run_coins(state, coin_bonus, Economy.has_pass(profile, "double_coins"))
	var earned_coins := int(coin_info.total)
	profile["coins"] = int(profile.get("coins", 0)) + earned_coins
	var first_run_topup := Economy.apply_first_run_floor(profile)

	var dr := Economy.sync_daily_rewards(profile)
	var double_xp := bool(dr.get("xp_active", false))
	if double_xp: dr["xp_active"] = false
	var raw_xp := MetaProgression.run_ship_xp(state, false)
	var ship_xp_gain := raw_xp * 2 if double_xp else raw_xp
	var ship_prog := MetaProgression.add_ship_xp(profile, ship_id, ship_xp_gain, pc_mode)
	var acct_prog := MetaProgression.add_account_xp(profile, raw_xp, pc_mode)

	var drops := Chests.run_drops(state, rng)
	Chests.enqueue(profile, drops)
	var new_achs := Achievements.record_run_and_evaluate(profile, state)
	var new_miles := Economy.evaluate_milestones(profile, state, pc_mode)
	var season_xp := maxi(25, int(round(float(raw_xp) * 0.6)))
	var season_prog := SeasonPass.add_xp(profile, season_xp, true)
	SeasonPass.record_run_quests(profile, state)
	var earned_gems_total := int(ship_prog.get("reward_gems", 0)) + int(acct_prog.get("reward_gems", 0))
	PlayerProfile.record_run(profile, state, earned_coins + first_run_topup, earned_gems_total)

	return {
		"coins": earned_coins,
		"first_run_topup": first_run_topup,
		"coin_info": coin_info,
		"double_xp_used": double_xp,
		"ship_prog": ship_prog,
		"acct_prog": acct_prog,
		"chests": drops,
		"new_achievements": new_achs,
		"new_milestones": new_miles,
		"season_prog": season_prog,
	}
