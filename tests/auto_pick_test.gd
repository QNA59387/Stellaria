extends SceneTree
## Cards left alone for 20 s are chosen for the player (2026-10-24).
var checks := 0
var failures := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(what)

func _initialize() -> void: call_deferred("go")

func go() -> void:
	var run: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
	run.set_physics_process(false); run.state.spawning = false; run.state.treasure_next = INF
	for i in 3: await process_frame
	if run.modal_kind != "": run._resume()
	var s: RefCounted = run.state
	s.xp = s.next_xp
	for i in 120:
		run._physics_process(1.0 / 60.0)
		await process_frame
		if run.modal_kind == "cards": break
	check(run.modal_kind == "cards" and not s.cards.is_empty(), "a level-up opens the cards")
	var owned_before: int = s.owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	run.card_age = 19.9
	run._physics_process(0.05)
	check(not s.cards.is_empty(), "not yet at 19.95 s")
	run._physics_process(0.2)
	var owned_after: int = s.owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	check(s.cards.is_empty() and owned_after == owned_before + 1 and run.modal_kind == "", "at 20 s a card is chosen for the player")
	print("AUTO_PICK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
