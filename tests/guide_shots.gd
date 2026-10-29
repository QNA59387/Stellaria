extends SceneTree
## Guide pictures (2026-10-29): real screenshots of the game's own screens for the game guide, saved to assets/guide/.
##   godot --path . --resolution 1280x720 --position 9000,9000 -s res://tests/guide_shots.gd
## cards: a level-up choice · attribute: the attribute window · perk: the perk picker · target: the aim switch and pause button
## esc: the ESC panel · codex: the meteor codex in a run · boss: the final boss · upgrade: the starting-upgrade choice
var run: Node
var s: RefCounted
var frame := 0
var step := 0
const OUT := "res://assets/guide/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app := root.get_node("App")
	app.selected_ship = "orion"
	app.show_fps = false; app.fps_mode = "off" # no frame-rate overlay in the pictures
	run = load("res://scenes/run.tscn").instantiate()
	root.add_child(run)

func save(name: String, crop: Rect2 = Rect2()) -> void:
	var image := root.get_texture().get_image()
	var scale := float(image.get_width()) / 1280.0
	if crop.size != Vector2.ZERO:
		var r := Rect2i(Vector2i(crop.position * scale), Vector2i(crop.size * scale))
		image = image.get_region(r.intersection(Rect2i(Vector2i.ZERO, image.get_size())))
	image.save_png(OUT + name + ".png")
	print("GUIDE_SHOT ", name, " ", image.get_size())

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 5:
		s = run.state
		var app := root.get_node("App")
		app.show_fps = false; app.fps_mode = "off"; app.perf_record = false # the settings load after start-up
		s.hp = 1e6; s.max_hp = 1e6
		for k in [0, 1, 2, 6]: s.spawn_enemy(Vector2(300 + 200 * s.enemies.size(), 200), k)
	if frame < 60: return false
	match step:
		0:
			s.cards.clear(); s.xp = s.next_xp; s._check_level(); run._show_cards(); step = 1; frame = 60
		1:
			if frame < 260: return false
			run.reveal_all_cards()
			if frame < 420: return false
			save("cards")
			run._select_card(0); step = 2; frame = 60
		2:
			if frame < 90: return false
			run.attribute_panel.toggle(); step = 3; frame = 60
		3:
			if frame < 100: return false
			save("attribute", run.attribute_panel.get_global_rect().grow(24))
			run.attribute_panel.toggle()
			s.perk_gauge = float(s.PERK_COSTS[s.perk_tier]); step = 4; frame = 60
		4:
			if frame < 90: return false
			run.perk_picker.toggle(); step = 5; frame = 60
		5:
			if frame < 110: return false
			save("perk")
			run.perk_picker.toggle(); step = 6; frame = 60
		6:
			if frame < 90: return false
			save("target", run.target_button.get_global_rect().merge(run.pause_button.get_global_rect()).grow(16))
			run._show_pause(); step = 7; frame = 60
		7:
			if frame < 90: return false
			save("esc")
			run._show_codex(); step = 8; frame = 60
		8:
			if frame < 90: return false
			save("codex")
			print("GUIDE_SHOTS_DONE")
			return true
	return false
