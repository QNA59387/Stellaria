extends SceneTree
## Attribute card lines (2026-10-16): odds, limits that shrink the offer, stacking, drawing, and the fire effects.
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 16102026)
	s.spawning = false; s.player = Vector2(600, 400); s.hp = 100000; s.max_hp = 100000
	return s

func target(s: RefCounted, at: Vector2) -> Dictionary:
	var e: Dictionary = s.spawn_enemy(at, 0)
	e.pos = at; e.hp = 1000000.0; e.max_hp = e.hp
	return e

func verify() -> void:
	# --- Odds.
	var odds := CardLines.odds("화염")
	check(is_equal_approx(odds["화염"], 30.0) and is_equal_approx(odds["빙결"], 5.0) and is_equal_approx(odds["무속성"], 40.0), "chosen 30, others 5, neutral 40")
	odds = CardLines.odds("무속성")
	check(is_equal_approx(odds["무속성"], 65.0) and is_equal_approx(odds["전기"], 5.0), "neutral chosen: 65, attributes 5")
	var sum := 0.0
	for group: String in CardLines.GROUPS: sum += float(odds[group])
	check(is_equal_approx(sum, 100.0), "odds add up to 100")
	# --- Limits shrink the offer (user example: limit 60, 58 left -> only the smallest; 51 -> up to 12).
	var slow := {"id": "t", "kind": "rarity", "limit": 60.0, "values": [5, 8, 12, 16, 20, 26, 35], "unit": "%", "text": "감속", "name": "감속", "attr": "빙결"}
	check(CardLines.allowed(slow, 58.0, 20) == [0], "58 of 60 offers only the smallest")
	check(CardLines.allowed(slow, 51.0, 20) == [0, 1, 2], "51 of 60 offers up to the first that reaches the limit (12)")
	check(CardLines.allowed(slow, 0.0, 20).size() == 7 and CardLines.allowed(slow, 60.0, 20).is_empty(), "empty line offers all, a full line none")
	check(CardLines.allowed(slow, 0.0, 3).size() == 6, "신성 waits for the divine level")
	var card := CardLines.make_card(slow, 2, 51.0)
	check(is_equal_approx(card.value, 9.0) and card.description.contains("현재 +51 → +60"), "the value is clamped to the limit and the description shows the stacking")
	var steps := {"id": "c", "kind": "steps", "limit": 8.0, "values": [1, 2, 3, 4], "unit": "", "text": "연쇄 적 수", "name": "연쇄", "attr": "전기"}
	check(CardLines.allowed(steps, 7.0, 1) == [0] and CardLines.allowed(steps, 0.0, 1).size() == 4, "step lines shrink the same way")
	# --- Drawing: the chosen attribute leads, neutral leads when chosen.
	var s := fresh()
	var fire_first := 0
	var trials := 1500
	s.attribute = "화염"
	for i in trials:
		var cards: Array[Dictionary] = CardLines.draw(s.available_cards(), s.stats, s.owned, 20, "화염", 1.0, 1, s.rng)
		if CardLines.group_of(cards[0]) == "화염" or String(cards[0].get("attr", "")) == "화염": fire_first += 1
	var share := float(fire_first) / float(trials)
	check(share > 0.24 and share < 0.36, "chosen fire shows up about 30%% of the time (%.3f)" % share)
	var neutral := 0
	for i in trials:
		var cards: Array[Dictionary] = CardLines.draw(s.available_cards(), s.stats, s.owned, 20, "무속성", 1.0, 1, s.rng)
		if CardLines.group_of(cards[0]) == "무속성" and not cards[0].has("line"): neutral += 1
	share = float(neutral) / float(trials)
	check(share > 0.58 and share < 0.72, "neutral chosen: about 65%% neutral cards (%.3f)" % share)
	var three: Array[Dictionary] = CardLines.draw(s.available_cards(), s.stats, s.owned, 20, "화염", 1.0, 3, s.rng)
	check(three.size() == 3 and three[0].id != three[1].id and three[1].id != three[2].id, "three distinct cards")
	# --- Picking a line stacks and honours the five-pick limit.
	s = fresh()
	var line := CardLines.line_by_id("fire_burn")
	for i in 5:
		s.cards.clear(); s.cards.append(CardLines.make_card(line, 0, float(s.stat("fire_burn"))))
		check(s.choose_card(0), "pick %d of the line" % (i + 1))
	check(is_equal_approx(s.stat("fire_burn"), 100.0) and int(s.owned["line:fire_burn"]) == 5, "five picks add 20 each")
	check(not CardLines.available(line, s.stats, s.owned, 20), "the line leaves the pool after five picks")
	# --- The fire effects.
	s = fresh(); s.stats["fire_burn"] = 100.0
	var foe := target(s, Vector2(900, 400))
	check(Synergy.ignites(s), "any fire line makes the shots ignite")
	Effects.impact(s, {"damage": 10.0, "hit": {}}, foe)
	check(float(foe.get("burn_time", 0.0)) > 0.0, "a hit ignites")
	check(is_equal_approx(Synergy.burn_scale(s), 2.0), "화상 피해 +100% doubles burn damage")
	s.stats["fire_time"] = 2.0
	check(is_equal_approx(Synergy.burn_time(s), 5.5), "화상 지속 adds seconds")
	s = fresh(); s.stats["fire_vuln"] = 20.0
	foe = target(s, Vector2(900, 400)); foe.burn_time = 3.0
	var before: float = foe.hp
	Effects.damage(s, foe, 100.0)
	check(is_equal_approx(before - foe.hp, 100.0 * 1.08 * 1.2), "화염 취약 +20% on a burning target")
	var cold := target(s, Vector2(100, 100)); before = cold.hp
	Effects.damage(s, cold, 100.0)
	check(is_equal_approx(before - cold.hp, 100.0), "no bonus on a cold target")
	s = fresh(); s.stats["ignite_area"] = 100.0
	var first := target(s, Vector2(900, 400)); var neighbour := target(s, Vector2(960, 400)); var far := target(s, Vector2(1200, 100))
	Effects.impact(s, {"damage": 10.0, "hit": {}}, first)
	check(float(neighbour.get("burn_time", 0.0)) > 0.0 and float(far.get("burn_time", 0.0)) <= 0.0, "점화 범위 ignites the neighbours only")
	s = fresh(); s.stats["fire_chain"] = 100.0
	var dying := target(s, Vector2(900, 400)); dying.burn_time = 2.0
	neighbour = target(s, Vector2(1000, 400))
	Synergy.on_kill(s, dying)
	check(float(neighbour.get("burn_time", 0.0)) > 0.0, "화상 전이 범위 spreads fire from a burning kill")
	s = fresh(); s.stats["fire_blast"] = 200.0
	dying = target(s, Vector2(900, 400)); dying.burn_time = 2.0
	neighbour = target(s, Vector2(950, 400)); before = neighbour.hp
	Synergy.on_kill(s, dying)
	check(is_equal_approx(before - neighbour.hp, s.attack_damage() * 2.0), "소각 폭발 deals its share of attack damage")
	# --- Attribute choice on the state.
	s = fresh()
	check(s.attribute == "무속성" and s.set_attribute("화염") and s.attribute == "화염" and not s.set_attribute("없음"), "attribute choice")
	check(is_equal_approx(s.attribute_odds()["화염"], 30.0), "state odds follow the choice")
	print("CARD_LINES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
