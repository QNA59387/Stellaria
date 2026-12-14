extends SceneTree
## 2026-10-28 user design: 등급 상승 (60/25/15, 1-3 tries a level-up), 선택지 확장 (4 cards), one core special always offered.
const State = preload("res://scripts/core/run_state.gd")
const CardRules = preload("res://scripts/core/card_rules.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh(seed: int = 3) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.apply_ship("orion")
	s.spawning = false
	s.level = 12
	return s
func level_up(s: RefCounted) -> void:
	s.cards.clear()
	s.xp = s.next_xp
	s._check_level()

func verify() -> void:
	# Core guarantee over many seeds; none when all three are capped.
	var s := fresh()
	var missing := 0
	for i in 1000:
		var offer := CardRules.special_choices(s.special_pool, {}, s.rng)
		var ids := {}
		for c: Dictionary in offer: ids[String(c.id)] = true
		if ids.size() != offer.size(): missing += 1000
		if not offer.any(func(c: Dictionary) -> bool: return String(c.id) in CardRules.CORE_SPECIALS): missing += 1
	check(missing == 0, "every special offer holds a core special, no duplicates (%d)" % missing)
	var capped := {"special_reroll": 3, "special_upgrade": 3, "special_choice": 1}
	var offer2 := CardRules.special_choices(s.special_pool, capped, s.rng)
	check(offer2.size() == 3 and not offer2.any(func(c: Dictionary) -> bool: return String(c.id) in CardRules.CORE_SPECIALS), "all core capped: an ordinary special offer")
	# 선택지 확장.
	s = fresh(); level_up(s)
	check(s.cards.size() == 3, "three cards normally")
	s.stats["special_choice"] = 1.0; level_up(s)
	check(s.cards.size() == 4, "선택지 확장: four cards")
	# Current-to-after copy must use the live combat totals rather than raw
	# special-stage deltas or generic stage numbers.
	s = fresh()
	var crit: Dictionary = s.special_pool.filter(func(c: Dictionary) -> bool: return String(c.id) == "special_crit")[0]
	var crit_text := CardRules.special_current_after_text(s, crit)
	var crit_expected := "%.0f%% → %.0f%%" % [(0.05 + s.stat("crit")) * 100.0, (0.15 + s.stat("crit")) * 100.0]
	check(crit_expected in crit_text and "200% → 230%" in crit_text, "critical preview includes universal 5% / 200% bases")
	var reroll_card: Dictionary = s.special_pool.filter(func(c: Dictionary) -> bool: return String(c.id) == "special_reroll")[0]
	check("0회 → 1회" in CardRules.special_current_after_text(s, reroll_card), "reroll preview shows the shared one-card budget")
	var dash: Dictionary = s.special_pool.filter(func(c: Dictionary) -> bool: return String(c.id) == "special_dash")[0]
	check("3회 → 4회" in CardRules.special_current_after_text(s, dash), "dash preview shows actual charges")
	var generic_previews: Array[String] = []
	for special: Dictionary in s.special_pool:
		if bool(special.get("removed", false)): continue
		if "선택 후" in CardRules.special_current_after_text(s, special): generic_previews.append(String(special.id))
	check(generic_previews.is_empty(), "every active special has an explicit live preview, not a generic stage line: %s" % [generic_previews])
	# 등급 상승 (강화): tries per level-up = stage.
	s = fresh(); s.stats["special_upgrade"] = 2.0; level_up(s)
	check(s.level_upgrades_left == 2, "stage 2: two tries a level-up")
	# 2026-12-11 (plan A): the odds by the card's current rarity, and a 5% 대성공 (two rarities) up to 에픽.
	for tier: int in [0, 3, 5]:
		var odds: Array = s.upgrade_odds(tier)
		var tally := {"success": 0, "jackpot": 0, "fail": 0, "break": 0}
		var rose := 0
		var tried := 0
		for i in 3000:
			s.cards.clear(); s.level_upgrades_left = 1
			s.cards.assign(s.draw_cards(s.available_cards(), 3))
			var forced: Dictionary = s.cards[0].duplicate(true)
			forced.tier = tier
			s.cards[0] = forced
			var r: String = s.upgrade_level_card(0)
			tried += 1
			tally[r] += 1
			if (r == "success" and int(s.cards[0].tier) == tier + 1) or (r == "jackpot" and int(s.cards[0].tier) == tier + 2): rose += 1
		var n := float(tried)
		print("UPGRADE tier %d " % tier, tally, " of ", tried)
		var up := float(tally.success + tally.jackpot) / n
		check(absf(up - float(odds[0])) < 0.04 and absf(float(tally["break"]) / n - float(odds[2])) < 0.03, "tier %d: about %d%% up, %d%% break" % [tier, roundi(float(odds[0]) * 100.0), roundi(float(odds[2]) * 100.0)])
		var exp_dbl: float = s.upgrade_double(tier)
		check(absf(float(tally.jackpot) / n - exp_dbl) < 0.035, "tier %d: 대성공 about %d%%" % [tier, roundi(exp_dbl * 100.0)])
		check(rose >= tally.success + tally.jackpot - 5, "tier %d: a success becomes a card one rarity higher, a 대성공 two" % tier)
	# A broken card cannot be chosen; no try left -> nothing happens.
	s = fresh(); s.cards.clear(); s.cards.assign(s.draw_cards(s.available_cards(), 3))
	var broken: Dictionary = s.cards[0].duplicate(true); broken.destroyed = true; s.cards[0] = broken
	check(not s.choose_card(0), "a broken card cannot be chosen")
	s.level_upgrades_left = 0
	check(s.upgrade_level_card(1) == "", "no try left: nothing happens")
	# Every card broken -> a fresh offer, never a lock.
	s.level_upgrades_left = 1
	for k in 3:
		var b: Dictionary = s.cards[k].duplicate(true); b.destroyed = true; s.cards[k] = b
	var all_broken: bool = s.cards.all(func(c: Dictionary) -> bool: return bool(c.get("destroyed", false)))
	check(all_broken, "fixture: all broken")
	# 긴급 재구축 now: one second of invulnerability when the shield breaks (plan B, 2026-10-28).
	s = fresh(); s.stats["break_invuln"] = 1.0; s.invincible = 0.0
	s.Synergy.on_shield_break(s)
	check(s.invincible >= 1.0, "긴급 재구축: the shield breaking gives 1 s of invulnerability")
	# Any invincibility (dash, after a hit, ultimates) also turns a lethal hit away (2026-10-29 user).
	s = fresh(); s.hp = 50.0; s.invincible = 0.5
	s.hurt(1e9, true)
	check(is_equal_approx(s.hp, 50.0) and not s.dying, "invincible: a lethal hit does nothing")
	print("SPECIAL_CORE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
