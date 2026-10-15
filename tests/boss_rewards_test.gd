extends SceneTree
## P4-01: tier-7 boss chests and the four special cards. Source values are compared
## in compare_arcade_boss_rewards.py; this suite covers flow and edge cases.
const State = preload("res://scripts/core/run_state.gd")
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Rules = preload("res://scripts/core/card_rules.gd")
const Progression = preload("res://scripts/core/progression_flow.gd")
const SPECIAL_IDS := ["special_reroll", "special_score", "special_wish", "special_combo"]
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)

func fresh(time: float = 320) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,12102026)
	s.elapsed = time; s.spawning = false; s.treasure_next = INF; s.player = Vector2(1000,600)
	s.hp = 1000000; s.max_hp = s.hp
	return s

func tick(s: RefCounted, dt: float = 0) -> void:
	s.tick(dt,Vector2.ZERO,s.player,false)

func boss(s: RefCounted, kind: int, at: Vector2) -> Dictionary:
	var e: Dictionary = Boss.begin(s,kind)
	e.pos = at; e.speed = 0; e.velocity = Vector2.ZERO; e.attack = 100
	e.special_timer = INF; e.summon_timer = INF; e.mid_barrage_timer = INF
	s.boss_intro = 0
	return e

func kill(s: RefCounted, e: Dictionary) -> void:
	Effects.damage(s,e,e.hp+1)
	tick(s)

func stages(s: RefCounted) -> int:
	var total := 0
	for id: String in SPECIAL_IDS: total += int(s.owned.get(id,0))
	return total

func unclaimed(s: RefCounted) -> int:
	var count := 0
	for reward: Dictionary in s.pending_special_rewards:
		if not reward.claimed: count += 1
	return count

func stand_on_chest(s: RefCounted, index: int = 0) -> void:
	s.gems.clear()
	s.player = s.chests[index].pos
	tick(s)

