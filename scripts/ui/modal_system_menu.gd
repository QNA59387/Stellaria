extends Control
## System Menu Modal opened by the top-right rounded ≡ Hamburger button.
## Provides: Mailbox (우편함), Patch Notes (업데이트 내역), Display Settings, Game Guide, and Quit Game.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Mailbox = preload("res://scripts/meta/mailbox.gd")
const Badges = preload("res://scripts/meta/badges.gd")

signal closed
signal meta_changed
signal open_settings_requested
signal open_guide_requested
signal quit_requested

var _view := 0 # 0: menu home, 1: mailbox, 2: patch notes
var _body: VBoxContainer
var _title_lbl: Label
var _status_lbl: Label

## Rounded 3-bar hamburger icon button matching the user's sketch.
class HamburgerButton extends Button:
	var icon_color := Color("e6eaff")
	var accent := Color("40dfe8")
	var badge_count := 0

	func _init() -> void:
		custom_minimum_size = Vector2(46, 36)
		text = ""

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var bg := Color(0.14, 0.13, 0.28, 0.96) if is_hovered() else Color(0.09, 0.08, 0.20, 0.92)
		var bd := accent if is_hovered() else Color(accent, 0.65)
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = bd
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(9)
		sb.draw(get_canvas_item(), r)
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		var half_w := 11.0
		for dy: float in [-6.0, 0.0, 6.0]:
			draw_line(Vector2(cx - half_w, cy + dy), Vector2(cx + half_w, cy + dy), icon_color, 3.0, true)
		if badge_count > 0:
			draw_circle(Vector2(size.x - 7.0, 7.0), 5.0, Color("ff4778"))
			draw_arc(Vector2(size.x - 7.0, 7.0), 5.0, 0.0, TAU, 16, Color.WHITE, 1.2, true)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func open_view(view_idx: int) -> void:
	_view = clampi(view_idx, 0, 2)
	if _body != null: refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.80)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -270
	panel.offset_bottom = 270
	panel.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.97), pal.accent2, 2, 16, 22, 18))
	add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", pal.accent2)
	top.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "닫기  /  ESC"
	close_btn.custom_minimum_size = Vector2(120, 36)
	LobbyTheme.style_button(close_btn, Color(pal.bg, 0.9), pal.accent, Color.WHITE, 8, 14)
	close_btn.pressed.connect(func() -> void: closed.emit())
	top.add_child(close_btn)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	col.add_child(_body)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	col.add_child(_status_lbl)

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	for c: Node in _body.get_children(): c.queue_free()
	if _view == 0:
		_title_lbl.text = "시스템 메뉴"
		_build_home(pal)
	elif _view == 1:
		_title_lbl.text = "📬  우편함"
		_build_mailbox(pal)
	else:
		_title_lbl.text = "📋  업데이트 내역"
		_build_patch_notes(pal)

func _build_home(pal: Dictionary) -> void:
	var unread := Mailbox.unclaimed_count(App.profile)
	var mail_txt := "📬  우편함  (%d개 미수령)" % unread if unread > 0 else "📬  우편함"
	var entries := [
		{"text": mail_txt, "col": Color("ffdf7a"), "cb": func() -> void: _view = 1; _status_lbl.text = ""; refresh()},
		{"text": "📋  업데이트 내역 (패치 노트)", "col": pal.accent2, "cb": func() -> void: _view = 2; _status_lbl.text = ""; refresh()},
		{"text": "⚙  화면 · 사운드 설정", "col": Color("b5c4e8"), "cb": func() -> void: open_settings_requested.emit()},
		{"text": "📖  게임 안내 / 도감  (T)", "col": Color("b59cff"), "cb": func() -> void: open_guide_requested.emit()},
		{"text": "🚪  게임 종료", "col": Color("ff5c77"), "cb": func() -> void: quit_requested.emit()},
	]
	for item: Dictionary in entries:
		var btn := Button.new()
		btn.text = String(item.text)
		btn.custom_minimum_size = Vector2(0, 56)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col: Color = item.col
		LobbyTheme.style_button(btn, Color(col, 0.16), col, Color.WHITE, 10, 17)
		btn.pressed.connect(item.cb)
		_body.add_child(btn)

