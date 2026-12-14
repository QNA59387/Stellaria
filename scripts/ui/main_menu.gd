extends Control
## Menu shell; each launch creates an independent Run scene.

const Ranking = preload("res://scripts/ui/ranking.gd")
const ShipSelect = preload("res://scripts/ui/ship_select.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const DisplaySettings = preload("res://scripts/ui/display_settings.gd")
const Nebula = preload("res://scripts/ui/nebula_backdrop.gd")
const Heading = preload("res://scripts/ui/panel_heading.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")
const AimPoint = preload("res://scripts/ui/aim_point.gd")
const MusicDirector = preload("res://scripts/core/music_director.gd")
const VersusSetup = preload("res://scripts/ui/versus_setup.gd")
const CoopSetup = preload("res://scripts/ui/coop_setup.gd")
var open_button: Button
var entries: CenterContainer
var ranking: Control
var ship_select: Control
var display_panel: Control
var menu_music: AudioStreamPlayer
var pending_tutorial := false

func _ready() -> void:
	theme = Fonts.make_theme(24)
	_start_menu_music()
	var background := ColorRect.new()
	background.color = Color("040a14")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	add_child(Nebula.new())
	entries = CenterContainer.new()
	entries.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(entries)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(520, 0)
	column.add_theme_constant_override("separation", 9)
	entries.add_child(column)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/stellaria-menu-logo.png")
	logo.custom_minimum_size = Vector2(520, 150)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(logo)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.28, 0.85, 1.0, 0.45)
	column.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	column.add_child(gap)
	open_button = _button(column, "게임 시작  /  ENTER", start_game)
	open_button.set("primary", true)
	open_button.custom_minimum_size = Vector2(520, 64)
	_button(column, "대결  ·  봇 상대", open_versus)
	_button(column, "협동  ·  봇과 함께", open_coop)
	_button(column, "랭킹  /  R", open_ranking)
	_button(column, "게임 안내  /  T", open_guide)
	_button(column, "화면 설정", open_display)
	_button(column, "종료", func() -> void: get_tree().quit())
	open_button.grab_focus()
	# Menus and gameplay use the same high-contrast aiming pointer.
	var pointer_layer := CanvasLayer.new()
	pointer_layer.layer = 100
	pointer_layer.name = "PointerLayer"
	add_child(pointer_layer)
	var aim_point := AimPoint.new()
	aim_point.name = "AimPoint"
	pointer_layer.add_child(aim_point)
	if "--capture-phase1" in OS.get_cmdline_user_args():
		_capture()

func _start_menu_music() -> void:
	if DisplayServer.get_name() == "headless": return
	var path := MusicDirector.stream_path("pause")
	if not ResourceLoader.exists(path): return
	menu_music = AudioStreamPlayer.new()
	menu_music.name = "MenuMusic"
	var source: AudioStream = load(path)
	if source is AudioStreamWAV:
		var wav := source.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		source = wav
	menu_music.stream = source
	menu_music.volume_db = linear_to_db(MusicDirector.VOLUME * 0.72)
	add_child(menu_music)
	menu_music.play()

func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

## A headline in the display font with a rule under it (the display settings use it).
func _title(parent: Node, text: String, size: int = 38) -> Label:
	var label := Heading.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label

func _button(parent: Node, text: String, callback: Callable) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(520, 50)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _unhandled_input(event: InputEvent) -> void:
	if display_panel != null:
		if event.is_action_pressed("pause_codex") and not event.is_echo():
			close_display()
			get_viewport().set_input_as_handled()
		return
	if ranking != null or ship_select != null or guide != null or versus_setup != null or coop_setup != null or event.is_echo(): return
	if event.is_action_pressed("leaderboard"): open_ranking()
	elif event.is_action_pressed("tutorial"): open_guide()
	elif event.is_action_pressed("confirm_action"):
		# A focused entry is pressed by ENTER itself (on release); starting here would ignore the focus.
		if get_viewport().gui_get_focus_owner() is Button: return
		# Marked first: changing the scene takes this node out of the tree at once.
		get_viewport().set_input_as_handled()
		start_game()
		return
	else: return
	get_viewport().set_input_as_handled()

