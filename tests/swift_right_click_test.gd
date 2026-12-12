extends SceneTree
## P2-03 스위프트 마감: the right mouse button has two jobs for 스위프트 with 빙결 반사탄 (MASTER_PLAN_V2 P2-03).
## On a shown card it is the card's own action (등급 상승, 교체, a special card's next stage); anywhere else while the fight
## goes on it is the parry, also while the level-up moment plays before the cards are dealt. Every press goes through the
## viewport (root.push_input), so the card button sees it first and _unhandled_input second, as in a real window.
## A right click in the first moment the cards show (or with a button held since they appeared) does nothing to them:
## a parry press meant for the fight must not lift, break or swap a card (CARD_GATE_DELAY, like the left-click pick).
## Headless.
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func frames(n: int) -> void:
	for i in n: await process_frame

func right_click_at(at: Vector2) -> void:
	# Logical (1280x720) coordinates: the headless window itself is smaller.
	var motion := InputEventMouseMotion.new()
	motion.position = at; motion.global_position = at
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = down; event.position = at; event.global_position = at
		root.push_input(event, true)

func card_spot(run: Node, index: int) -> Vector2:
	return (run.card_buttons[index] as Control).get_global_rect().get_center()

func ready_parry(s) -> void:
	s.parry_cd = 0.0; s.parry_time = 0.0

func ids(s) -> Array:
	return s.cards.map(func(c: Dictionary) -> String: return String(c.id))

## Waits for the level-up moment (modal "levelup") after the bar fills.
func level_up(run: Node, s) -> bool:
	s.xp = s.next_xp
	for i in 30:
		await process_frame
		if run.modal_kind == "levelup": return true
	return false

## Waits until the cards are dealt (modal "cards") and makes every card face up and the gate open.
func cards_open(run: Node) -> bool:
	for i in 600:
		await process_frame
		if run.modal_kind == "cards": break
	if run.modal_kind != "cards": return false
	run.card_age = 5.0
	for i in run.manual_reveals.size(): run.manual_reveals[i] = 0.0
	await frames(2)
	return true

func verify() -> void:
	var app := root.get_node("App")
	app.ask_start_upgrade = false
	app.selected_ship = "swift"
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	await frames(4)
	var s = run.state
	check(s.ship_id == "swift", "the run flies 스위프트")
	s.spawning = false; s.invincible = 1e9; s.treasure_next = INF
	s.stats["perk_frost_parry"] = 1.0
	s.stats["special_upgrade"] = 3.0 # 등급 상승: right click on a card lifts it
	await frames(2)

	# --- In the fight: a right click anywhere on the field is the parry ---
	ready_parry(s)
	right_click_at(Vector2(640, 400))
	check(float(s.parry_time) > 0.0 and float(s.parry_cd) > 0.0, "a right click on the field opens the parry")
	check(not s.destination.is_finite(), "and does not move the ship")
	ready_parry(s)
	right_click_at(Vector2(40, 680))
	check(float(s.parry_time) > 0.0, "a right click in a corner of the field is the parry too")

	# --- The level-up moment: the fight goes on and the cards are not dealt yet ---
	ready_parry(s)
	check(await level_up(run, s), "the bar fills: the level-up moment plays")
	var offered: Array = ids(s)
	var lifts := int(s.level_upgrades_left)
	check(lifts == 3 and offered.size() == 3, "fixture: three cards waiting with 3 lifts (%d, %d)" % [lifts, offered.size()])
	right_click_at(Vector2(640, 360))
	check(float(s.parry_time) > 0.0, "during the level-up moment a right click is the parry, even where the cards will be")
	check(ids(s) == offered and int(s.level_upgrades_left) == lifts, "and it changes no waiting card")
	ready_parry(s)

	# --- The cards are shown (the fight waits): right click on a card is the card's action, never the parry ---
	check(await cards_open(run), "the cards are dealt")
	right_click_at(card_spot(run, 0))
	check(int(s.level_upgrades_left) == lifts - 1, "a right click on a card lifts it (등급 상승 %d -> %d)" % [lifts, int(s.level_upgrades_left)])
	check(float(s.parry_cd) == 0.0 and float(s.parry_time) == 0.0, "and does not open the parry")
	await frames(120) # let the lift play out
	var shown: Array = ids(s)
	var left := int(s.level_upgrades_left)
	var rerolls := int(s.card_rerolls)
	right_click_at(Vector2(640, 690))
	right_click_at(Vector2(30, 30))
	check(float(s.parry_cd) == 0.0 and float(s.parry_time) == 0.0, "a right click beside the cards does not parry while the fight waits")
	check(ids(s) == shown and int(s.level_upgrades_left) == left and int(s.card_rerolls) == rerolls, "and changes no card")

	# --- The first moment of the cards: a parry press meant for the fight does nothing to them ---
	var age: float = run.card_age + 10.0 # past the lift above, so only the gate decides
	run.card_age = 0.05
	right_click_at(card_spot(run, 1))
	check(int(s.level_upgrades_left) == left and ids(s) == shown, "a right click as the cards appear does not lift or swap a card")
	check(float(s.parry_cd) == 0.0, "nor parry")
	run.card_age = age
	run.card_hold_from_open = true # a button held down since the cards appeared
	right_click_at(card_spot(run, 1))
	check(int(s.level_upgrades_left) == left and ids(s) == shown, "nor while a button has been held since they appeared")
	run.card_hold_from_open = false
	await frames(2)
	right_click_at(card_spot(run, 1))
	check(int(s.level_upgrades_left) == left - 1, "once the gate is open the right click lifts again")
	await frames(120)

	# --- 교체 (no lifts left): a right click on a card swaps it ---
	s.stats["special_upgrade"] = 0.0
	s.card_rerolls = 1
	shown = ids(s)
	right_click_at(card_spot(run, 2))
	check(int(s.card_rerolls) == 0, "with 교체 left a right click on a card swaps it")
	check(float(s.parry_cd) == 0.0, "and does not parry")
	await frames(2)

	# --- A special draw: a right click on a card shows its next stage, never the parry ---
	for i in 300:
		if run.modal_kind == "": break
		if run.modal_kind == "cards" and not s.cards.is_empty():
			run.card_age += 10.0
			for j in run.manual_reveals.size(): run.manual_reveals[j] = 0.0
			for j in s.cards.size():
				if run._card_pickable(j): run._select_card(j); break
		await process_frame
	check(run.modal_kind == "" and s.cards.is_empty(), "fixture: back in the fight (%s, %d cards)" % [run.modal_kind, s.cards.size()])
	ready_parry(s)
	check(s._open_special_chest(), "fixture: a special draw opens")
	run._show_cards()
	await frames(2)
	run.card_age = 5.0
	var stage_card := -1
	for i in s.cards.size():
		if int(s.owned.get(s.cards[i].id, 0)) + 2 <= int(s.cards[i].cap): stage_card = i; break
	check(stage_card >= 0, "fixture: a special card with a later stage")
	if stage_card >= 0:
		right_click_at(card_spot(run, stage_card))
		check(int(run.special_preview_index) == stage_card, "a right click on a special card shows its next stage")
		check(float(s.parry_cd) == 0.0, "and does not parry")
	right_click_at(Vector2(640, 690))
	check(float(s.parry_cd) == 0.0, "beside the special cards it does not parry either")

	print("SWIFT_RIGHT_CLICK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