func verify() -> void:
	# --- Boss kill drops exactly one claimable tier-7 chest.
	var s := fresh()
	var e := boss(s,13,Vector2(300,320))
	kill(s,e)
	check(s.chests.size() == 1 and int(s.chests[0].tier) == 7 and s.chests[0].pos == Vector2(300,320),"mid boss drops a tier-7 chest at its position")
	check(s.chests[0].source == "mid_boss" and s.pending_special_rewards.size() == 1 and unclaimed(s) == 1,"reward recorded as unclaimed")
	check(s.cards.is_empty() and not s.special_draw,"chest does not open at a distance")
	Boss.defeated(s,e); tick(s)
	check(s.chests.size() == 1 and s.pending_special_rewards.size() == 1,"repeated defeat hook cannot duplicate the chest")
	var before_time: float = s.elapsed
	tick(s,0.5)
	check(s.elapsed == before_time+0.5 and s.chests.size() == 1,"unopened chest waits on the ground while combat continues")

	# --- Contact opens a special draw: three immediate picks, no confirm flow.
	var requests := [0]
	s.cards_requested.connect(func() -> void: requests[0] += 1)
	stand_on_chest(s)
	check(s.special_draw and s.chest_choices and s.chest_tier == 7 and s.cards.size() == 3,"contact opens a three-card special draw")
	check(s.chests.is_empty() and unclaimed(s) == 0 and s.pending_special_rewards.size() == 1 and requests[0] == 1,"chest consumed once and record marked claimed")
	var unique := {}
	for card: Dictionary in s.cards: unique[card.id] = int(card.tier)
	check(unique.size() == 3 and unique.values() == [7,7,7],"special draw offers three distinct tier-7 cards")
	check(not Progression.chest_ready(s) and not s.confirm_chest_card(),"ordinary reveal/confirm flow does not apply to a special draw")
	var frozen: float = s.elapsed
	tick(s,1.0); s.advance_frame(1.0,Vector2.ZERO,s.player,false)
	check(s.elapsed == frozen and s.chest_reveal_timer == 2.0,"special draw pauses combat and has no reveal timer")
	check(not s.apply_special(3) and not s.apply_special(-1) and stages(s) == 0,"invalid special index is ignored")
	check(s.select_chest_card(0) and s.special_picks == 1 and s.special_draw and s.chest_selected == -1,"first pick applies immediately and keeps the draw open")
	check(s.choose_card(1) and s.special_picks == 2 and s.special_draw,"bot compatibility path also picks")
	check(s.apply_special(2) and s.special_picks == 3 and not s.special_draw and s.cards.is_empty() and not s.chest_choices,"third pick closes the draw")
	check(stages(s) == 3,"exactly three stages granted by one chest")
	check(not s.apply_special(0) and not s.select_chest_card(0) and not s.choose_card(0) and stages(s) == 3,"extra input after closing grants nothing")
	tick(s,0.25)
	check(s.elapsed == frozen+0.25,"combat resumes after the draw")

	# --- Same card can be taken three times in one chest; capped card is replaced.
	s = fresh()
	s.chests.append({"pos":s.player,"tier":7,"source":"treasure"})
	tick(s)
	var chosen := String(s.cards[0].id)
	check(s.apply_special(0) and String(s.cards[0].id) == chosen and s.apply_special(0) and String(s.cards[0].id) == chosen,"a card stays offered until capped")
	check(s.apply_special(0) and int(s.owned[chosen]) == 3 and not s.special_draw,"three stages of one card from a single chest")
	s.chests.append({"pos":s.player,"tier":7,"source":"treasure"})
	tick(s)
	var offered := {}
	for card: Dictionary in s.cards: offered[card.id] = true
	check(s.special_draw and not offered.has(chosen) and s.cards.size() == 3,"capped card is never offered again")

	# --- Four chests exhaust all twelve stages; a fifth stays on the ground.
	s = fresh()
	for chest in 4:
		s.chests.append({"pos":s.player,"tier":7,"source":"treasure"})
		tick(s)
		var guard := 0
		while s.special_draw and guard < 10:
			guard += 1
			var picked := false
			for i in s.cards.size():
				if s.apply_special(i):
					picked = true
					break
			if not picked: break
		check(not s.special_draw and s.cards.is_empty() and stages(s) == 3*(chest+1),"chest %d grants three stages and closes" % (chest+1))
	check(s.card_rerolls == 3 and s.wish_tokens == 3 and s.combo_guards == 3 and s.stat("special_score") == 1.5,"all four cards reach stage three")
	check(Rules.special_choices(s.special_pool,s.owned,s.rng).is_empty(),"no special card left after twelve stages")
	s.chests.append({"pos":s.player,"tier":7,"source":"final_boss","reward":{"claimed":false}})
	var opened_before: int = s.chests_opened
	before_time = s.elapsed
	tick(s,0.1)
	check(s.chests.size() == 1 and s.cards.is_empty() and not s.chests[0].reward.claimed and s.chests_opened == opened_before,"fifth chest stays unopened and unclaimed")
	check(s.elapsed == before_time+0.1,"an unopenable chest never blocks combat")

	# --- Two boss rewards in one run are independent.
	s = fresh()
	e = boss(s,13,Vector2(300,320)); kill(s,e)
	s.elapsed = s.final_due
	e = boss(s,14,Vector2(700,200))
	check(not e.is_empty() and int(e.kind) == 14 and s.chests.size() == 1,"final boss entrance keeps the unopened mid chest")
	kill(s,e)
	check(s.chests.size() == 2 and s.pending_special_rewards.size() == 2 and unclaimed(s) == 2,"each boss leaves its own chest")
	check(s.chests[0].source == "mid_boss" and s.chests[1].source == "final_boss","chest sources follow the boss kind")
	stand_on_chest(s,1)
	check(s.special_draw and s.chests.size() == 1 and unclaimed(s) == 1 and s.pending_special_rewards[1].claimed and not s.pending_special_rewards[0].claimed,"opening one chest claims only that reward")
	for pick in 3: s.apply_special(0)
	stand_on_chest(s,0)
	check(s.special_draw and s.chests.is_empty() and unclaimed(s) == 0,"second chest opens afterwards")
	for pick in 3: s.apply_special(0)
	check(stages(s) == 6 and not s.special_draw and s.chests_opened == 2,"two chests grant six stages in total")

	# --- Queued level-up and chest in the same tick: neither is lost.
	s = fresh()
	s.chests.append({"pos":s.player,"tier":7,"source":"mid_boss","reward":{"claimed":false}})
	s.xp = s.next_xp
	var level_before: int = s.level
	tick(s)
	check(s.special_draw and s.level == level_before and s.xp >= s.next_xp,"chest opens first and the level-up stays queued")
	s.apply_special(0); s.apply_special(0)
	check(s.special_draw and s.level == level_before,"level-up cannot interrupt a special draw")
	s.apply_special(0)
	check(not s.special_draw and not s.chest_choices and s.level == level_before+1 and s.cards.size() == 3 and stages(s) == 3,"queued level-up draw follows the third pick")
	check(s.choose_card(0) and s.cards.is_empty(),"level-up card is then chosen normally")
	s = fresh()
	s.xp = s.next_xp
	s._check_level()
	s.chests.append({"pos":s.player,"tier":7,"source":"mid_boss","reward":{"claimed":false}})
	tick(s)
	check(not s.special_draw and s.chests.size() == 1 and s.cards.size() == 3,"chest waits while a level-up modal is open")
	s.choose_card(0); tick(s)
	check(s.special_draw and s.chests.is_empty(),"chest opens on the next tick after the level-up choice")

	# --- Terminal cases.
	s = fresh()
	var finished := [0]
	s.finished.connect(func() -> void: finished[0] += 1)
	s.chests.append({"pos":s.player,"tier":7,"source":"mid_boss","reward":{"claimed":false}})
	tick(s); s.apply_special(0)
	var held := stages(s)
	s.finish()
	check(s.over and s.cards.is_empty() and not s.special_draw and not s.chest_choices and finished[0] == 1,"give-up during a special draw closes it once")
	check(not s.apply_special(0) and not s.choose_card(0) and not s.reroll_card(0) and stages(s) == held,"no pick after the run ended")
	check(not s.open_chest(7) and not s.open_chest(0),"no chest opens after the run ended")
	s = fresh(); s.hp = 1; s.max_hp = 100; s.shield = 0; s.stats.shield = 0; s.player = Vector2(900,320)
	e = boss(s,14,Vector2(300,320)); e.hp = 1; e.phase = 3 # Final phase: no transition clears the hostile shot.
	s.invincible = 0 # Boss entrance grants grace time; this case needs a lethal hit.
	s.fire_bullet(e.pos,Vector2.RIGHT,10)
	s.hostile.append({"pos":s.player,"velocity":Vector2.ZERO,"age":0.0,"radius":5.0,"damage":100.0,"source":14})
	tick(s)
	check(s.dying and not s.over and s.pending_special_rewards.size() == 1 and unclaimed(s) == 1 and s.chests.size() == 1 and s.cards.is_empty(),"same-tick deaths record the reward")
	s.gems.clear(); s.player = s.chests[0].pos; tick(s,0.1)
	check(s.chests.size() == 1 and s.cards.is_empty() and not s.special_draw and not s.open_chest(7),"a chest touched during the death sequence does not open")
	for frame in 20: s.advance_frame(0.25,Vector2.ZERO,s.player,false)
	check(s.over and unclaimed(s) == 1 and s.chests.size() == 1 and s.cards.is_empty(),"the run ends with the reward recorded and unopened")
	s = fresh(); s.hp = 3; s.max_hp = 100; s.shield = 0; s.stats.shield = 0; s.stats.revive = 1
	s.combo = 9; s.combo_guards = 1
	s.chests.append({"pos":Vector2(200,200),"tier":7,"source":"mid_boss","reward":{"claimed":false}})
	s.hurt(50)
	check(not s.over and s.hp == 100 and s.combo == 9 and s.combo_guards == 0 and s.chests.size() == 1,"revive keeps the run, the guarded combo and the chest")
	s.player = Vector2(200,200); tick(s)
	check(s.special_draw,"chest can still be opened after a revive")
	var restarted := fresh()
	check(restarted.card_rerolls == 0 and restarted.wish_tokens == 0 and restarted.combo_guards == 0 and restarted.chests.is_empty() and not restarted.special_draw and restarted.owned.is_empty(),"a new run inherits no special state")

	# --- special_score: current score only, not a lasting multiplier.
	s = fresh(0); s.score = 1001
	s.cards.assign([s.special_pool[1]]); s.special_draw = true; s.chest_choices = true
	check(String(s.special_pool[1].id) == "special_score" and s.apply_special(0) and s.score == 1502,"score x1.5 rounds half to even like the source")
	var target: Dictionary = s.spawn_enemy(Vector2(100,100),0)
	var base: int = int(s.meteors[0].score)
	s._record_defeat(target)
	check(s.score == 1502+base,"later kills score normally after special_score")
	check(State.round_half_even(3,2) == 2 and State.round_half_even(5,2) == 2 and State.round_half_even(7,2) == 4 and State.round_half_even(9,2) == 4 and State.round_half_even(6,2) == 3 and State.round_half_even(0,2) == 0,"half-even rounding table")

	# --- special_combo: only an HP hit with a live combo spends a guard.
	s = fresh(); s.hp = 100; s.max_hp = 100; s.shield = 0; s.stats.shield = 0; s.combo = 5; s.combo_guards = 1
	s.phase_charges = 1
	s.hurt(10)
	check(s.combo == 5 and s.combo_guards == 1 and s.hp == 100,"phase block spends no combo guard")
	s.invincible = 0; s.shield = 30; s.stats.shield = 30
	s.hurt(10)
	check(s.combo == 5 and s.combo_guards == 1 and s.hp == 100,"shield block spends no combo guard")
	s.invincible = 0; s.shield = 0
	s.hurt(10)
	check(s.combo == 5 and s.combo_guards == 0 and s.hp == 90,"HP hit spends the guard and keeps the combo")
	s.invincible = 0
	s.hurt(10)
	check(s.combo == 0 and s.combo_guards == 0,"next HP hit breaks the combo")
	s.invincible = 0; s.combo = 0; s.combo_guards = 2
	s.hurt(10)
	check(s.combo_guards == 2,"no guard is spent without a combo")
	s.combo = 4; s.combo_timer = 0.1
	tick(s,0.2)
	check(s.combo == 0 and s.combo_guards == 2,"combo timeout is not a protected hit")

	# --- special_wish on the next level-up draw.
	s = fresh(0); s.level = 9; s.stats.special_wish = 1; s.wish_tokens = 1
	s.xp = s.next_xp; s._check_level()
	var tiers := {}
	for card: Dictionary in s.cards: tiers[int(card.tier)] = true
	check(s.level == 10 and s.luck_roulette and tiers.keys() == [4] and s.cards.size() == 3 and s.wish_tokens == 0,"wish also replaces a luck-roulette draw")
	unique.clear()
	for card: Dictionary in s.cards: unique[card.id] = true
	check(unique.size() == 3,"wish cards are distinct")
	check(s.choose_card(0) and s.cards.is_empty(),"wish card is applied like any level-up card")
	s.xp = s.next_xp; s._check_level()
	tiers.clear()
	for card: Dictionary in s.cards: tiers[int(card.tier)] = true
	check(s.wish_tokens == 0 and s.cards.size() == 3,"following draw is ordinary once the token is spent")
	s = fresh(0); s.level = 12; s.stats.special_wish = 3; s.wish_tokens = 1
	s.chests.append({"pos":s.player,"tier":2,"source":"treasure"})
	tick(s)
	check(s.chest_choices and not s.special_draw and s.wish_tokens == 1 and int(s.cards[0].tier) == 2,"wish is not spent on a chest draw")

	# --- special_reroll.
	s = fresh(0); s.level = 12; s.card_rerolls = 2
	s.xp = s.next_xp; s._check_level()
	var old_cards: Array = s.cards.duplicate()
	var events: Array[String] = []
	s.event.connect(func(kind: String) -> void: events.append(kind))
	check(s.reroll_card(1) and s.card_rerolls == 1 and s.cards.size() == 3,"reroll replaces one level-up card")
	check(s.cards[0] == old_cards[0] and s.cards[2] == old_cards[2] and not old_cards.has(s.cards[1]) and events == ["upgrade"],"only the chosen slot changes and the new card is not a duplicate")
	check(not s.reroll_card(3) and not s.reroll_card(-1) and s.card_rerolls == 1,"invalid index keeps the charge")
	check(s.reroll_card(0) and s.card_rerolls == 0 and not s.reroll_card(0),"charges run out")
	check(s.choose_card(0),"rerolled draw is still selectable")
	s = fresh(0); s.level = 12; s.card_rerolls = 3
	s.chests.append({"pos":s.player,"tier":3,"source":"treasure"})
	tick(s)
	old_cards = s.cards.duplicate()
	check(s.reroll_card(2) and int(s.cards[2].tier) == 3 and not old_cards.has(s.cards[2]) and s.card_rerolls == 2,"chest reroll stays in the chest tier")
	check(s.select_chest_card(2) and s.chest_selected == 2,"rerolled chest card can be selected")
	s.chest_reveal_timer = Progression.CHEST_CONFIRM_TIME
	var rerolled_id := String(s.cards[2].id)
	check(s.confirm_chest_card() and int(s.owned.get(rerolled_id,0)) == 1,"rerolled chest card is the one granted")
	s.chests.append({"pos":s.player,"tier":7,"source":"treasure"})
	tick(s)
	old_cards = s.cards.duplicate()
	check(s.special_draw and not s.reroll_card(0) and s.card_rerolls == 2 and s.cards == old_cards,"no reroll inside a special draw")

	# --- Treasure chests: fixed 1% special roll before the normal weights.
	s = fresh(0)
	var specials := 0
	var in_range := true
	for roll in 40000:
		var tier: int = s.roll_chest_tier()
		in_range = in_range and tier >= 0 and tier <= 7
		if tier == 7: specials += 1
	check(in_range and specials >= 300 and specials <= 500,"treasure special rate is about 1%% (got %d / 40000)" % specials)
	check(s.chest_weights().size() == 7,"normal chest weights still cover tiers 0-6 only")
	check(not Rules.available(s.pool,s.owned,99).any(func(card: Dictionary) -> bool: return int(card.tier) >= 7),"special cards never enter the ordinary pool")
	check(s.special_pool.size() == 4 and s.pool.size() == 126,"catalog split: 126 ordinary and 4 special cards")

	# --- P4-02 review additions (state level).
	# Ordinary chest and level-up in the same tick: chest first, level-up after the confirm.
	s = fresh(0); s.level = 12
	s.chests.append({"pos":s.player,"tier":2,"source":"treasure"})
	s.xp = s.next_xp
	level_before = s.level
	tick(s)
	check(s.chest_choices and not s.special_draw and s.level == level_before and int(s.cards[0].tier) == 2,"ordinary chest opens first when a level-up falls in the same tick")
	s.select_chest_card(0); s.chest_reveal_timer = Progression.CHEST_CONFIRM_TIME
	var chest_card := String(s.cards[0].id)
	check(s.confirm_chest_card() and int(s.owned.get(chest_card,0)) == 1 and s.level == level_before+1 and not s.chest_choices and s.cards.size() == 3,"queued level-up draw follows the chest confirm")
	# Rerolling a chest card that is already selected (the source allows it).
	s = fresh(0); s.level = 12; s.card_rerolls = 2
	s.chests.append({"pos":s.player,"tier":3,"source":"treasure"})
	tick(s)
	s.select_chest_card(1); s.chest_reveal_timer = 0.9
	var selected_before := String(s.cards[1].id)
	check(s.reroll_card(1) and String(s.cards[1].id) != selected_before and int(s.cards[1].tier) == 3 and s.chest_selected == 1 and s.chest_reveal_timer == 0.9 and s.card_rerolls == 1,"selected chest card rerolls in tier without restarting the reveal")
	check(not s.confirm_chest_card(),"a reroll does not shorten the 1.55 s confirm wait")
	s.chest_reveal_timer = Progression.CHEST_CONFIRM_TIME
	selected_before = String(s.cards[1].id)
	check(s.confirm_chest_card() and int(s.owned.get(selected_before,0)) == 1 and s.owned.size() == 1,"only the rerolled selection is granted")
	# A kept wish token is spent by the first later level-up that has an eligible card.
	s = fresh(0); s.level = 9; s.stats.special_wish = 1; s.wish_tokens = 1
	var legendary: Array[Dictionary] = []
	for card: Dictionary in s.pool:
		if int(card.tier) == 4:
			legendary.append(card)
			s.owned[card.id] = int(card.cap)
	s.xp = s.next_xp; s._check_level()
	var has_legendary := false
	for card: Dictionary in s.cards: has_legendary = has_legendary or int(card.tier) == 4
	check(s.wish_tokens == 1 and s.cards.size() == 3 and not has_legendary,"stage-1 wish keeps its token when no legendary card is left")
	s._close_draw(); s.owned.erase(legendary[0].id)
	s.xp = s.next_xp; s._check_level()
	check(s.wish_tokens == 0 and s.cards.size() == 1 and String(s.cards[0].id) == String(legendary[0].id),"kept token is spent on the next draw with an eligible card, even a single one")
	# Run ends during an ordinary chest reveal: nothing is granted afterwards.
	s = fresh(0); s.level = 12
	s.chests.append({"pos":s.player,"tier":2,"source":"treasure"})
	tick(s); s.select_chest_card(0)
	s.finish()
	s.chest_reveal_timer = Progression.CHEST_CONFIRM_TIME
	check(s.over and s.cards.is_empty() and not s.chest_choices and s.chest_selected == -1 and not s.confirm_chest_card() and s.owned.is_empty(),"give-up during a chest reveal grants no card")
	# Fewer than three special cards left: the chest still gives exactly three picks.
	s = fresh(); s.owned["special_reroll"] = 3; s.owned["special_score"] = 3
	s.chests.append({"pos":s.player,"tier":7,"source":"treasure"})
	tick(s)
	check(s.special_draw and s.cards.size() == 2 and not s.apply_special(2) and s.special_picks == 0,"two-card special draw has no third slot")
	for pick in 3: s.apply_special(0)
	check(not s.special_draw and s.cards.is_empty() and stages(s) == 9,"two-card special draw still grants three stages")
	# A lethal hit ends the run; a guard is spent but cannot keep the combo.
	s = fresh(); s.hp = 3; s.max_hp = 100; s.shield = 0; s.stats.shield = 0; s.combo = 9; s.combo_guards = 2
	s.hurt(50)
	check(s.dying and not s.over and s.combo == 0 and s.combo_guards == 1,"lethal hit without revive clears the combo and spends one guard")

	# --- Run scene: modal, input lock, right-click reroll, HUD.
	var run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run); await process_frame
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	run.state.chests.append({"pos":run.state.player,"tier":7,"source":"mid_boss","reward":{"claimed":false}})
	run.state.pending_special_rewards.append(run.state.chests[0].reward)
	run._update_hud()
	check(run.effects_status.text.contains("스페셜 상자 1개"),"HUD announces an unclaimed special chest")
	tick(run.state); run._update_hud()
	check(run.modal_kind == "cards" and run.overlay.visible and run.special_buttons.size() == 3,"special chest opens the card modal")
	check(run.special_buttons.all(func(button: Button) -> bool: return button.disabled) and run.special_hint.text.contains("공개 중"),"picks are locked while the cards are revealed")
	run._select_card(0)
	check(run.state.special_picks == 0,"input before the reveal is ignored")
	run.special_card_age = 1.78; run._select_card(0)
	check(run.state.special_picks == 0,"reveal lock lasts 0.35 + 2 x 0.22 + 1.0 s for three cards")
	run.special_card_age = 1.8; run._update_hud()
	check(not run.special_buttons[0].disabled and run.special_hint.text.contains("0/3"),"buttons unlock with a pick counter")
	run._select_card(0); run._update_hud()
	check(run.state.special_picks == 1 and run.overlay.visible and run.special_hint.text.contains("1/3"),"modal stays open and counts picks")
	run.special_card_age = 10; run._select_card(0); run.special_card_age = 10; run._select_card(0)
	check(run.state.special_picks == 3 and not run.overlay.visible and run.modal_kind == "","modal closes after the third pick")
	run._update_hud()
	check(not run.effects_status.text.contains("스페셜 상자") and not run.effects_status.text.contains("후속 구현"),"HUD no longer reports a deferred reward")
	run.state.card_rerolls = 1; run.state.wish_tokens = 0; run.state.combo_guards = 2
	run.state.level = 12; run.state.xp = run.state.next_xp; run.state._check_level(); run._update_hud()
	check(run.modal_kind == "cards" and run.effects_status.text.contains("재추첨 1회") and run.effects_status.text.contains("콤보 보호 2회"),"HUD lists reroll charges and combo guards")
	var first_id := String(run.state.cards[0].id)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT; click.pressed = true
	run._card_gui_input(click,0)
	check(run.state.card_rerolls == 0 and String(run.state.cards[0].id) != first_id and run.overlay.visible,"right-click rerolls the hovered card")
	first_id = String(run.state.cards[0].id)
	run._card_gui_input(click,0)
	check(String(run.state.cards[0].id) == first_id,"right-click without a charge does nothing")
	# --- P4-02 review additions (run scene).
	run.card_age = 10.0; run.reveal_all_cards() # past the level-up reveal (cards turned over)
	run._select_card(0)
	check(run.state.cards.is_empty() and not run.overlay.visible,"level-up choice closes the modal")
	# A level-up queued behind an ordinary chest must stay on screen after the confirm.
	run.state.level = 12
	run.state.chests.append({"pos":run.state.player,"tier":2,"source":"treasure"})
	run.state.xp = run.state.next_xp
	tick(run.state)
	check(run.state.chest_choices and not run.state.special_draw and run.overlay.visible,"ordinary chest modal opens with a level-up queued")
	run._select_card(0)
	run.state.chest_reveal_timer = Progression.CHEST_CONFIRM_TIME
	var level_then: int = run.state.level
	run._confirm_chest_card()
	check(run.state.level == level_then+1 and run.state.cards.size() == 3 and not run.state.chest_choices,"confirm draws the queued level-up")
	check(run.overlay.visible and run.modal_kind == "cards","queued level-up modal stays visible after the chest confirm")
	run.card_age = 10.0; run.reveal_all_cards() # past the level-up reveal (cards turned over)
	run._select_card(0)
	check(run.state.cards.is_empty() and not run.overlay.visible,"queued level-up choice closes the modal")
	# Two-card special draw driven by the 1/2/3 keys; the lock restarts only when the cards change.
	for id: String in SPECIAL_IDS: run.state.owned.erase(id)
	run.state.owned["special_reroll"] = 3; run.state.owned["special_score"] = 3; run.state.owned["special_wish"] = 2
	run.state.combo_guards = 0; run.state.wish_tokens = 0
	run.state.chests.append({"pos":run.state.player,"tier":7,"source":"treasure"})
	tick(run.state); run._update_hud()
	check(run.state.special_draw and run.special_buttons.size() == 2 and run.special_card_age == 0.0,"two-card special modal starts a fresh reveal")
	# User decision 2026-10-13, as in the source: the pause panel opens over a draw and returns to it.
	run.special_card_age = 0.5
	run._show_pause()
	check(run.state.paused and run.modal_kind == "pause","the pause panel opens over a special draw")
	run._physics_process(1.0)
	run._resume()
	check(not run.state.paused and run.modal_kind == "cards" and run.state.special_draw and run.special_buttons.size() == 2 and run.special_card_age == 0.5,"closing it returns to the same draw with its reveal clock unchanged")
	run.special_card_age = 0.0
	var keys: Array[InputEventKey] = []
	for code: int in [KEY_1,KEY_2,KEY_3]:
		var press := InputEventKey.new()
		press.physical_keycode = code as Key; press.pressed = true
		keys.append(press)
	var wish_slot := 0 if String(run.state.cards[0].id) == "special_wish" else 1
	run.special_card_age = 1.56; run._unhandled_input(keys[wish_slot])
	check(run.state.special_picks == 0,"number keys respect the two-card lock of 0.35 + 0.22 + 1.0 s")
	run.special_card_age = 1.58; run._unhandled_input(keys[2])
	check(run.state.special_picks == 0,"key 3 does nothing when only two cards are offered")
	run._unhandled_input(keys[wish_slot])
	check(run.state.special_picks == 1 and int(run.state.owned["special_wish"]) == 3 and run.state.wish_tokens == 1,"number key picks the special card after the reveal")
	check(String(run.state.cards[0].id) == "special_combo" and String(run.state.cards[1].id) == "special_combo","capped card is replaced by the only card left (source replacements[0] fallback)")
	check(run.special_card_age == 0.0,"replacing a capped card restarts the reveal lock")
	run._unhandled_input(keys[0])
	check(run.state.special_picks == 1,"input is refused again while the replacement is revealed")
	run.special_card_age = 10; run._unhandled_input(keys[0])
	check(run.state.special_picks == 2 and run.special_card_age == 10.0 and run.overlay.visible,"a pick that changes no card keeps the reveal age")
	run._unhandled_input(keys[1])
	check(run.state.special_picks == 3 and run.state.combo_guards == 2 and not run.state.special_draw and not run.overlay.visible,"duplicate slot is pickable and the third pick closes the modal")
	run._unhandled_input(keys[0])
	check(run.state.combo_guards == 2 and run.state.cards.is_empty(),"number keys do nothing once the draw is closed")
	run.queue_free(); await process_frame
	print("BOSS_REWARDS checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