## The display settings: window size presets that fit this screen, full screen and the enemy health bar looks (the same parts the pause panel uses).
func open_display() -> void:
	if display_panel != null or ranking != null or ship_select != null: return
	entries.hide()
	display_panel = CenterContainer.new()
	display_panel.name = "DisplaySettings"
	display_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(display_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	display_panel.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	row.add_child(column)
	_title(column, "화면 설정", 36)
	DisplaySettings.resolution_buttons(column, func() -> void:
		close_display()
		open_display())
	var back := _button(column, "돌아가기  /  ESC", close_display)
	back.custom_minimum_size = Vector2(380, 48)
	back.name = "Back"
	back.grab_focus()

func close_display() -> void:
	if display_panel == null: return
	display_panel.queue_free()
	display_panel = null
	entries.show()
	open_button.grab_focus()

func open_ranking() -> void:
	if ranking != null: return
	entries.hide()
	ranking = Ranking.new()
	ranking.name = "Ranking"
	add_child(ranking)
	ranking.setup(App.score_store_path, App.source_catalog, App.shared_leaderboard)
	ranking.closed.connect(close_ranking)

func close_ranking() -> void:
	if ranking == null: return
	ranking.queue_free()
	ranking = null
	entries.show()
	open_button.grab_focus()

## The start entry opens the ship selection (menu -> ship -> launch).
## 게임 시작: the game guide comes first the very first time only (skippable), then the ship choice; after that 게임 시작 goes
## straight to the ships and the menu's 게임 안내 shows the guide again (2026-12-11 user). The hands-on tutorial run is gone.
var guide: Control
func start_game(as_tutorial: bool = false) -> void:
	if ship_select != null or ranking != null or guide != null or versus_setup != null or coop_setup != null: return
	App.versus = {}
	App.coop = {}
	if not as_tutorial and not App.guide_seen:
		_show_guide(func() -> void: _open_ship_select())
		return
	_open_ship_select(as_tutorial)

## 게임 안내: the guide again, back to the menu afterwards.
func open_guide() -> void:
	if ship_select != null or ranking != null or guide != null or display_panel != null: return
	_show_guide(func() -> void:
		entries.show()
		open_button.grab_focus(), "메뉴로  ▶")

func _show_guide(after: Callable, last_label: String = "") -> void:
	guide = load("res://scripts/ui/tutorial_slides.gd").new()
	guide.name = "GameGuide"
	if last_label != "": guide.set("last_label", last_label)
	entries.hide()
	add_child(guide)
	guide.finished.connect(func() -> void:
		guide = null
		App.remember_guide_seen()
		after.call(), CONNECT_DEFERRED)

func _open_ship_select(as_tutorial: bool = false) -> void:
	if ship_select != null or ranking != null: return
	pending_tutorial = as_tutorial
	entries.hide()
	ship_select = ShipSelect.new()
	ship_select.name = "ShipSelect"
	add_child(ship_select)
	ship_select.setup(App.source_catalog, "orion", as_tutorial) # 플레이 always opens on 오리온 (user request 2026-10-24)
	ship_select.launched.connect(launch_run)
	ship_select.closed.connect(close_ship_select)

func start_tutorial() -> void:
	start_game(true)

func close_ship_select() -> void:
	if ship_select == null: return
	ship_select.queue_free()
	ship_select = null
	pending_tutorial = false
	App.versus = {}
	App.coop = {}
	entries.show()
	open_button.grab_focus()

## 대결 (봇 상대): the mode and bot strength first, then the usual ship choice (P11-02).
var versus_setup: Control
func open_versus() -> void:
	if ship_select != null or ranking != null or guide != null or display_panel != null or versus_setup != null or coop_setup != null: return
	App.coop = {}
	entries.hide()
	versus_setup = VersusSetup.new()
	versus_setup.name = "VersusSetup"
	add_child(versus_setup)
	versus_setup.closed.connect(func() -> void:
		versus_setup.queue_free()
		versus_setup = null
		App.versus = {}
		entries.show()
		open_button.grab_focus(), CONNECT_DEFERRED)
	versus_setup.confirmed.connect(func(mode: String, bot_level: String) -> void:
		versus_setup.queue_free()
		versus_setup = null
		App.versus = {"mode": mode, "bot_level": bot_level}
		_open_ship_select(), CONNECT_DEFERRED)

## 협동 (봇과 함께): team size (2..4) and ally bot strength first, then the usual ship choice (P12-01/02).
var coop_setup: Control
func open_coop() -> void:
	if ship_select != null or ranking != null or guide != null or display_panel != null or versus_setup != null or coop_setup != null: return
	App.versus = {}
	entries.hide()
	coop_setup = CoopSetup.new()
	coop_setup.name = "CoopSetup"
	add_child(coop_setup)
	coop_setup.closed.connect(func() -> void:
		coop_setup.queue_free()
		coop_setup = null
		App.coop = {}
		entries.show()
		open_button.grab_focus(), CONNECT_DEFERRED)
	coop_setup.confirmed.connect(func(pilot_count: int, bot_level: String) -> void:
		coop_setup.queue_free()
		coop_setup = null
		App.coop = {"pilots": pilot_count, "bot_level": bot_level}
		_open_ship_select(), CONNECT_DEFERRED)

## Remembers the ship and starts a real run with it.
func launch_run(ship_id: String) -> void:
	App.remember_ship(ship_id)
	App.tutorial_mode = pending_tutorial
	get_tree().change_scene_to_file("res://scenes/run.tscn")

func _capture() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://validation/main-menu.png")
	get_tree().quit()
