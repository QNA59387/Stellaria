extends Control
## The menu's 대결 (봇 상대) setup (MASTER_PLAN_V2 P11-02): the mode (1v1 / 1v1v1 / 1v1v1v1 / 2v2) and the bots' strength, then
## the usual ship choice starts the match. The difficulty is the one picked on the ship screen, as for a normal sortie.
## Rules and numbers: scripts/mp/versus_rules.gd. A plain first version: the menu redesign (P8-00/01) will restyle it.

signal confirmed(mode: String, bot_level: String)
signal browse_rooms_requested
signal closed

const Rules = preload("res://scripts/mp/versus_rules.gd")
const Heading = preload("res://scripts/ui/panel_heading.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")

var mode := "1v1"
var bot_level := "normal"
var mode_buttons := {}
var level_buttons := {}
var note: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(620, 0)
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	var title := Heading.new()
	title.text = "대결 · 봇 상대"
	title.add_theme_font_size_override("font_size", 36)
	column.add_child(title)
	column.add_child(_caption("방식"))
	column.add_child(_row(Rules.MODE_ORDER, Rules.MODE_NAMES, mode_buttons, func(id: String) -> void:
		mode = id
		_refresh()))
	column.add_child(_caption("봇 강도"))
	var level_names := {}
	for id: String in Rules.BOT_LEVEL_ORDER: level_names[id] = String(Rules.BOT_LEVELS[id].name)
	column.add_child(_row(Rules.BOT_LEVEL_ORDER, level_names, level_buttons, func(id: String) -> void:
		bot_level = id
		_refresh()))
	note = Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 19)
	note.add_theme_color_override("font_color", Color(0.78, 0.86, 0.95))
	column.add_child(note)
	var go := _plate(column, "기체 고르기  /  ENTER", func() -> void: confirmed.emit(mode, bot_level))
	go.set("primary", true)
	_plate(column, "🌐  공개 / 일부 공개 멀티 방 찾기", func() -> void: browse_rooms_requested.emit())
	_plate(column, "뒤로  /  ESC", func() -> void: closed.emit())
	go.grab_focus()
	_refresh()

func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	return label

func _row(ids: Array, names: Dictionary, store: Dictionary, pick: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for id: String in ids:
		var button := Button.new()
		button.text = String(names.get(id, id))
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(146, 46)
		# The chosen option: a lit frame (the default theme draws a pressed toggle darker, which read as "off").
		var lit := StyleBoxFlat.new()
		lit.bg_color = Color(0.08, 0.28, 0.42, 0.95)
		lit.border_color = Color(0.45, 0.9, 1.0)
		lit.set_border_width_all(2)
		lit.set_corner_radius_all(4)
		button.add_theme_stylebox_override("pressed", lit)
		button.add_theme_stylebox_override("hover_pressed", lit)
		button.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
		button.pressed.connect(pick.bind(id))
		row.add_child(button)
		store[id] = button
	return row

func _plate(parent: Node, text: String, callback: Callable) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(620, 50)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _refresh() -> void:
	for id: String in mode_buttons: mode_buttons[id].set_pressed_no_signal(id == mode)
	for id: String in level_buttons: level_buttons[id].set_pressed_no_signal(id == bot_level)
	var minutes := int(float(Rules.DEFAULTS.time_limit) / 60.0)
	var team_line := " 팀 점수는 두 사람의 합이에요." if mode == "2v2" else ""
	note.text = "%d분 동안 점수가 높은 쪽이 이겨요.%s 레벨 업 때 카드 대신 방해 카드를 골라 상대를 방해할 수 있어요. 대결에서는 점수 배율 스페셜이 나오지 않아요." % [minutes, team_line]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("pause_codex") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