func _build_mailbox(pal: Dictionary) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	_body.add_child(bar)
	var back := Button.new()
	back.text = "← 메뉴로"
	back.custom_minimum_size = Vector2(110, 36)
	LobbyTheme.style_button(back, Color(pal.bg, 0.9), pal.accent, Color.WHITE, 8, 14)
	back.pressed.connect(func() -> void: _view = 0; _status_lbl.text = ""; refresh())
	bar.add_child(back)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)
	var all_btn := Button.new()
	all_btn.text = "모두 받기"
	all_btn.custom_minimum_size = Vector2(130, 36)
	all_btn.disabled = Mailbox.unclaimed_count(App.profile) <= 0
	LobbyTheme.style_button(all_btn, Color("244a32"), Color("52f497"), Color.WHITE, 8, 14)
	all_btn.pressed.connect(func() -> void:
		var r := Mailbox.claim_all(App.profile)
		if bool(r.ok):
			App.save_meta()
			_status_lbl.text = "우편 %d건 수령! (코인 +%d · 보석 +%d★ · 뽑기권 +%d장)" % [int(r.count), int(r.coins), int(r.gems), int(r.tickets)]
			refresh()
			meta_changed.emit())
	bar.add_child(all_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	for m: Dictionary in Mailbox.rows(App.profile):
		var claimed := bool(m.claimed)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.9), Color(pal.accent, 0.4) if claimed else Color("ffdf7a"), 1 if claimed else 2, 10, 14, 10))
		list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var h := HBoxContainer.new()
		v.add_child(h)
		var t := Label.new()
		t.text = String(m.title)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_font_override("font", Fonts.ui_bold())
		t.add_theme_font_size_override("font_size", 16)
		h.add_child(t)
		var dt := Label.new()
		dt.text = String(m.date)
		dt.add_theme_font_size_override("font_size", 12)
		dt.add_theme_color_override("font_color", Color(0.65, 0.70, 0.80))
		h.add_child(dt)
		var b := Label.new()
		b.text = String(m.body)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		v.add_child(b)
		var footer := HBoxContainer.new()
		v.add_child(footer)
		var parts: Array[String] = []
		if int(m.coins) > 0: parts.append("코인 +%s" % Badges.with_commas(int(m.coins)))
		if int(m.gems) > 0: parts.append("보석 +%d★" % int(m.gems))
		if int(m.tickets) > 0: parts.append("뽑기권 +%d장" % int(m.tickets))
		var rlbl := Label.new()
		rlbl.text = " · ".join(parts)
		rlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rlbl.add_theme_font_override("font", Fonts.ui_bold())
		rlbl.add_theme_font_size_override("font_size", 13)
		rlbl.add_theme_color_override("font_color", Color("ffdf7a"))
		footer.add_child(rlbl)
		var btn := Button.new()
		btn.text = "수령 완료" if claimed else "보상 받기"
		btn.disabled = claimed
		btn.custom_minimum_size = Vector2(110, 32)
		LobbyTheme.style_button(btn, Color("244a32"), Color("52f497"), Color.WHITE, 7, 13)
		var mid := String(m.id)
		btn.pressed.connect(func() -> void:
			var r := Mailbox.claim(App.profile, mid)
			if bool(r.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 보상 수령 완료!" % String(r.title)
				refresh()
				meta_changed.emit())
		footer.add_child(btn)

func _build_patch_notes(pal: Dictionary) -> void:
	var back := Button.new()
	back.text = "← 메뉴로"
	back.custom_minimum_size = Vector2(110, 36)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	LobbyTheme.style_button(back, Color(pal.bg, 0.9), pal.accent, Color.WHITE, 8, 14)
	back.pressed.connect(func() -> void: _view = 0; refresh())
	_body.add_child(back)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	for note: Dictionary in Mailbox.PATCH_NOTES:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.9), Color(pal.accent2, 0.55), 1, 10, 14, 10))
		list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var h := Label.new()
		h.text = "%s  —  %s" % [String(note.ver), String(note.title)]
		h.add_theme_font_override("font", Fonts.ui_bold())
		h.add_theme_font_size_override("font_size", 15)
		h.add_theme_color_override("font_color", Color("ffdf7a"))
		v.add_child(h)
		var lines: Array = note.lines
		var body := Label.new()
		body.text = "\n".join(lines)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_size_override("font_size", 13)
		body.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
		v.add_child(body)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_codex") and not event.is_echo():
		closed.emit()
		get_viewport().set_input_as_handled()
