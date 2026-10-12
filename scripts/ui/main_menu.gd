extends Control
## Menu shell; each launch creates an independent Run scene.

const Ranking = preload("res://scripts/ui/ranking.gd")
var open_button: Button
var ranking: Control

func _ready() -> void:
	var ui_theme := Theme.new()
	ui_theme.default_font = load("res://assets/fonts/BMHANNAPro.ttf")
	ui_theme.default_font_size = 24
	theme = ui_theme
	var background := ColorRect.new()
	background.color = Color("050d19")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(900, 0)
	column.add_theme_constant_override("separation", 20)
	center.add_child(column)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/stellaria-menu-logo.png")
	logo.custom_minimum_size = Vector2(900, 285)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(logo)
	_label(column, "GODOT  /  1회차 기반 구축", 24, Color("40dfe8"))
	_label(column, "이동 · 자동 사격 · 경험치 · 카드 성장", 18, Color("95abc3"))
	open_button = _button(column, "게임 시작  /  ENTER", start_game)
	_button(column, "랭킹  /  R", open_ranking)
	_button(column, "종료", func() -> void: get_tree().quit())
	_label(column, "1회차 최소 플레이 루프    ·    F11 전체 화면", 16, Color("8092aa"))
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

func _button(parent: Node, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _unhandled_input(event: InputEvent) -> void:
	if ranking != null: return
	if event.is_action_pressed("leaderboard") and not event.is_echo():
		open_ranking()
		get_viewport().set_input_as_handled()

func open_ranking() -> void:
	if ranking != null: return
	ranking = Ranking.new()
	ranking.name = "Ranking"
	add_child(ranking)
	ranking.setup(App.score_store_path, App.source_catalog)
	ranking.closed.connect(close_ranking)

func close_ranking() -> void:
	if ranking == null: return
	ranking.queue_free()
	ranking = null
	open_button.grab_focus()

func start_game() -> void:
	get_tree().change_scene_to_file("res://scenes/run.tscn")

func _capture() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://validation/main-menu.png")
	get_tree().quit()
