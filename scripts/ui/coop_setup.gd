extends Control
## Menu's 협동 (봇과 함께) setup (MASTER_PLAN_V2 P12-01/02): choose team size (2..4) and ally bot strength,
## then pick your ship and launch on one shared field. A plain first version matching versus_setup.gd.

signal confirmed(pilot_count: int, bot_level: String)
signal browse_rooms_requested
signal closed

const CoopRules = preload("res://scripts/mp/coop_rules.gd")
const VersusRules = preload("res://scripts/mp/versus_rules.gd")
const Heading = preload("res://scripts/ui/panel_heading.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")

const COUNT_ORDER := [2, 3, 4]

var pilot_count := 2
var bot_level := "normal"
var count_buttons: Dictionary = {}
var level_buttons: Dictionary = {}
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
	title.text = "협동 · 봇과 함께"
	title.add_theme_font_size_override("font_size", 36)
	column.add_child(title)
	column.add_child(_caption("인원"))
	var count_ids: Array[String] = []
	var count_names: Dictionary = {}
	for n: int in COUNT_ORDER:
		var key := str(n)
		count_ids.append(key)
		count_names[key] = "%d인 협동" % n
	column.add_child(_row(count_ids, count_names, count_buttons, func(key: String) -> void:
		pilot_count = int(key)
		_refresh()))
	column.add_child(_caption("아군 봇 강도"))
	var level_names: Dictionary = {}
	for id: String in VersusRules.BOT_LEVEL_ORDER:
		level_names[id] = String(VersusRules.BOT_LEVELS[id].name)
	column.add_child(_row(VersusRules.BOT_LEVEL_ORDER, level_names, level_buttons, func(id: String) -> void:
		bot_level = id
		_refresh()))
	note = Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 19)
	note.add_theme_color_override("font_color", Color(0.78, 0.86, 0.95))
	column.add_child(note)
	var go := _plate(column, "기체 고르기  /  ENTER", func() -> void: confirmed.emit(pilot_count, bot_level))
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
		button.custom_minimum_size = Vector2(180, 46)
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
	var key := str(pilot_count)
	for id: String in count_buttons: count_buttons[id].set_pressed_no_signal(id == key)
	for id: String in level_buttons: level_buttons[id].set_pressed_no_signal(id == bot_level)
	var hp_mult := CoopRules.hp_scale(pilot_count)
	var spawn_pct := roundi((1.0 / CoopRules.spawn_gap_scale(pilot_count) - 1.0) * 100.0)
	note.text = "아군 봇 %d대와 같은 필드에서 함께 싸워요 (적 체력 ×%.1f · 등장 +%d%%). 쓰러지면 12초 뒤 자동 부활하며 아군이 가까이 오면 2.5초 만에 바로 부활해요. 레벨 업 카드는 각자, 스페셜 카드는 팀 투표로 정해요." % [pilot_count - 1, hp_mult, spawn_pct]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("pause_codex") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
