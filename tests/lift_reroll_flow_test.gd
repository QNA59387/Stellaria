extends SceneTree
## 등급 상승 and 교체 on the level-up cards (2026-10-30 user: they must work without bugs, and pointing at another card must not cut an
## animation): a lift plays to its end while another card is hovered and redrawn; a second lift or a reroll during it waits; a reroll
## while the new card is still being dealt waits; the counts go down once per action; a broken card cannot be lifted again.
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func run() -> void:
	root.get_node("App").ask_start_upgrade = false
	var r: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(r)
	await frames(4)
	var s = r.state
	s.spawning = false; s.invincible = 1e9
	s.stats.special_upgrade = 3.0; s.stats.special_reroll = 2.0
	s.xp = s.next_xp
	await frames(200)
	check(r.modal_kind == "cards" and s.cards.size() == 3 and s.level_upgrades_left == 3 and s.level_rerolls_left == 2, "a level-up draw with 3 lifts and 2 rerolls")
	for i in r.manual_reveals.size(): r.manual_reveals[i] = 0.0
	await frames(30)
	# A lift on card 0, then pointing at card 1 (its view redraws) mid-animation.
	r._upgrade_level_card(0)
	check(s.level_upgrades_left == 2 and not r.upgrade_fx.is_empty(), "a lift starts and uses one try")
	var fx_start: float = float(r.upgrade_fx.start)
	r._upgrade_level_card(1)
	check(s.level_upgrades_left == 2, "a second lift waits while one plays")
	r._reroll_level_card(1)
	check(s.level_rerolls_left == 2, "a reroll waits while a lift plays")
	for v in r.card_buttons:
		if is_instance_valid(v) and v.get_parent() is Control: (v.get_parent() as Control).queue_redraw()
	await frames(10)
	check(not r.upgrade_fx.is_empty() and float(r.upgrade_fx.start) == fx_start, "hovering or redrawing other cards does not restart or cut the lift")
	# The charge is longer for a rarer card (P5-03): wait for this lift's own length.
	var lift_time: float = float(r.upgrade_fx.get("charge", r.UPGRADE_CHARGE)) + r.UPGRADE_FLASH + r.UPGRADE_CLEAR
	var until := Time.get_ticks_msec() + int(lift_time * 1000.0) + 500
	while Time.get_ticks_msec() < until: await process_frame
	check(not r._cards_busy(1), "after the lift the cards are free again")
	# 2026-10-30 user bug: a lift right after the cards are dealt (card_age under the flip time) left the card face down under white.
	var real_age: float = r.card_age
	r.card_age = 0.1
	check(r._turned_time() >= 0.0, "a card turned early in a draw still counts as face up")
	r.card_age = real_age
	# A reroll, then a reroll / lift on the same card while it is still dealt.
	var before_id := String(s.cards[1].id)
	r._reroll_level_card(1)
	check(s.level_rerolls_left == 1, "a reroll uses one")
	r._reroll_level_card(1)
	r._upgrade_level_card(1)
	check(s.level_rerolls_left == 1 and s.level_upgrades_left == 2, "the card being dealt cannot be rerolled or lifted again yet")
	# A broken card cannot be lifted.
	s.cards[2]["destroyed"] = true
	check(not r.card_can_lift(2), "a broken card shows no lift")
	print("LIFT_REROLL checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
