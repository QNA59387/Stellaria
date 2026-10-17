extends SceneTree
## 2026-10-17: summoned meteors give no experience; the five enemy health bar looks and their divisions; the choice is remembered.
const State = preload("res://scripts/core/run_state.gd")
const EnemyBars = preload("res://scripts/ui/enemy_bars.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("verify")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog, 5)
	s.spawning = false
	s.player = Vector2(1100, 600)
	return s
func kill(s: RefCounted, e: Dictionary) -> void:
	e.hp = 0.0
	s.tick(0.016, Vector2.ZERO, s.player, false)
func verify() -> void:
	var s := fresh()
	var plain: Dictionary = s.spawn_enemy(Vector2(300, 300), 0)
	kill(s, plain)
	var after_plain: int = s.gems.size()
	check(after_plain == 1, "an ordinary meteor drops experience (%d)" % after_plain)
	var egg: Dictionary = s.spawn_enemy(Vector2(500, 300), 0)
	egg.hatchling = true
	kill(s, egg)
	check(s.gems.size() == after_plain, "a hatchling drops none")
	var timed: Dictionary = s.spawn_enemy(Vector2(600, 300), 0)
	timed.summoned = true
	kill(s, timed)
	check(s.gems.size() == after_plain, "a time-summoned meteor drops none")
	var guard: Dictionary = s.spawn_enemy(Vector2(700, 300), 0)
	guard.boss_summoned = true
	kill(s, guard)
	check(s.gems.size() == after_plain, "a boss-summoned meteor drops none")
	# --- Divisions: small per 10, large per 100, the unit grows when it would be too dense.
	check(EnemyBars.unit_for(120.0, 60.0) == 10.0 and EnemyBars.unit_for(240.0, 80.0) == 10.0, "10 health per small division on a small bar")
	check(EnemyBars.unit_for(5000.0, 60.0) == 1000.0 and EnemyBars.unit_for(300000.0, 120.0) == 10000.0, "bigger units for bigger health")
	check(EnemyBars.NAMES.size() == 5, "five looks")
	var app: Node = root.get_node("App")
	app.settings_path = "user://bar_test_settings.json"
	app.set_enemy_bar_style(3)
	app.enemy_bar_style = 0
	app.load_settings()
	check(app.enemy_bar_style == 3, "the look is remembered")
	DirAccess.remove_absolute("user://bar_test_settings.json")
	app.settings_path = ""
	var menu: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.open_display()
	await process_frame
	var found := 0
	for style in 5:
		if menu.display_panel.find_child("BarStyle_%d" % style, true, false) != null: found += 1
	check(found == 5, "the display settings show all five bars to choose from")
	# --- The perk window sits under the attribute window and folds like it.
	var scene: Node = load("res://scenes/run.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var st: RefCounted = scene.state
	st.level = 25
	st.perks["perk_dash"] = true
	scene.attribute_panel.set_expanded(false)
	scene._update_hud()
	check(scene.perk_panel != null and not scene.perk_panel.expanded and is_equal_approx(scene.perk_panel.position.y, scene.attribute_panel.position.y + scene.attribute_panel.size.y + 6.0), "the perk window is folded, right under the attribute window")
	scene.attribute_panel.set_expanded(true)
	scene._update_hud()
	check(is_equal_approx(scene.perk_panel.position.y, scene.attribute_panel.position.y + scene.attribute_panel.size.y + 6.0), "and moves down when the attribute window unfolds")
	scene.perk_panel.toggle()
	check(scene.perk_panel.expanded and scene.perk_panel.body.visible and scene.perk_panel.slots.size() == 6, "unfolding shows six perks")
	check(scene.perk_panel.header.text.contains("1 / 3") and String(scene.perk_panel.slots["perk_laser"].button.tooltip_text).contains("레이저"), "the header counts the chosen perks and a slot names its perk on hover")
	for id: String in scene.perk_panel.slots: check(scene.perk_panel.slots[id].button.icon != null, "icon for " + id)
	# --- Hover text: the game's own tip shows a field buff's name, effect and time left; the engine tooltip is off.
	var app_node: Node = root.get_node("App")
	var tip: Control = app_node.get_child(app_node.get_child_count() - 1).get_child(0)
	st.buff_pickups.append({"pos": Vector2(300, 400), "kind": "overcharge", "age": 4.0})
	var drop_text: String = tip.text_at(Vector2(310, 410))
	check(drop_text.contains("강화 사격") and drop_text.contains("공격력 +100%") and drop_text.contains("8초"), "a buff on the field shows name, effect and time left on hover (%s)" % drop_text.replace("
", "|"))
	check(tip.text_at(Vector2(900, 650)) == "", "and nothing far from it")
	check(float(ProjectSettings.get_setting("gui/timers/tooltip_delay_sec")) >= 1000.0, "the engine tooltip is switched off (the game draws its own)")
	check(load("res://scripts/ui/aim_point.gd").USE_CROSSHAIR == false, "the pointer is the ordinary system one (the crosshair is off)")
	scene.queue_free()
	print("USER_BATCH_1017 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
