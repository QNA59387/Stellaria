extends Control
## Modal: 16 Permanent Achievements (replaces school event badges; unlocks Reaper & Oracle + Nether-Star gems).

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Achievements = preload("res://scripts/meta/achievements.gd")
const Badges = preload("res://scripts/meta/badges.gd")

signal closed
signal meta_changed

var _list: VBoxContainer
var _status_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.07, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var pal := LobbyTheme.palette(App.profile)
	var box := PanelContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -400
	box.offset_right = 400
	box.offset_top = -270
	box.offset_bottom = 270
	box.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), Color("ffdf7a"), 2, 14, 20, 16))
	add_child(box)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	box.add_child(col)

	var title := Label.new()
	title.text = "영구 업적 (보석 · 특수 기체 해금)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("ffdf7a"))
	col.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	col.add_child(_status_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 7)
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
	Achievements.evaluate(App.profile)
	for row: Dictionary in Achievements.rows(App.profile, App.pc_mode):
		var done := bool(row.completed)
		var claimed := bool(row.claimed)
		var card := PanelContainer.new()
		var bd := Color("52f497") if claimed else (Color("ffdf7a") if done else Color(pal.accent, 0.35))
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), bd, 2 if done else 1, 9, 12, 8))
		_list.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		card.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2)
		h.add_child(v)
		var n := Label.new()
		n.text = "%s  (%s / %s)" % [String(row.name), Badges.with_commas(int(row.current)), Badges.with_commas(int(row.target))]
		n.add_theme_font_override("font", Fonts.ui_bold())
		n.add_theme_font_size_override("font_size", 15)
		n.add_theme_color_override("font_color", Color("ffdf7a") if done else Color.WHITE)
		v.add_child(n)
		var d := Label.new()
		d.text = String(row.desc)
		d.add_theme_font_size_override("font_size", 13)
		d.add_theme_color_override("font_color", Color(0.82, 0.86, 0.94))
		v.add_child(d)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 38)
		if claimed:
			btn.text = "수령 완료"
			btn.disabled = true
			LobbyTheme.style_button(btn, Color(pal.bg, 0.6), Color("52f497"), Color("52f497"), 8, 14)
		elif done:
			btn.text = "보석 +%d★" % int(row.gems)
			LobbyTheme.style_button(btn, Color("3c2f10"), Color("ffdf7a"), Color.WHITE, 8, 14)
			var ach_id := String(row.id)
			btn.pressed.connect(func() -> void:
				var res := Achievements.claim(App.profile, ach_id, App.pc_mode)
				if bool(res.ok):
					App.save_meta()
					_status_lbl.text = "[%s] 보상 보석 +%d★ 수령!" % [String(row.name), int(res.gems)]
					refresh()
					meta_changed.emit())
		else:
			btn.text = "보상 %d★" % int(row.gems)
			btn.disabled = true
			LobbyTheme.style_button(btn, Color(pal.bg, 0.6), Color(0.45, 0.48, 0.6, 0.4), Color(0.7, 0.72, 0.8), 8, 13)
		h.add_child(btn)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_codex") and not event.is_echo():
		get_viewport().set_input_as_handled()
		closed.emit()
