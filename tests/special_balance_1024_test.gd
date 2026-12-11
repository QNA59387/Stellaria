extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
const Rules = preload("res://scripts/core/card_rules.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Kits = preload("res://scripts/core/ship_kits.gd")
const Ultimates = preload("res://scripts/core/ultimates.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(ship := "orion") -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 20261024)
	s.apply_ship(ship)
	s.spawning = false
	return s

func special(s: RefCounted, id: String) -> Dictionary:
	for card: Dictionary in s.special_pool:
		if String(card.id) == id: return card
	return {}

func take(s: RefCounted, id: String) -> void:
	s.cards.assign([special(s, id)])
	s.special_draw = true; s.chest_choices = true; s.special_picks = 0
	check(s.apply_special(0), "take %s" % id)

func _initialize() -> void:
	await process_frame
	var s := fresh()
	for stage in 3: take(s, "special_power")
	# The ship's own +35% attack is kept apart from the card stats since 2026-12-11 (ship_damage).
	check(is_equal_approx(s.stat("damage"), 0.75) and is_equal_approx(s.stat("rate"), 0.75) and is_equal_approx(s.ship_damage, 0.35), "limit break totals (stages stack, 2026-10-29)")
	for stage in 3: take(s, "special_crit")
	check(is_equal_approx(s.stat("crit"), 0.60) and is_equal_approx(s.stat("crit_dmg"), 155.0), "critical awakening totals (stages stack)")
	for stage in 3: take(s, "special_score")
	s.score = 0; s.add_score(100)
	check(s.score == 150, "future score multiplier")
	var hp0: float = s.max_hp
	for stage in 3: take(s, "special_fortress")
	check(is_equal_approx(s.max_hp - hp0, 325.0) and is_equal_approx(s.stat("regen"), 7.2), "hull totals (stages stack)")
	var wish := fresh()
	# A Wish is chosen during one three-pick special chest. Its reward appears
	# only after the last special pick, and before a pending level-up offer.
	wish.cards.assign([special(wish, "special_wish")])
	wish.special_draw = true; wish.chest_choices = true; wish.special_picks = 0
	check(wish.apply_special(0), "take deferred wish")
	wish.cards.assign([special(wish, "special_power")]); check(wish.apply_special(0), "take second special after wish")
	wish.cards.assign([special(wish, "special_crit")]); check(wish.apply_special(0), "take final special after wish")
	check(wish.wish_reward_active and wish.cards.size() == 1 and int(wish.cards[0].tier) == 4, "wish opens one visible legendary reward after three picks")
	check(wish._apply_card(0) and int(wish.last_wish_reward.get("tier", -1)) == 4, "wish reward is granted only after its visible card is chosen")
	var open := Rules.special_choices(s.special_pool, {}, s.rng)
	check(open.all(func(card): return String(card.id) != "special_rapid"), "rapid-fire removed")
	var guard := fresh()
	guard.stats.special_combo = 1.0; guard.shield_lock = 0.01; guard.combo_guards = 0
	guard.tick(0.02, Vector2.ZERO, guard.player, false)
	check(guard.combo_guards == 1, "shield recharge grants combo guard")
	var reroll := fresh()
	reroll.stats.special_reroll = 3.0; reroll.xp = reroll.next_xp; reroll.tick(0.01, Vector2.ZERO, reroll.player, false)
	check(reroll.level_rerolls_left == 3, "per-level shared one-card reroll budget")
	var same_tier: Array[Dictionary] = []
	for card: Dictionary in reroll.available_cards():
		if int(card.tier) == 0: same_tier.append(card)
	reroll.cards.assign(same_tier.slice(0, 3))
	var kept_tier := int(reroll.cards[1].tier)
	var old_id := String(reroll.cards[1].id)
	check(reroll.reroll_level_card(1) and int(reroll.cards[1].tier) == kept_tier and String(reroll.cards[1].id) != old_id and reroll.level_rerolls_left == 2, "one-card reroll preserves exact rarity and spends one shared charge")
	var splitter := fresh("splitter"); splitter.ult_storm = 1.0
	check(is_equal_approx(Kits.rate_factor(splitter), 1.3) and is_equal_approx(Kits.speed_factor(splitter), 1.3), "splitter ultimate speed buffs")
	check(is_equal_approx(Ultimates.charge_rate("orion"), 1.3), "orion ultimate circulation")
	var charge := fresh()
	for stage in 3: take(charge, "special_ultimate_charge")
	var charge_before: float = charge.ult_charge
	charge.add_ult(10.0)
	check(is_equal_approx(charge.stat("ult_gain"), 1.25) and is_equal_approx(charge.ult_charge - charge_before, 10.0 * 2.25 * Ultimates.charge_rate("orion")), "special ultimate charge stacks to +125% (15+40+70) and affects gained charge")
	var titan: Dictionary = Ships.by_id("titan").mods
	check(is_equal_approx(titan.rate, 0.25) and int(titan.shots) == 2 and int(titan.special_dash) == -1, "titan current requested balance")
	print("SPECIAL_BALANCE_1024 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
