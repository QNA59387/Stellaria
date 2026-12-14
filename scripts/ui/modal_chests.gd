extends Control
## Modal: 7-Tier Boss & Elite Rift Chest Opener.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Chests = preload("res://scripts/meta/chests.gd")
const Badges = preload("res://scripts/meta/badges.gd")

signal closed
signal meta_changed

var _list: VBoxContainer
var _reward_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.07, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var pal := LobbyTheme.palette(App.profile)
	var box := PanelContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -360
	box.offset_right = 360
	box.offset_top = -250
	box.offset_bottom = 250
	box.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), pal.accent2, 2, 14, 20, 18))
	add_child(box)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	box.add_child(col)

	var title := Label.new()
	title.text = "보스 · 균열 상자함 (7등급)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", pal.accent2)
	col.add_child(title)

	_reward_lbl = Label.new()
	_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reward_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_reward_lbl.add_theme_font_size_override("font_size", 16)
	_reward_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	col.add_child(_reward_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	var close_btn := Button.new()
	close_btn.text = "닫기  /  ESC"
	close_btn.custom_minimum_size = Vector2(220, 42)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 9, 16)
	close_btn.pressed.connect(func() -> void: closed.emit())
	col.add_child(close_btn)
	refresh()

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	for c: Node in _list.get_children(): c.queue_free()
	var list := Chests.pending(App.profile)
	if list.is_empty():
		var empty := Label.new()
		empty.text = "보유 중인 상자가 없습니다.\n중간 보스·최종 보스 처치 또는 엘리트 침공 균열 완료 시 상자를 획득합니다."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 15)
		empty.add_theme_color_override("font_color", Color(0.75, 0.78, 0.88))
		_list.add_child(empty)
		return
	for i in list.size():
		var ch: Dictionary = list[i]
		var tier := clampi(int(ch.get("tier", 0)), 0, 6)
		var col_t: Color = Chests.TIER_COLORS[tier]
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), col_t, 2, 10, 14, 10))
		_list.add_child(row_p)
		var h := HBoxContainer.new()
		row_p.add_child(h)
		var l := Label.new()
		l.text = "[%s] %s  (%s)" % [Chests.TIER_NAMES[tier], String(ch.get("name", "상자")), String(ch.get("source", ""))]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_override("font", Fonts.ui_bold())
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", col_t)
		h.add_child(l)
		var btn := Button.new()
		btn.text = "열기"
		btn.custom_minimum_size = Vector2(110, 36)
		LobbyTheme.style_button(btn, Color(col_t, 0.25), col_t, Color.WHITE, 8, 15)
		btn.pressed.connect(func() -> void:
			var res := Chests.open_at(App.profile, i, App.selected_ship, App.pc_mode)
			if bool(res.ok):
				App.save_meta()
				var parts := ["코인 +%s" % Badges.with_commas(int(res.coins)), "보석 +%d★" % int(res.gems), "기체 XP +%d" % int(res.xp)]
				if int(res.tickets) > 0: parts.append("뽑기권 +%d장!" % int(res.tickets))
				_reward_lbl.text = "[%s] 개봉 완료 → %s" % [String(res.tier_name), " · ".join(parts)]
				refresh()
				meta_changed.emit())
		h.add_child(btn)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_codex") and not event.is_echo():
		get_viewport().set_input_as_handled()
		closed.emit()
