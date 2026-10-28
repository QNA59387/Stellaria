extends SceneTree
## Card choices warn for the final ten seconds and automatically choose at 60 seconds.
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
	run.card_age = 50.1
	run._physics_process(0.1)
	check(run.card_hint.text.contains("자동 선택까지 10초") and run.card_hint.text.contains("카드를 선택하세요"), "the last ten seconds show an explicit selection warning")
	run.card_age = 59.9
	run._physics_process(0.2)
	check(s.cards.is_empty(), "a card is automatically selected after 60 seconds (2026-10-29)")
	run._physics_process(1.0)
	var owned_after: int = s.owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	check(owned_after == owned_before + 1 and run.modal_kind == "", "automatic choice applies exactly one card and closes the draw")
	print("AUTO_PICK checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
