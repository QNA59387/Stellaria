extends Control
## Menu shell; each launch creates an independent Run scene.

const Ranking = preload("res://scripts/ui/ranking.gd")
const State = preload("res://scripts/core/run_state.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
const PanelView = preload("res://scripts/ui/panel_view.gd")
const ShipSelect = preload("res://scripts/ui/ship_select.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const BarPreview = preload("res://scripts/ui/bar_preview.gd")
const Backdrop = preload("res://scripts/ui/panel_backdrop.gd")
const Heading = preload("res://scripts/ui/panel_heading.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")
var open_button: Button
var entries: CenterContainer
var ranking: Control
var ship_select: Control
var display_panel: Control
var codex: PanelContainer
var codex_column: VBoxContainer
var panel := PanelView.new()

func _ready() -> void:
	theme = Fonts.make_theme(24)
	var background := ColorRect.new()
	background.color = Color("040a14")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	add_child(Backdrop.new())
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
	var tagline := _label(column, "이동 · 자동 사격 · 경험치 · 카드 성장", 19, Color("8fb4d6"))
	tagline.add_theme_font_override("font", Fonts.ui_bold())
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
	_button(column, "튜토리얼  /  T", start_tutorial)
	_button(column, "랭킹  /  R", open_ranking)
	_button(column, "도감  /  H · ESC", open_codex)
	_button(column, "화면 설정", open_display)
	_button(column, "종료", func() -> void: get_tree().quit())
	var hint := _label(column, "F11  전체 화면", 15, Color("6f86a0"))
	hint.add_theme_font_override("font", Fonts.ui())
	open_button.grab_focus()
	if "--capture-phase1" in OS.get_cmdline_user_args():
		_capture()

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

func _input(event: InputEvent) -> void:
	# The panel's buttons hold focus: switch its tabs before the focus system moves on.
	if codex == null or event.is_echo(): return
	var step := 0
	if event.is_action_pressed("ui_left"): step = -1
	elif event.is_action_pressed("switch_report") or event.is_action_pressed("ui_right"): step = 1
	if step == 0: return
	_show_codex_tab(panel.next_tab(step))
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if display_panel != null:
		if event.is_action_pressed("pause_codex") and not event.is_echo():
			close_display()
			get_viewport().set_input_as_handled()
		return
	if ranking != null or ship_select != null or event.is_echo(): return
	if codex != null:
		# Source pause panel opened from the menu: ESC or ENTER returns.
		if event.is_action_pressed("pause_codex") or event.is_action_pressed("confirm_action"):
			close_codex()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("tutorial"):
		# Marked first: changing the scene takes this node out of the tree at once.
		get_viewport().set_input_as_handled()
		start_tutorial()
		return
	if event.is_action_pressed("leaderboard"): open_ranking()
	elif event.is_action_pressed("help") or event.is_action_pressed("pause_codex"): open_codex()
	elif event.is_action_pressed("confirm_action"):
		# A focused entry is pressed by ENTER itself (on release); starting here would ignore the focus.
		if get_viewport().gui_get_focus_owner() is Button: return
		# Marked first: changing the scene takes this node out of the tree at once.
		get_viewport().set_input_as_handled()
		start_game()
		return
	else: return
	get_viewport().set_input_as_handled()

## Source menu ESC: the pause panel over a fresh ship, for the codices and odds.
func open_codex() -> void:
	if codex != null or ranking != null: return
	# The covered menu must not keep focus: its buttons would still answer ENTER and SPACE.
	entries.hide()
	var preview := State.new()
	preview.setup(App.source_catalog)
	panel = PanelView.new()
	panel.setup(preview, App.source_catalog, App.discovered, false)
	panel.tab_selected.connect(_show_codex_tab)
	panel.resume_requested.connect(close_codex)
	codex = PanelContainer.new()
	codex.name = "Codex"
	codex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.065, 0.98)
	codex.add_theme_stylebox_override("panel", style)
	add_child(codex)
	var center := CenterContainer.new()
	codex.add_child(center)
	codex_column = VBoxContainer.new()
	codex_column.custom_minimum_size.x = 840
	codex_column.add_theme_constant_override("separation", 20)
	center.add_child(codex_column)
	_show_codex_tab(Info.METEORS)

func _show_codex_tab(tab: int) -> void:
	if codex == null: return
	for child: Node in codex_column.get_children():
		codex_column.remove_child(child)
		child.queue_free()
	panel.fill(codex_column, tab)

func close_codex() -> void:
	if codex == null: return
	codex.queue_free()
	codex = null
	entries.show()
	open_button.grab_focus()

## The display settings: window size presets that fit this screen, and full screen.
func open_display() -> void:
	if display_panel != null or ranking != null or codex != null or ship_select != null: return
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
	_label(column, "창 크기는 바로 적용되고 저장됩니다 (16:9 유지)", 17, Color("95abc3"))
	for index: int in App.available_resolutions():
		var size: Vector2i = App.RESOLUTIONS[index]
		var choice := _button(column, "%d × %d%s" % [size.x, size.y, "   ◀ 현재" if index == App.resolution_index and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN else ""], func() -> void:
			App.set_resolution(index)
			close_display()
			open_display())
		choice.name = "Resolution_%d" % index
	var full := _button(column, "전체 화면 켜기/끄기  /  F11", func() -> void:
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if is_full: App.apply_display())
	full.name = "FullScreen"
	var back := _button(column, "돌아가기  /  ESC", close_display)
	back.name = "Back"
	# The five enemy health bar looks, side by side to choose from.
	var gallery := VBoxContainer.new()
	gallery.add_theme_constant_override("separation", 8)
	row.add_child(gallery)
	_title(gallery, "적 체력바 모양", 30)
	_label(gallery, "작은 눈금은 체력 10마다, 큰 눈금은 100마다", 16, Color("95abc3"))
	var previews: Array[Button] = []
	for style in 5:
		var preview: Button = BarPreview.new()
		preview.style = style
		preview.chosen = style == App.enemy_bar_style
		preview.name = "BarStyle_%d" % style
		preview.pressed.connect(func() -> void:
			App.set_enemy_bar_style(style)
			for other: Button in previews: other.chosen = other.style == style)
		gallery.add_child(preview)
		previews.append(preview)
	back.grab_focus()

func close_display() -> void:
	if display_panel == null: return
	display_panel.queue_free()
	display_panel = null
	entries.show()
	open_button.grab_focus()

func open_ranking() -> void:
	if ranking != null or codex != null: return
	entries.hide()
	ranking = Ranking.new()
	ranking.name = "Ranking"
	add_child(ranking)
	ranking.setup(App.score_store_path, App.source_catalog)
	ranking.closed.connect(close_ranking)

func close_ranking() -> void:
	if ranking == null: return
	ranking.queue_free()
	ranking = null
	entries.show()
	open_button.grab_focus()

## The start entry opens the ship selection (menu -> ship -> launch).
func start_game() -> void:
	if ship_select != null or ranking != null or codex != null: return
	entries.hide()
	ship_select = ShipSelect.new()
	ship_select.name = "ShipSelect"
	add_child(ship_select)
	ship_select.setup(App.source_catalog, App.selected_ship)
	ship_select.launched.connect(launch_run)
	ship_select.closed.connect(close_ship_select)

func close_ship_select() -> void:
	if ship_select == null: return
	ship_select.queue_free()
	ship_select = null
	entries.show()
	open_button.grab_focus()

## Remembers the ship and starts a real run with it.
func launch_run(ship_id: String) -> void:
	App.remember_ship(ship_id)
	App.tutorial_mode = false
	get_tree().change_scene_to_file("res://scenes/run.tscn")

## Hands-on practice run; nothing of it is recorded.
func start_tutorial() -> void:
	App.tutorial_mode = true
	get_tree().change_scene_to_file("res://scenes/run.tscn")

func _capture() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://validation/main-menu.png")
	get_tree().quit()
