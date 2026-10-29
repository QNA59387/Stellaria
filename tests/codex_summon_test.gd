extends SceneTree
## Codex test summon (temporary, 2026-10-29): in a run, the codex's meteor page has 소환 / 감염체 소환; each adds that meteor (the
## second infected); boss pages have none. Saves validation/codex_summon.png.
var run: Node
var frame := 0
var fails := 0
func _initialize() -> void:
	root.get_node("App").selected_ship = "orion"
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)
func buttons(text: String) -> Array:
	return run.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text and b.is_visible_in_tree())
func _process(_dt: float) -> bool:
	frame += 1
	var s: RefCounted = run.state
	if frame == 5:
		var app := root.get_node("App"); app.show_fps = false; app.fps_mode = "off"
		s.spawning = false
		run._show_codex()
	if frame == 40:
		var before: int = s.enemies.size()
		var plain := buttons("소환"); var sick := buttons("감염체 소환")
		if plain.size() != 1 or sick.size() != 1: fails += 1; push_error("the meteor page has both buttons")
		else:
			plain[0].pressed.emit(); sick[0].pressed.emit()
			if s.enemies.size() != before + 2: fails += 1; push_error("two meteors summoned")
			elif not bool(s.enemies[s.enemies.size() - 1].get("infected", false)) or bool(s.enemies[s.enemies.size() - 2].get("infected", false)): fails += 1; push_error("the second is infected, the first is not")
		if not s.spawn_test_enemy(14, false).is_empty() or not s.spawn_test_enemy(13, true).is_empty(): fails += 1; push_error("bosses are refused")
		root.get_texture().get_image().save_png("res://validation/codex_summon.png")
		print("CODEX_SUMMON failures=%d" % fails)
		return true
	return false
