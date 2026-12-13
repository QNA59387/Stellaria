extends SceneTree
## 글리치 (2026-10-28): entry gating, the 5% long-run share, 60/40 polarity, ranges, eligibility, applied value = shown value,
## family cards never glitched, 진폭 하한, rerolls keep the other cards' glitches, hidden weight per glitch card.
const State = preload("res://scripts/core/run_state.gd")
const Glitch = preload("res://scripts/core/glitch.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(seed: int) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, seed)
	s.apply_ship("orion")
	s.level = 20
	return s

func sample(s: RefCounted, offers: int) -> Dictionary:
	var counted := 0
	var glitched := 0
	var ups := 0
	var bad_range := 0
	var bad_value := 0
	var family_glitched := 0
	for i in offers:
		for card: Dictionary in s.draw_cards(s.available_cards(), 3):
			if Glitch.is_family(card):
				if card.has("glitch"): family_glitched += 1
				continue
			counted += 1
			if not card.has("glitch"): continue
			glitched += 1
			var g: Dictionary = card.glitch
			var pct := int(g.pct)
			if bool(g.up): ups += 1
			if bool(g.up) and (pct < 5 or pct > 40): bad_range += 1
			if not bool(g.up) and (pct > -5 or pct < -30): bad_range += 1
			if absf(float(card.value) / float(g.from) - (1.0 + pct / 100.0)) > 0.006: bad_value += 1
			# 2026-10-29: the shown change is the real one in the card's unit, signed like the glitch.
			if not g.has("change") or (String(g.change).begins_with("+") != bool(g.up)): bad_value += 1
	return {"counted": counted, "glitched": glitched, "ups": ups, "bad_range": bad_range, "bad_value": bad_value, "family": family_glitched}

func verify() -> void:
	var s := fresh(1)
	var r := sample(s, 300)
	check(r.glitched == 0, "no glitch before 글리치 회로")
	check(not s.available_cards().any(func(c: Dictionary) -> bool: return String(c.id) == "glitch_rate"), "glitch upgrades wait for the entry card")
	check(s.available_cards().any(func(c: Dictionary) -> bool: return String(c.id) == "glitch_core"), "the entry card is in the epic pool")
	s.stats["glitch"] = 1.0
	check(not s.available_cards().any(func(c: Dictionary) -> bool: return String(c.id) == "glitch_core") and s.available_cards().any(func(c: Dictionary) -> bool: return String(c.id) == "glitch_rate"), "after the entry card: no second copy, upgrades open")
	r = sample(s, 6000)
	var share := float(r.glitched) / float(r.counted)
	print("GLITCH share %.4f of %d, up %.3f" % [share, r.counted, float(r.ups) / maxf(1.0, r.glitched)])
	check(is_equal_approx(Glitch.GLITCH_TARGET, 0.20) and absf(share - Glitch.GLITCH_TARGET) < 0.02, "about 20%% of offered ordinary cards carry a glitch, one in five (%.3f)" % share)
	check(absf(float(r.ups) / float(r.glitched) - 0.6) < 0.06, "60 percent of glitches raise")
	check(r.bad_range == 0, "every glitch is within +5..+40 / -30..-5 percent")
	check(r.bad_value == 0, "the applied value is the original changed by exactly the shown percent")
	check(r.family == 0, "glitch family cards are never glitched themselves")
	# Ranks and counts (value 1 or 2) cannot move by a real 5%: never eligible.
	var rank_card := {"id": "x", "effect": "pierce", "value": 1.0, "tier": 1, "cap": 3, "description": "관통 +1"}
	check(not Glitch.eligible(s, rank_card), "a 1-rank card is not eligible (no glitch only on paper)")
	var power := {"id": "power_0", "effect": "damage", "value": 0.12, "tier": 0, "cap": 5, "description": "공격력 +12%"}
	check(Glitch.eligible(s, power), "공격력 +12% is eligible")
	var made: Dictionary = Glitch.make(s, power)
	check(made.has("glitch") and not power.has("glitch") and String(made.description) == "공격력 +%d%%" % roundi(float(made.value) * 100.0), "the copy's text shows its value and the pool card is untouched")
	# Picking a glitched card adds the glitched value.
	var before: float = s.stat("damage")
	s.cards.assign([made])
	s.choose_card(0); s.choose_card(0)
	check(is_equal_approx(s.stat("damage"), before + float(made.value)), "picking a glitched card applies the shown value")
	# A lowered card is made up for (2026-12-13 rework): once one is picked, the glitches of the next offer that has any all rise.
	var low: Dictionary = power.duplicate(true)
	low.value = 0.10; low.description = "공격력 +10%"
	low.glitch = {"up": false, "pct": -17, "from": 0.12, "change": "-2%"}
	check(not s.glitch_owed, "nothing owed before a lowered card is picked")
	s.cards.assign([low])
	s.choose_card(0); s.choose_card(0)
	check(s.glitch_owed, "picking a lowered card: the next glitches rise")
	var made_up := false
	var all_up := true
	for i in 200:
		var offer: Array[Dictionary] = s.draw_cards(s.available_cards(), 3)
		var glitched: Array = offer.filter(func(c: Dictionary) -> bool: return c.has("glitch"))
		if glitched.is_empty(): continue
		made_up = true
		all_up = glitched.all(func(c: Dictionary) -> bool: return bool(c.glitch.up))
		break
	check(made_up and all_up and not s.glitch_owed, "the next offer with a glitch has only rising ones, and then the debt is paid")
	s.cards.assign([made if bool(made.glitch.up) else power])
	s.choose_card(0); s.choose_card(0)
	check(not s.glitch_owed, "picking a raised or plain card owes nothing")
	# 진폭 하한 +10: up 15..40, down 15..30.
	s.stats["glitch_floor"] = 10.0
	var spans: Array = Glitch.ranges(s)
	check(spans[0] == Vector2(15, 40) and spans[1] == Vector2(15, 30), "진폭 하한 raises both minimums")
	s.stats["glitch_floor"] = 50.0
	spans = Glitch.ranges(s)
	check(spans[0].x <= spans[0].y and spans[1].x <= spans[1].y, "the minimum never passes the maximum")
	s.stats["glitch_floor"] = 10.0
	r = sample(s, 3000)
	check(r.bad_value == 0, "values stay exact with 진폭 하한")
	# Rerolling one card keeps the others' glitches.
	s = fresh(7); s.stats["glitch"] = 1.0; s.stats["glitch_rate"] = 0.95
	s.cards = s.draw_cards(s.available_cards(), 3)
	s.level_rerolls_left = 3
	var kept: Array = [s.cards[1].duplicate(true), s.cards[2].duplicate(true)]
	s.reroll_level_card(0)
	check(s.cards[1] == kept[0] and s.cards[2] == kept[1], "a single reroll leaves the other cards (and their glitches) as they were")
	var ids := {}
	for card: Dictionary in s.cards: ids[String(card.id)] = true
	check(ids.size() == s.cards.size(), "no card offered twice after a reroll")
	# Hidden weight: each glitch card has its own, +0.1 per epic miss, 2x at most, reset only when the offer is settled.
	var pity := {}
	for i in 15: CardLines.record_featured_rarity({"id": "power_3", "tier": 3}, pity)
	check(is_equal_approx(CardLines.featured_multiplier("glitch_core", 3, pity), 2.0) and is_equal_approx(CardLines.featured_multiplier("glitch_rate", 3, pity), 2.0), "epic misses raise each glitch card's weight to 2x at most")
	CardLines.record_featured_rarity({"id": "glitch_rate", "tier": 3}, pity)
	CardLines.commit_featured_offer([{"id": "glitch_rate", "tier": 3}], pity)
	check(is_equal_approx(CardLines.featured_multiplier("glitch_rate", 3, pity), 1.0) and is_equal_approx(CardLines.featured_multiplier("glitch_core", 3, pity), 2.0), "only the settled card's weight resets")
	print("GLITCH checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
