extends SceneTree
## Godot side of tests/compare_arcade_boss_rewards.py. Keys and value layouts mirror that script.
const State = preload("res://scripts/core/run_state.gd")
const Rules = preload("res://scripts/core/card_rules.gd")
const SPECIAL_IDS := ["special_reroll", "special_score", "special_wish", "special_combo"]
func _initialize() -> void: call_deferred("snapshot")

func quiet() -> RefCounted:
	var s := State.new(); s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.spawning = false; s.treasure_next = INF
	return s

func special(s: RefCounted, id: String) -> Dictionary:
	for card: Dictionary in s.special_pool:
		if String(card.id) == id: return card
	return {}

func by_tier(s: RefCounted, tier: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card: Dictionary in s.pool:
		if int(card.tier) == tier: result.append(card)
	return result

func ids(cards: Array) -> Array:
	var result: Array = []
	for card: Dictionary in cards: result.append(String(card.id))
	result.sort()
	return result

# Arcade apply_special(card) called directly: one pick on a draw holding that card.
func pick(s: RefCounted, id: String) -> void:
	if not s.special_draw:
		if s.special_picks >= State.SPECIAL_PICKS: return
		s.cards.clear(); s.cards.append(special(s,id)); s.chest_choices = true; s.special_draw = true
	s.apply_special(0)

func special_state(s: RefCounted) -> Array:
	var owned: Array = []
	var keys: Array = s.owned.keys(); keys.sort()
	for key: String in keys: owned.append([key,int(s.owned[key])])
	var stats: Array = []
	for id: String in SPECIAL_IDS: stats.append(s.stat(id))
	return [s.card_rerolls,s.wish_tokens,s.combo_guards,s.special_picks,owned,stats]

func draw_state(s: RefCounted) -> Array:
	return [s.chest_choices,s.special_draw,s.special_picks,s.chest_selected,s.cards.size(),ids(s.cards)]

func hurt_case(combo: int, guards: int, shield: float, hp: float, revive: int) -> Array:
	var s := quiet()
	s.combo = combo; s.combo_guards = guards
	s.shield = shield; s.hp = hp; s.max_hp = 100; s.invincible = 0; s.stats.revive = revive
	s.hurt(5)
	return [s.combo,s.combo_guards,s.hp,s.shield,s.dying or s.over]

func wish_case(level: int, stage: int, tokens: int, cap_tiers: Array = [], keep: Array = []) -> Array:
	var s := quiet()
	s.level = level; s.stats.special_wish = stage; s.wish_tokens = tokens
	for card: Dictionary in s.pool:
		if int(card.tier) in cap_tiers: s.owned[card.id] = int(card.cap)
	if not keep.is_empty():
		var left := by_tier(s,int(keep[0]))
		for i in range(int(keep[1]),left.size()): s.owned[left[i].id] = int(left[i].cap)
	s.xp = s.next_xp
	s._check_level()
	var tiers: Array = []
	if tokens > 0 and s.wish_tokens < tokens:
		for card: Dictionary in s.cards:
			if not tiers.has(int(card.tier)): tiers.append(int(card.tier))
		tiers.sort()
	return [s.cards.size(),tiers,s.wish_tokens,s.level]

func reroll_case(chest: bool, special_draw: bool, rerolls: int, index: int, tier: int = 3, exhaust: bool = false) -> Array:
	var s := quiet(); s.level = 10
	var trio := by_tier(s,tier).slice(0,3)
	s.cards.assign(trio); s.chest_choices = chest; s.special_draw = special_draw; s.card_rerolls = rerolls
	if exhaust:
		for card: Dictionary in by_tier(s,tier):
			if not trio.has(card): s.owned[card.id] = int(card.cap)
	var ok: bool = s.reroll_card(index)
	var changed: Array = []
	for i in 3:
		if String(s.cards[i].id) != String(trio[i].id): changed.append(i)
	var same_tier: Variant = null
	var is_new: Variant = null
	if ok:
		var fresh_card: Dictionary = s.cards[index]
		if chest: same_tier = int(fresh_card.tier) == tier
		is_new = not trio.has(fresh_card)
	return [ok,s.card_rerolls,changed,same_tier,is_new,s.cards.size()]

func snapshot() -> void:
	var result := {}
	for score in [0,1,2,3,5,7,100,101,333,12345,999999]:
		var s := quiet(); s.score = score
		var trail: Array = []
		for attempt in 4:
			pick(s,"special_score"); trail.append(s.score)
		result["score_%d" % score] = trail
	for id: String in SPECIAL_IDS:
		var s := quiet()
		var trail: Array = []
		for attempt in 4:
			pick(s,id); trail.append(special_state(s))
		result["stages_"+id] = trail
	var cases := {"none":0,"one":1,"two":2,"three":3,"all":4}
	for name: String in cases:
		var s := quiet()
		for i in int(cases[name]): s.owned[SPECIAL_IDS[i]] = 3
		var picks: Array[Dictionary] = Rules.special_choices(s.special_pool,s.owned,s.rng)
		var opened: bool = s.open_chest(7)
		result["choices_"+name] = [picks.size(),ids(picks) if int(cases[name]) > 0 else [],opened,s.chest_choices,s.special_draw,
			s.chest_tier if opened else -1,s.chest_reveal_timer if opened else 0.0,s.chests_opened,s.cards.size()]
	var single := quiet()
	for i in 3: single.owned[SPECIAL_IDS[i]] = 3
	single.open_chest(7)
	var single_trail: Array = [draw_state(single)]
	for attempt in 4:
		if not single.cards.is_empty(): single.select_chest_card(0)
		single_trail.append(draw_state(single)+[single.combo_guards])
	result.three_picks_single = single_trail
	var swap := quiet()
	swap.owned = {"special_reroll":3,"special_score":3,"special_wish":2,"special_combo":1}
	swap.open_chest(7)
	var swap_trail: Array = [draw_state(swap)]
	for i in swap.cards.size():
		if String(swap.cards[i].id) == "special_wish":
			swap.select_chest_card(i)
			break
	swap_trail.append(draw_state(swap)+[swap.wish_tokens])
	swap.select_chest_card(0); swap_trail.append(draw_state(swap)+[swap.combo_guards])
	swap.select_chest_card(0); swap_trail.append(draw_state(swap)+[swap.combo_guards])
	result.three_picks_replacement = swap_trail
	result.guard_hp_hit = hurt_case(7,1,0,100,0)
	result.guard_two_hits = hurt_case(7,2,0,100,0)
	result.guard_none = hurt_case(7,0,0,100,0)
	result.guard_no_combo = hurt_case(0,1,0,100,0)
	result.guard_shield_blocks = hurt_case(7,1,25,100,0)
	result.guard_lethal = hurt_case(7,1,0,3,0)
	result.guard_lethal_revive = hurt_case(7,1,0,3,1)
	result.wish_stage1 = wish_case(10,1,1)
	result.wish_stage2 = wish_case(10,2,1)
	result.wish_stage3 = wish_case(10,3,1)
	result.wish_stage3_before_divine = wish_case(5,3,1)
	result.wish_two_tokens = wish_case(10,2,2)
	result.wish_no_pool_keeps_token = wish_case(10,1,1,[4])
	result.wish_falls_to_lower_tier = wish_case(10,3,1,[6,5])
	result.wish_fewer_than_three = wish_case(10,3,1,[],[6,2])
	result.wish_no_token = wish_case(10,3,0)
	result.reroll_level = reroll_case(false,false,1,1)
	result.reroll_chest_same_tier = reroll_case(true,false,2,0)
	result.reroll_no_charge = reroll_case(false,false,0,0)
	result.reroll_bad_index = reroll_case(false,false,1,5)
	result.reroll_negative_index = reroll_case(false,false,1,-1)
	result.reroll_special_draw = reroll_case(true,true,1,0)
	result.reroll_chest_empty_pool = reroll_case(true,false,1,0,6,true)
	# P4-02 additions; layouts mirror sections 7b, 1b and 6b of the Python script.
	for case: Array in [["reroll_selected_card",1],["reroll_unselected_card_during_reveal",0]]:
		var s := quiet(); s.level = 10; s.card_rerolls = 2
		var trio := by_tier(s,3).slice(0,3)
		s.cards.assign(trio); s.chest_choices = true; s.chest_tier = 3
		s.select_chest_card(1); s.chest_reveal_timer = 0.9
		var index := int(case[1])
		var ok: bool = s.reroll_card(index)
		var changed: Array = []
		for i in 3:
			if String(s.cards[i].id) != String(trio[i].id): changed.append(i)
		result[String(case[0])] = [ok,s.card_rerolls,changed,int(s.cards[index].tier),s.chest_selected,s.chest_reveal_timer,s.confirm_chest_card()]
	var sweep_values: Array = range(0,1201)
	sweep_values.append_array([2147483647,1000000001,1000000000001,1000000000000001,1000000000000003])
	var sweeper := quiet()
	var sweep: Array = []
	for value: int in sweep_values:
		sweeper.score = value; sweeper.owned.erase("special_score")
		sweeper.cards.clear(); sweeper.cards.append(special(sweeper,"special_score"))
		sweeper.chest_choices = true; sweeper.special_draw = true; sweeper.special_picks = 0
		sweeper.apply_special(0); sweep.append(sweeper.score)
	result.score_sweep = sweep
	var keeper := quiet()
	keeper.level = 10; keeper.stats.special_wish = 1; keeper.wish_tokens = 1
	for card: Dictionary in by_tier(keeper,4): keeper.owned[card.id] = int(card.cap)
	keeper.xp = keeper.next_xp; keeper._check_level()
	var kept: Array = [keeper.cards.size(),keeper.wish_tokens,keeper.level]
	keeper.owned.erase(by_tier(keeper,4)[0].id)
	keeper._close_draw(); keeper.xp = keeper.next_xp; keeper._check_level()
	var kept_tiers: Array = []
	for card: Dictionary in keeper.cards:
		if not kept_tiers.has(int(card.tier)): kept_tiers.append(int(card.tier))
	kept_tiers.sort()
	result.wish_token_persists = kept+[keeper.cards.size(),kept_tiers,keeper.wish_tokens,keeper.level]
	for kind in [13,14]:
		var s := quiet()
		s.elapsed = 320; s.player = Vector2(900,320)
		s.hp = 1000000; s.max_hp = s.hp; s.shield = 0; s.invincible = 100
		var e: Dictionary = s.BossFlow.begin(s,kind)
		e.pos = Vector2(300,320); e.speed = 0; e.velocity = Vector2.ZERO
		e.screen_time = 3; e.age = 2.7; e.attack = 100
		e.special_timer = INF; e.summon_timer = INF; e.mid_barrage_timer = INF
		e.hp = 1
		s.fire_bullet(e.pos,Vector2.RIGHT,10)
		s.tick(0,Vector2.ZERO,s.player,false)
		var dropped: Array = [s.chests.size(),int(s.chests[0].tier),s.chests[0].pos.x,720-s.chests[0].pos.y,not s.cards.is_empty()]
		s.gems.clear()
		s.player = s.chests[0].pos
		s.tick(0,Vector2.ZERO,s.player,false)
		result["boss_chest_%d" % kind] = dropped+[s.chests.size(),s.chest_choices,s.special_draw,s.cards.size(),s.chests_opened]
	for card: Dictionary in quiet().special_pool:
		var texts: Array = []
		for stage in 4: texts.append(Rules.special_stage_text(card,stage))
		result["text_"+String(card.id)] = texts
	print("BOSS_REWARDS_SNAPSHOT:"+JSON.stringify(result))
	quit()
