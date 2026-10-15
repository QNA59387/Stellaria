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
	Effects.impact(s, {"damage": 10.0, "hit": {}}, foe)
	check(float(foe.get("burn_time", 0.0)) <= 0.0, "fire lines alone do not ignite: the source card does")
	Effects.impact(s, {"damage": 10.0, "hit": {}, "incendiary": 1.0}, foe)
	check(float(foe.get("burn_time", 0.0)) > 0.0, "a 화염탄 hit ignites")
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
	Effects.impact(s, {"damage": 10.0, "hit": {}, "incendiary": 1.0}, first)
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
	# --- An attribute is off until its source card is owned.
	s = fresh()
	check(Synergy.active(s.stats, "방벽") and Synergy.active(s.stats, "체력") and Synergy.active(s.stats, "무속성"), "방벽, 체력 and neutral are always on")
	check(not Synergy.active(s.stats, "화염") and not Synergy.active(s.stats, "빙결") and not Synergy.active(s.stats, "전기"), "화염, 빙결, 전기 start off")
	var kinds := {}
	for i in 400:
		for drawn: Dictionary in CardLines.draw(s.available_cards(), s.stats, s.owned, 20, "화염", 1.0, 3, s.rng):
			kinds[String(drawn.get("attr", "")) if drawn.has("line") else String(drawn.effect)] = true
	check(not kinds.has("화염") and not kinds.has("빙결") and not kinds.has("전기") and not kinds.has("fire_power") and not kinds.has("frost_brittle") and not kinds.has("shock_power"), "no element line or modifier is offered before its source")
	check(kinds.has("incendiary") or kinds.has("frost_shot") or kinds.has("shock_shot"), "the source cards are offered")
	s.stats["incendiary"] = 1.0
	kinds.clear()
	for i in 600:
		for drawn: Dictionary in CardLines.draw(s.available_cards(), s.stats, s.owned, 20, "화염", 1.0, 3, s.rng):
			kinds[String(drawn.get("attr", "")) if drawn.has("line") else String(drawn.effect)] = true
	check(kinds.has("화염") and kinds.has("fire_power") and not kinds.has("빙결"), "owning 화염탄 switches fire on, and only fire")
	# --- 빙결탄 and the frost lines.
	s = fresh(); s.stats["frost_shot"] = 1.0; s.stats["frost_area"] = 100.0; s.stats["frost_slow"] = 20.0; s.stats["frost_time"] = 1.0
	var hit_at := target(s, Vector2(900, 400))
	Effects.impact(s, {"damage": 10.0, "hit": {}}, hit_at)
	check(s.fields.size() == 1 and is_equal_approx(s.fields[0].radius, 70.0 * 2.0) and is_equal_approx(s.fields[0].power, 0.45) and is_equal_approx(s.fields[0].life, 3.0), "빙결탄 opens a zone: range, slow and time lines apply")
	Effects.impact(s, {"damage": 10.0, "hit": {}}, hit_at)
	check(s.fields.size() == 1, "the next hit within the cooldown opens no second zone")
	s.frost_cd = 0.0
	Effects.impact(s, {"damage": 10.0, "hit": {}}, hit_at)
	check(s.fields.size() == 1 and is_equal_approx(s.fields[0].life, 3.0), "a hit on the same spot only refreshes it")
	var inside := target(s, Vector2(930, 400))
	check(Effects.motion_scale(s, inside.pos) < 0.6, "enemies in the zone are slowed for sure")
	s.stats["frost_chill"] = 30.0
	check(is_equal_approx(Synergy.enemy_damage_factor(s, inside), 0.7), "한파 cuts what an enemy in the zone deals")
	check(is_equal_approx(Synergy.enemy_damage_factor(s, target(s, Vector2(100, 100))), 1.0), "and nothing outside")
	s.stats["frost_bullet"] = 40.0
	check(Effects.motion_scale(s, Vector2(930, 400), true) < Effects.motion_scale(s, Vector2(930, 400), false) + 0.001, "탄 감속 also slows enemy shots in the zone")
	s.stats["frost_count"] = 2.0
	check(Synergy.zone_limit(s) == 10, "냉기 지대 수 raises the zone limit")
	s.stats["frost_rate"] = 50.0
	check(is_equal_approx(Synergy.zone_rate(s), 0.5), "생성 간격 단축")
	# --- 감전탄, chain lines and the stun.
	s = fresh(); s.stats["shock_shot"] = 1.0
	var origin := target(s, Vector2(900, 400)); var n1 := target(s, Vector2(980, 400)); var n2 := target(s, Vector2(980, 460)); var n3 := target(s, Vector2(980, 340))
	var h1: float = n1.hp; var h3: float = n3.hp
	Effects.impact(s, {"damage": 100.0, "hit": {}}, origin)
	check(n1.hp < h1 and n2.hp < 1000000.0 and is_equal_approx(n3.hp, h3), "감전탄 chains to two enemies")
	s.stats["shock_count"] = 1.0
	h3 = n3.hp
	Effects.impact(s, {"damage": 100.0, "hit": {}}, origin)
	check(n3.hp < h3, "연쇄 적 수 +1 reaches a third")
	s = fresh(); s.stats["shock_shot"] = 1.0; s.stats["shock_stun"] = 0.5; s.stats["shock_hp"] = 2.0; s.stats["shock_dmg"] = 100.0
	origin = target(s, Vector2(900, 400)); n1 = target(s, Vector2(980, 400)); h1 = n1.hp
	Effects.impact(s, {"damage": 100.0, "hit": {}}, origin)
	check(float(n1.get("stun_time", 0.0)) >= 0.5, "감전 스턴 stuns the chained enemy")
	check(h1 - n1.hp > 100.0 * 0.35 * 2.0 + 150.0, "연쇄 피해 (+100%) and 체력 비례 타격 (capped at 30 shots) add up")
	s.stats["shock_range"] = 100.0
	var far_target := target(s, Vector2(900, 400 + 240))
	var far_hp: float = far_target.hp
	Effects.impact(s, {"damage": 100.0, "hit": {}}, origin)
	check(far_target.hp < far_hp, "연쇄 거리 +100% reaches the far enemy (130 -> 260)")
	var boss_like := target(s, Vector2(900, 440)); boss_like.kind = 13
	Synergy.shock_hit(s, boss_like)
	check(float(boss_like.get("stun_time", 0.0)) <= 0.0, "bosses cannot be stunned")
	s.enemies.erase(boss_like)
	s.tick(0.5, Vector2.ZERO, s.player, false)
	check(float(n1.get("stun_time", 0.0)) < 0.5, "the stun runs down")
	# --- Attribute choice on the state.
	s = fresh()
	check(s.attribute == "무속성" and s.set_attribute("화염") and s.attribute == "화염" and not s.set_attribute("없음"), "attribute choice")
	check(is_equal_approx(s.attribute_odds()["화염"], 30.0), "state odds follow the choice")
	print("CARD_LINES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
