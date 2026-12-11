extends SceneTree
## 새로고침 in a special draw (2026-12-11 user): a shown special card becomes another special card not on offer and not at its last
## stage; it spends one 새로고침; without any left nothing changes; taking the 새로고침 special gives its count at once. Headless.
const State = preload("res://scripts/core/run_state.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("verify")
func verify() -> void:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 11)
	s.apply_ship("orion")
	s.spawning = false; s.treasure_next = INF
	check(s._open_special_chest(), "fixture: a special draw is open")
	var before: Array = s.cards.map(func(c: Dictionary) -> String: return String(c.id))
	s.level_rerolls_left = 2
	check(s.reroll_level_card(1), "a special card can be refreshed in a special draw")
	var after: Array = s.cards.map(func(c: Dictionary) -> String: return String(c.id))
	check(String(after[1]) != String(before[1]) and String(after[1]) not in [String(before[0]), String(before[2])] and String(after[0]) == String(before[0]) and String(after[2]) == String(before[2]), "only that card changes, into one not on offer (%s -> %s)" % [before, after])
	check(s.special_draw and int(s.cards[1].tier) == 7, "it is still a special card")
	check(s.level_rerolls_left == 1, "it spends one 새로고침")
	s.level_rerolls_left = 0
	check(not s.reroll_level_card(0), "without 새로고침 left nothing changes")
	# Taking the 새로고침 special gives its count at once.
	var t := State.new()
	t.setup(root.get_node("App").source_catalog, 12)
	t.apply_ship("orion")
	t.spawning = false; t.treasure_next = INF
	t._open_special_chest()
	var reroll_card := -1
	for i in t.cards.size():
		if String(t.cards[i].id) == "special_reroll": reroll_card = i
	if reroll_card < 0:
		for card: Dictionary in t.special_pool:
			if String(card.id) == "special_reroll": t.cards[0] = card
		reroll_card = 0
	t.level_rerolls_left = 0
	check(t.apply_special(reroll_card) and t.level_rerolls_left >= 1, "taking 새로고침 gives its count at once (%d)" % t.level_rerolls_left)
	print("SPECIAL_REROLL checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
