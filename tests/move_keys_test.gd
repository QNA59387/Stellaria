extends SceneTree
## The movement keys have two keys set apart (user 2026-10-29): the letter key (slot 0) and the arrow (slot 1), each changed alone.
## The player's own saved keys are put back at the end.
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var app: Node = root.get_node("App")
	var saved: Dictionary = app.key_overrides.duplicate(true)
	app.key_overrides.clear()
	app.set_key("move_up", KEY_I, 0)
	check(app.keys_of("move_up") == [KEY_I, KEY_UP], "the letter key changes alone (%s)" % str(app.keys_of("move_up")))
	app.set_key("move_up", KEY_KP_8, 1)
	check(app.keys_of("move_up") == [KEY_I, KEY_KP_8], "the arrow key changes alone")
	app.set_key("move_up", KEY_I, 1)
	check(app.keys_of("move_up") == [KEY_KP_8, KEY_I], "giving one slot the other's key swaps the two")
	app.set_key("move_down", KEY_I, 1)
	check(app.keys_of("move_down").has(KEY_I) and app.keys_of("move_up").has(KEY_I) and not app.key_conflicts().is_empty(), "a duplicate key is kept without swapping and flagged in key_conflicts")
	check(app.keys_of("card_reroll") == [KEY_R] and app.REBINDABLE.any(func(e: Array) -> bool: return String(e[0]) == "card_reroll"), "R rerolls the card under the mouse and can be rebound")
	app.key_overrides = saved
	app._save_keys()
	app._apply_keys()
	print("MOVE_KEYS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
