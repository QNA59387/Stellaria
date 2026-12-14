extends SceneTree
## Attribute card lines (2026-10-16): odds, limits that shrink the offer, stacking, drawing, and the fire effects.
const State = preload("res://scripts/core/run_state.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
const CardText = preload("res://scripts/ui/card_text.gd")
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
	check(is_equal_approx(odds["화염"], 25.0) and is_equal_approx(odds["빙결"], 2.0) and is_equal_approx(odds["무속성"], 58.0) and is_equal_approx(odds["해킹"], 5.0), "chosen 25, others 2, 해킹 5 (2026-10-28), neutral 58")
	odds = CardLines.odds("무속성")
	check(is_equal_approx(odds["무속성"], 81.0) and is_equal_approx(odds["전기"], 2.0), "neutral chosen: 81 (해킹 takes 5), attributes 2")
	var sum := 0.0
	for group: String in CardLines.GROUPS: sum += float(odds[group])
	check(is_equal_approx(sum, 100.0), "odds add up to 100")
	# --- Limits shrink the offer (user example: limit 60, 58 left -> only the smallest; 51 -> up to 12).
	var slow := {"id": "frost_slow", "kind": "rarity", "limit": 60.0, "values": [5, 8, 12, 16, 20, 26, 35], "unit": "%", "text": "감속", "name": "감속", "attr": "빙결"}
	check(CardLines.allowed(slow, 58.0, 20) == [0], "58 of 60 offers only the smallest")
	check(CardLines.allowed(slow, 51.0, 20) == [0, 1, 2], "51 of 60 offers up to the first that reaches the limit (12)")
	check(CardLines.allowed(slow, 0.0, 20).size() == 7 and CardLines.allowed(slow, 60.0, 20).is_empty(), "empty line offers all, a full line none")
	check(CardLines.allowed(slow, 0.0, 3).size() == 7, "신성 is open from level 1 (2026-10-22)")
	var card := CardLines.make_card(slow, 2, 51.0)
	check(is_equal_approx(card.value, 9.0) and String(card.note).contains("현재 51% → 60%"), "the value is clamped to the limit and the description shows the stacking")
	var steps := {"id": "frost_count", "kind": "steps", "limit": 8.0, "values": [1, 2, 3, 4], "unit": "", "text": "연쇄 적 수", "name": "연쇄", "attr": "전기"}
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
	check(share > 0.19 and share < 0.31, "chosen fire shows up about 25%% of the time (%.3f)" % share)
	var neutral := 0
	for i in trials:
		var cards: Array[Dictionary] = CardLines.draw(s.available_cards(), s.stats, s.owned, 20, "무속성", 1.0, 1, s.rng)
		if CardLines.group_of(cards[0]) == "무속성" and not cards[0].has("line"): neutral += 1
	share = float(neutral) / float(trials)
	check(share > 0.66 and share < 0.82, "neutral chosen: about 74%% neutral cards (%.3f)" % share)
	var three: Array[Dictionary] = CardLines.draw(s.available_cards(), s.stats, s.owned, 20, "화염", 1.0, 3, s.rng)
	check(three.size() == 3 and three[0].id != three[1].id and three[1].id != three[2].id, "three distinct cards")
	var pity := {}
	for i in 5: CardLines.record_featured_rarity({"id": "other_mythic", "tier": 5}, pity)
	check(is_equal_approx(CardLines.featured_multiplier("barrel", 5, pity), 1.5) and is_equal_approx(CardLines.featured_multiplier("double_tap", 5, pity), 1.5), "잠긴 신화 단계도 동급 5회 누락 시 각각 1.5x를 저장")
	for i in 8: CardLines.record_featured_rarity({"id": "other_mythic", "tier": 5}, pity)
	check(is_equal_approx(CardLines.featured_multiplier("barrel", 5, pity), 2.0), "동급 누락 가중치는 최대 2x")
	CardLines.record_featured_rarity({"id": "scatter", "tier": 5}, pity)
	check(is_equal_approx(CardLines.featured_multiplier("barrel", 5, pity), 2.0), "appearing alone (e.g. rerolled away) does not reset the weight")
	CardLines.commit_featured_offer([{"id": "scatter", "tier": 5}], pity)
	check(is_equal_approx(CardLines.featured_multiplier("barrel", 5, pity), 1.0) and CardLines.featured_multiplier("double_tap", 5, pity) > 1.0, "등장한 카드의 해당 등급만 초기화되고 다른 카드 pity는 독립 유지")
	var guarded_pool: Array[Dictionary] = []
	var common_count := 0
	for guarded_candidate: Dictionary in s.pool:
		if String(guarded_candidate.id) == "double" or (int(guarded_candidate.tier) == 6 and guarded_pool.filter(func(entry: Dictionary) -> bool: return int(entry.tier) == 6).is_empty()) or (int(guarded_candidate.tier) == 0 and common_count < 2):
			guarded_pool.append(guarded_candidate)
			if int(guarded_candidate.tier) == 0: common_count += 1
	var guarded_offer := CardLines.draw(guarded_pool, s.stats, s.owned, 20, "무속성", 1.0, 4, s.rng, false, {})
	check(guarded_pool.size() == 4 and guarded_offer.size() == 3 and guarded_offer.any(func(card: Dictionary) -> bool: return String(card.id) == "double") and guarded_offer.all(func(card: Dictionary) -> bool: return int(card.tier) <= 4), "가중치 전설 카드가 제시되면 같은 선택지의 신성 카드는 낮은 후보로 교체됨")
	check(CardLines.guards_offer_rarity({"id": "glitch_core"}) and not CardLines.guards_offer_rarity({"id": "glitch_rate"}), "글리치는 최초 해금 카드만 선택지 등급을 보호함")
	check(CardLines.guards_offer_rarity({"id": "hack_core"}) and not CardLines.guards_offer_rarity({"id": "hack_power"}), "해킹은 해킹탄 해금 카드만 선택지 등급을 보호함")
	var splitter := fresh()
	splitter.apply_ship("splitter")
	check(CardLines.available(CardLines.line_by_id("double_tap"), splitter.stats, splitter.owned, 20), "스플리터도 이중 격발 후속 사격을 뽑을 수 있음")
	var delayed := CardLines.line_by_id("double_tap")
	var delayed_legendary := CardLines.make_card(delayed, 0, 0.0)
	var delayed_mythic := CardLines.make_card(delayed, 1, 1.0)
	var delayed_divine := CardLines.make_card(delayed, 2, 2.0)
	check([delayed_legendary.tier, delayed_mythic.tier, delayed_divine.tier] == [4, 5, 6] and [delayed_legendary.value, delayed_mythic.value, delayed_divine.value] == [1.0, 1.0, 2.0], "이중 격발은 전설 +1, 신화 +1, 신성 +2의 잠금 단계")
	check(String(delayed_legendary.description).contains("피해 30%") and String(delayed_mythic.description).contains("피해 50%") and String(delayed_divine.description).contains("피해 100%") and not String(delayed_legendary.description).contains("0.0"), "후속탄 피해와 잠금 문구가 시간 수치 없이 단계별로 명시됨")
	var barrel_state := fresh()
	barrel_state.owned["double"] = 1; barrel_state.stats["shots"] = 1.0
	var barrel_candidates: Array[Dictionary] = barrel_state.available_cards().filter(func(card: Dictionary) -> bool: return String(card.id) in ["double", "scatter", "volley"])
	var mythic_barrel: Array[Dictionary] = barrel_state.draw_cards(barrel_candidates, 1, 5)
	check(mythic_barrel.size() == 1 and String(mythic_barrel[0].id) == "scatter", "전설 포신 획득 후 같은 shots 효과 필터에 막히지 않고 신화 단계가 열림")
	barrel_state.owned["scatter"] = 1; barrel_state.stats["shots"] = 2.0
	barrel_candidates = barrel_state.available_cards().filter(func(card: Dictionary) -> bool: return String(card.id) in ["double", "scatter", "volley"])
	var divine_barrel: Array[Dictionary] = barrel_state.draw_cards(barrel_candidates, 1, 6)
	check(divine_barrel.size() == 1 and String(divine_barrel[0].id) == "volley" and float(divine_barrel[0].value) == 2.0, "신화 포신 획득 후 신성 +2 단계가 열림")
	# --- Picking a line stacks and honours the five-pick limit.
	s = fresh()
	var line := CardLines.line_by_id("fire_burn")
	for i in 5:
		s.cards.clear(); s.cards.append(CardLines.make_card(line, 0, float(s.stat("fire_burn"))))
		check(s.choose_card(0), "pick %d of the line" % (i + 1))
	check(is_equal_approx(s.stat("fire_burn"), 25.0) and int(s.owned["line:fire_burn"]) == 5, "five picks add 5 each (2026-10-24 values)")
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
	check(Synergy.zone_limit(s) == 3, "빙결 장판 starts at one and 다중 결빙 raises the limit")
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
	# --- 방벽 lines.
	s = fresh(); s.stats["shield"] = 100.0; s.shield = 100.0
	var plain_attack: float = s.base_damage * (1 + s.stat("damage"))
	s.stats["barrier_atk"] = 20.0
	check(is_equal_approx(s.attack_damage(), plain_attack * 1.2), "방벽 공명: attack while the shield stands")
	s.shield = 0.0
	check(is_equal_approx(s.attack_damage(), plain_attack), "no bonus without a shield")
	s.stats["barrier_wait"] = 2.0
	check(is_equal_approx(Synergy.shield_lock_time(s), 8.0), "재생성 대기 단축: 10 -> 8 s")
	s.shield = 1.0; s.shield_lock = 0.0
	s.stats["barrier_invuln"] = 0.1
	s.hurt(50.0)
	check(is_equal_approx(s.shield_lock, 8.0) and is_equal_approx(s.invincible, 0.38), "a break locks for the shortened time; 방벽 무적 extends the grace")
	s = fresh(); s.stats["shield"] = 100.0; s.shield = 10.0; s.stats["barrier_charge"] = 100.0
	s.tick(1.0, Vector2.ZERO, s.player, false)
	check(s.shield > 10.0 + 0.9, "재충전 속도 +100% doubles the regeneration")
	s = fresh(); s.stats["barrier_wave"] = 5.0; s.stats["shield"] = 10.0; s.shield = 1.0
	var bystander := target(s, Vector2(700, 400)); before = bystander.hp
	s.hurt(5.0)
	check(before - bystander.hp >= s.attack_damage() * 5.0 - 0.001, "반격 파동 hits for its multiple of attack damage")
	# The line picks themselves: the shield line adds to the same stat and refills it.
	s = fresh(); s.shield_lock = 0.0
	s.cards.clear(); s.cards.append(CardLines.make_card(CardLines.line_by_id("barrier_max"), 2, 0.0))
	var base_shield: float = s.stat("shield")
	var picked: bool = s.choose_card(0)
	check(picked and is_equal_approx(s.stat("shield"), base_shield + 24.0) and is_equal_approx(s.shield, base_shield + 24.0), "보호막 최대치 raises and fills the shield")
	# --- 체력 lines.
	s = fresh(); s.max_hp = 100.0; s.hp = 100.0
	s.cards.clear(); s.cards.append(CardLines.make_card(CardLines.line_by_id("hp_pct"), 3, 0.0))
	check(s.choose_card(0) and is_equal_approx(s.max_hp, 112.0) and is_equal_approx(s.hp, 100.0 + 12.0), "최대 체력 +12% adds twelve")
	s = fresh(); s.max_hp = 100.0; s.hp = 100.0; s.shield = 0.0; s.stats["full_guard"] = 20.0
	s.hurt(10.0)
	check(is_equal_approx(s.hp, 92.0), "풀피 방어 -20% at full health")
	s.invincible = 0.0
	s.hurt(10.0)
	check(is_equal_approx(s.hp, 82.0), "no reduction once health is missing")
	s = fresh(); s.max_hp = 100.0; s.hp = 100.0; s.shield = 0.0; s.stats["full_guard"] = 90.0
	s.hurt(10.0)
	check(is_equal_approx(s.hp, 99.0) and is_equal_approx(CardLines.line_by_id("full_guard").limit, 90.0), "완전무결 reaches the requested 90% cap on its full-health hit")
	s = fresh(); s.max_hp = 100.0; s.hp = 20.0; s.shield = 0.0; s.stats["crisis_guard"] = 30.0; s.stats["hurt_invuln"] = 0.5
	s.hurt(10.0)
	check(is_equal_approx(s.hp, 13.0) and is_equal_approx(s.invincible, 1.5), "위기 방어 below 30% and 피격 무적")
	s = fresh(); s.max_hp = 100.0; s.hp = 100.0; s.stats["full_atk"] = 25.0
	plain_attack = s.base_damage * (1 + s.stat("damage"))
	check(is_equal_approx(s.attack_damage(), plain_attack * 1.25), "풀피 공격 at full health")
	s.hp = 90.0
	check(is_equal_approx(s.attack_damage(), plain_attack), "and not below")
	s.max_hp = 200.0; s.hp = 150.0; s.stats["giant"] = 2.0
	check(is_equal_approx(s.attack_damage(), plain_attack * 1.16), "거목: +2% per 25 max health")
	# --- The treasure meteor is back, with a trail, and pays experience.
	s = fresh(); s.spawning = true; s.treasure_next = 0.0; s.spawn_timer = INF
	s.tick(0.1, Vector2.ZERO, s.player, false)
	var treasure_found := false
	for e: Dictionary in s.enemies:
		if int(e.kind) == 24: treasure_found = true
	check(treasure_found, "a treasure meteor spawns again")
	for i in 10: s.tick(0.1, Vector2.ZERO, s.player, false)
	var trail_len := 0
	for e: Dictionary in s.enemies:
		if int(e.kind) == 24: trail_len = (e.get("trail", []) as Array).size()
	check(trail_len >= 3, "it leaves a trail (%d points)" % trail_len)
	for e: Dictionary in s.enemies:
		if int(e.kind) == 24: e.hp = 0.0
	var xp_before: int = s.next_xp
	s.tick(0.02, Vector2.ZERO, s.player, false)
	var shower := 0.0
	for gem: Dictionary in s.gems: shower += float(gem.value)
	check(s.chests.is_empty() and shower >= float(xp_before) * 1.1, "it showers experience instead of a chest (%d of %d)" % [int(shower), xp_before])
	# --- Defence-ship damage: weaker when hurt is stronger, and hits scaled by the target's health.
	s = fresh(); s.max_hp = 100.0; s.hp = 100.0; s.stats["crisis_atk"] = 50.0
	plain_attack = s.base_damage * (1 + s.stat("damage"))
	check(is_equal_approx(s.attack_damage(), plain_attack), "위기의 힘: nothing at full health")
	s.hp = 40.0
	check(is_equal_approx(s.attack_damage(), plain_attack * (1.0 + 0.5 * 0.6 / 0.7)), "위기의 힘: +50% x the missing part, full at 30% health")
	s = fresh(); s.max_hp = 100.0; s.hp = 50.0; s.stats["crisis_rate"] = 60.0
	check(is_equal_approx(Synergy.crisis_rate(s), 1.0 + 0.6 * 0.5 / 0.7), "위기의 속도: +60% x the missing part, full at 30% health")
	s.fire_timer = 0.0
	s = fresh(); s.max_hp = 100.0; s.hp = 10.0; s.stats["crisis_rate"] = 100.0
	s.hp = 10.0
	target(s, Vector2(900, 400))
	s.tick(0.02, Vector2.ZERO, Vector2(900, 400), true)
	check(s.fire_timer < 0.3, "a hurt ship's fire interval is shorter (%.3f)" % s.fire_timer)
	s = fresh(); s.stats["target_hp"] = 2.0
	foe = target(s, Vector2(900, 400))
	foe.hp = 500.0; foe.max_hp = 500.0
	before = foe.hp
	Effects.impact(s, {"damage": 10.0, "hit": {}}, foe)
	check(is_equal_approx(before - foe.hp, 10.0 + 10.0), "체력 비례 타격: +2% of the target's current health")
	foe.hp = 1000000.0
	before = foe.hp
	Effects.impact(s, {"damage": 10.0, "hit": {}}, foe)
	check(before - foe.hp <= 10.0 + s.attack_damage() * 25.0 + 0.01, "the extra is capped at 25 shots on ordinary enemies")
	s = fresh(); s.stats["big_hunter"] = 20.0
	var small := target(s, Vector2(900, 400)); small.max_hp = 30.0; small.hp = 30.0
	var large := target(s, Vector2(900, 300)); large.max_hp = 900.0; large.hp = 900.0
	Effects.impact(s, {"damage": 10.0, "hit": {}}, small)
	Effects.impact(s, {"damage": 10.0, "hit": {}}, large)
	check(is_equal_approx(30.0 - small.hp, 10.0 * (1.0 + 0.2 * 0.1)) and is_equal_approx(900.0 - large.hp, 10.0 * (1.0 + 0.2 * 3.0)), "거물 사냥: more against a big target (x3 at 300 max health and up)")
	s = fresh()
	check(CardLines.line_by_id("target_hp").is_empty() and CardLines.line_by_id("hurt_invuln").is_empty(), "분쇄탄 and 충격 흡수 are gone (2026-10-29)")
	for id: String in ["crisis_atk", "crisis_rate", "big_hunter"]:
		check(CardLines.available(CardLines.line_by_id(id), s.stats, s.owned, 3), "%s is offered from the start (no source needed)" % id)
	check(CardLines.line_by_id("blood_price").is_empty(), "the exact duplicate 피의 대가 is no longer offered")
	check(String(CardLines.line_by_id("crisis_atk").text).contains("잃은 체력") and String(CardLines.line_by_id("focus_rate").text).contains("최대 5중첩"), "conditional descriptions name their condition (the exact ramp is in the underline since 2026-10-29)")
	var crisis_attack := CardLines.make_card(CardLines.line_by_id("crisis_atk"), 2, 0.0)
	var crisis_speed := CardLines.make_card(CardLines.line_by_id("crisis_rate"), 2, 0.0)
	check(String(crisis_attack.note).contains("1%마다 공격력 +0.71%") and String(crisis_attack.note).contains("최대 +49.5%") and not String(crisis_attack.note).contains("현재") and not String(crisis_attack.note).contains("공격 속도"), "missing-health attack card shows this pick's attack gain only")
	check(String(crisis_speed.note).contains("1%마다 공격 속도 +0.64%") and String(crisis_speed.note).contains("최대 +45%") and not String(crisis_speed.note).contains("공격력"), "missing-health rate card shows this pick's rate gain only")
	var attack_tip := CardText.explain_on(s, "잃은 체력", crisis_attack)
	var speed_tip := CardText.explain_on(s, "잃은 체력", crisis_speed)
	check(attack_tip.contains("공격력 +0.71%") and attack_tip.contains("최대 +49.5%") and not attack_tip.contains("공격 속도"), "attack-card tooltip is card-specific rather than current combined stats")
	check(speed_tip.contains("공격 속도 +0.64%") and speed_tip.contains("최대 +45%") and not speed_tip.contains("공격력"), "rate-card tooltip is card-specific rather than current combined stats")
	check(CardLines.line_by_id("big_hunter").attr == "무속성" and CardLines.line_by_id("crisis_atk").attr == "체력", "the lines sit in neutral and in 체력")
	# --- Damage that grows with health and shield.
	s = fresh(); s.max_hp = 160.0; s.stats["shield"] = 45.0; s.stats["body_scale"] = 10.0
	plain_attack = s.base_damage * (1 + s.stat("damage"))
	# 2026-12-15 (user): 강철 환산 has NO 100% cap, with much smaller per-10 increments.
	check(is_equal_approx(s.attack_damage(), plain_attack * (1.0 + 0.10 * 20.5)), "강철 환산: uncapped scaling beyond +100% with max health plus shield")
	s.stats["body_scale"] = 1.2
	check(is_equal_approx(s.attack_damage(), plain_attack * (1.0 + 0.012 * 20.5)), "강철 환산: smaller per-10 values scale smoothly with health plus shield")
	s = fresh(); s.stats["shield"] = 75.0; s.stats["shield_scale"] = 10.0
	plain_attack = s.base_damage * (1 + s.stat("damage"))
	check(is_equal_approx(s.attack_damage(), plain_attack * 1.75), "보호막 환산: +10% per 10 of shield")
	s = fresh()
	check(CardLines.available(CardLines.line_by_id("body_scale"), s.stats, s.owned, 3) and CardLines.line_by_id("shield_scale").is_empty(), "강철 환산 is offered from the start; 방벽 환산 is gone (plan A, 2026-10-28)")
	# --- Attribute choice on the state.
	s = fresh()
	check(s.attribute == "무속성" and s.set_attribute("화염") and s.attribute == "화염" and not s.set_attribute("없음"), "attribute choice")
	check(is_equal_approx(s.attribute_odds()["화염"], 25.0), "state odds follow the choice")
	# --- The grey "현재" line counts the base the game already has (2026-10-24: 탄 감속 read 0% with cold zones slowing shots).
	s = fresh(); s.stats["freeze"] = 1.0
	var note: String = load("res://scripts/ui/card_text.gd").note(s, CardLines.make_card(CardLines.line_by_id("frost_bullet"), 0, 0.0))
	check(note.begins_with("현재 55%"), "탄 감속 starts from the zone's own slow (%s)" % note)
	s = fresh(); s.max_hp = 200.0
	s.cards.clear(); s.cards.append(CardLines.make_card(CardLines.line_by_id("hp_pct"), 0, 0.0))
	check(s.choose_card(0) and is_equal_approx(s.max_hp, 208.0), "최대 체력 +4% of 200 is 8, a real percentage")
	# --- P5-02: score-linked cards (combo_atk linear to 100, score_rate log-shaped to 300,000).
	var combo_line := CardLines.line_by_id("combo_atk")
	var score_line := CardLines.line_by_id("score_rate")
	check(not combo_line.is_empty() and String(combo_line.attr) == "무속성" and is_equal_approx(CardLines.limit_of(combo_line), 300.0), "combo_atk is a neutral line capped at 300%")
	check(not score_line.is_empty() and String(score_line.attr) == "무속성" and is_equal_approx(CardLines.limit_of(score_line), 200.0), "score_rate is a neutral line capped at 200%")
	s = fresh()
	check(CardLines.available(combo_line, s.stats, s.owned, 3) and CardLines.available(score_line, s.stats, s.owned, 3), "combo_atk and score_rate are offered from the start")
	s.stats["combo_atk"] = 60.0
	plain_attack = s.base_damage * (1.0 + s.stat("damage"))
	s.combo = 0
	check(is_equal_approx(s.attack_damage(), plain_attack), "연쇄 기세: nothing at 0 combo")
	s.combo = 50
	check(is_equal_approx(s.attack_damage(), plain_attack * 1.3), "연쇄 기세: half bonus at 50 combo")
	s.combo = 100
	check(is_equal_approx(s.attack_damage(), plain_attack * 1.6), "연쇄 기세: full bonus at 100 combo")
	s.combo = 250
	check(is_equal_approx(s.attack_damage(), plain_attack * 1.6), "연쇄 기세: capped at 100 combo")
	s = fresh(); s.stats["score_rate"] = 80.0
	var base_rate: float = s.rate_scale()
	check(is_equal_approx(Synergy.score_rate(s), 1.0), "점수 가속: 1.0 at 0 score")
	s.score = 22000
	var mid_part: float = Synergy.score_part(s)
	check(mid_part > 0.20 and mid_part < 0.45, "점수 가속: log curve gives meaningful early ramp at 22k (%.3f)" % mid_part)
	s.score = 145000
	var late_part: float = Synergy.score_part(s)
	check(late_part > mid_part and late_part < 0.90, "점수 가속: log curve rises toward 300k (%.3f)" % late_part)
	s.score = 300000
	check(is_equal_approx(Synergy.score_rate(s), 1.8) and is_equal_approx(s.rate_scale(), base_rate * 1.8), "점수 가속: full bonus at 300,000 score and wired into rate_scale")
	s.score = 900000
	check(is_equal_approx(Synergy.score_rate(s), 1.8), "점수 가속: capped at 300,000 score")
	var combo_card := CardLines.make_card(combo_line, 2, 0.0)
	var score_card := CardLines.make_card(score_line, 2, 0.0)
	check(String(combo_card.note).contains("콤보 1마다 공격력 +0.34%") and String(combo_card.note).contains("콤보 100에서 최대 +34%"), "combo_atk note shows per-combo and max gain")
	check(String(score_card.note).contains("300000점에서 최대 +22%"), "score_rate note shows 300000 max gain")
	var combo_tip := CardText.explain_on(s, "콤보", combo_card)
	var score_tip := CardText.explain_on(s, "점수", score_card)
	check(combo_tip.contains("공격력 +0.34%") and combo_tip.contains("콤보 100"), "combo_atk hover tooltip is card-specific")
	check(score_tip.contains("300000점") and score_tip.contains("+22%"), "score_rate hover tooltip is card-specific")
	var CardValue: GDScript = load("res://scripts/core/card_value.gd")
	var vs := fresh(); vs.combo = 50; vs.score = 150000
	var combo_eval: Dictionary = CardValue.evaluate(vs, combo_card)
	var score_eval: Dictionary = CardValue.evaluate(vs, score_card)
	check(float(combo_eval.score) > 0.0, "CardValue scores combo_atk above zero when combo > 0")
	check(float(score_eval.score) > 0.0, "CardValue scores score_rate above zero when score > 0")
	# --- Ship-exclusive attributes: 중력 (그래비톤/슈퍼노바) & 어둠·빛 (이클립스 전용)
	var go := CardLines.odds("중력")
	var do_odds := CardLines.odds("어둠·빛")
	var g_sum := 0.0; var d_sum := 0.0
	for grp: String in CardLines.GROUPS:
		g_sum += float(go[grp]); d_sum += float(do_odds[grp])
	check(is_equal_approx(go["중력"], 25.0) and is_equal_approx(go["어둠"], 0.0) and is_equal_approx(go["빛"], 0.0) and is_equal_approx(g_sum, 100.0), "중력 chosen: 25%, 어둠/빛 0%, total 100%")
	check(is_equal_approx(do_odds["어둠"], 15.0) and is_equal_approx(do_odds["빛"], 15.0) and is_equal_approx(do_odds["중력"], 0.0) and is_equal_approx(d_sum, 100.0), "어둠·빛 chosen: 어둠 15%, 빛 15%, 중력 0%, total 100%")
	var se := fresh(); se.apply_ship("eclipse")
	check(se.attribute == "어둠·빛" and se.stat("incendiary") == 0.0 and Synergy.active(se.stats, "어둠") and Synergy.active(se.stats, "빛") and not Synergy.active(se.stats, "중력"), "이클립스: 전용 어둠·빛 속성 + 기본 화염 제거")
	var sg := fresh(); sg.apply_ship("graviton")
	var sn := fresh(); sn.apply_ship("nova_core")
	var so_orion := fresh(); so_orion.apply_ship("orion")
	check(sg.attribute == "중력" and sn.attribute == "중력" and Synergy.active(sg.stats, "중력") and Synergy.active(sn.stats, "중력") and not Synergy.active(sg.stats, "어둠") and not Synergy.active(sg.stats, "빛") and not Synergy.active(so_orion.stats, "어둠") and not Synergy.active(so_orion.stats, "빛"), "그래비톤·슈퍼노바: 중력 활성 / 이클립스 외 기체는 어둠·빛 완전 차단")
	print("CARD_LINES checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
