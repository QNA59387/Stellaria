extends Control
## Player Profile Modal: displays Lifetime Career Stats, Nickname editor, live equipped Profile Card +
## Overwatch-Drive-style Gradient Nameplate preview, and Gem cosmetic shop for Nameplates & Profile Cards.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const PlayerProfile = preload("res://scripts/meta/player_profile.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")

signal closed
signal meta_changed

var _card_preview: PanelContainer
var _name_preview: RichTextLabel
var _nick_edit: LineEdit
var _stats_grid: GridContainer
var _style_grid: GridContainer
var _card_grid: GridContainer
var _status_lbl: Label
var _subtab := 0 # 0 = 통계 & 닉네임, 1 = 드라이브 이름 꾸미기, 2 = 프로필 카드
var _pages: Array[Control] = []
var _tab_btns: Array[Button] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.01, 0.04, 0.78)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -460
	frame.offset_right = 460
	frame.offset_top = -295
	frame.offset_bottom = 295
	frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), pal.accent2, 2, 14, 18, 14))
	add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "조종사 프로필 & 꾸미기"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", pal.accent2)
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(96, 36)
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 14)
	close_btn.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	head.add_child(close_btn)

	# Live Equipped Profile Card + Drive Nameplate Preview Banner
	_card_preview = PanelContainer.new()
	_card_preview.custom_minimum_size = Vector2(0, 74)
	col.add_child(_card_preview)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 14)
	_card_preview.add_child(prow)

	_name_preview = RichTextLabel.new()
	_name_preview.bbcode_enabled = true
	_name_preview.fit_content = true
	_name_preview.scroll_active = false
	_name_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name_preview.add_theme_font_override("normal_font", Fonts.ui_bold())
	_name_preview.add_theme_font_size_override("normal_font_size", 24)
	prow.add_child(_name_preview)

	_nick_edit = LineEdit.new()
	_nick_edit.custom_minimum_size = Vector2(180, 36)
	_nick_edit.placeholder_text = "닉네임 입력..."
	_nick_edit.max_length = 14
	prow.add_child(_nick_edit)

	var save_nick := Button.new()
	save_nick.text = "닉네임 변경"
	save_nick.custom_minimum_size = Vector2(110, 36)
	LobbyTheme.style_button(save_nick, Color(pal.accent, 0.4), pal.accent2, Color.WHITE, 8, 13)
	save_nick.pressed.connect(func() -> void:
		PlayerProfile.set_nickname(App.profile, _nick_edit.text)
		App.save_meta()
		_status_lbl.text = "닉네임이 변경되었습니다!"
		refresh()
		meta_changed.emit())
	prow.add_child(save_nick)

	# Subtabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	for i in 3:
		var lbls := ["📊 누적 통계", "✦ 드라이브 이름 꾸미기 (보석)", "🪪 프로필 카드 (보석)"]
		var b := Button.new()
		b.text = lbls[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		b.pressed.connect(func() -> void:
			_subtab = i
			refresh())
		tabs.add_child(b)
		_tab_btns.append(b)

	# Page 0: Career Stats
	var p0 := VBoxContainer.new()
	p0.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(p0)
	_stats_grid = GridContainer.new()
	_stats_grid.columns = 3
	_stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stats_grid.add_theme_constant_override("h_separation", 12)
	_stats_grid.add_theme_constant_override("v_separation", 12)
	p0.add_child(_stats_grid)
	_pages.append(p0)

	# Page 1: Name Styles / Drive Nameplates
	var s1 := ScrollContainer.new()
	s1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(s1)
	_style_grid = GridContainer.new()
	_style_grid.columns = 2
	_style_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_grid.add_theme_constant_override("h_separation", 10)
	_style_grid.add_theme_constant_override("v_separation", 10)
	s1.add_child(_style_grid)
	_pages.append(s1)

	# Page 2: Profile Cards
	var s2 := ScrollContainer.new()
	s2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(s2)
	_card_grid = GridContainer.new()
	_card_grid.columns = 2
	_card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_grid.add_theme_constant_override("h_separation", 10)
	_card_grid.add_theme_constant_override("v_separation", 10)
	s2.add_child(_card_grid)
	_pages.append(s2)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	col.add_child(_status_lbl)

func refresh() -> void:
	PlayerProfile.ensure(App.profile)
	var pal := LobbyTheme.palette(App.profile)
	var card := PlayerProfile.active_card(App.profile)
	var nst := PlayerProfile.active_name_style(App.profile)
	var bg_col: Color = nst.get("bg", card.bg) if bool(nst.get("drive", false)) else card.bg
	_card_preview.add_theme_stylebox_override("panel", LobbyTheme.box(bg_col, card.border, 3 if bool(nst.get("drive", false)) else 2, 12, 16, 12))
	var alv := int(App.profile.get("account_level", 1))
	var drive_tag := "  [color=#ffdf6b][DRIVE][/color]" if bool(nst.get("drive", false)) else ""
	_name_preview.text = "LV.%d  %s%s" % [alv, PlayerProfile.styled_name_bbcode(App.profile), drive_tag]
	if _nick_edit.text == "":
		_nick_edit.text = String(App.profile.cosmetics.get("nickname", "조종사"))

	for i in _tab_btns.size():
		var sel := (i == _subtab)
		LobbyTheme.style_button(_tab_btns[i], Color(pal.accent, 0.45 if sel else 0.14), pal.accent2 if sel else Color(pal.accent, 0.4), Color.WHITE, 8, 14)
		_pages[i].visible = sel

	# Fill Stats
	for c: Node in _stats_grid.get_children(): c.queue_free()
	var st: Dictionary = App.profile.get("career_stats", {})
	var best_sec := int(st.get("best_time_sec", 0))
	var rows := [
		["누적 획득 코인", "%s C" % Badges.with_commas(int(st.get("lifetime_coins", 0))), Color("ffdf6b")],
		["누적 획득 보석", "%s ★" % Badges.with_commas(int(st.get("lifetime_gems", 0))), Color("8fd8ff")],
		["누적 운석 격파", "%s 기" % Badges.with_commas(int(st.get("lifetime_kills", 0))), Color("ff7b8f")],
		["총 출격 횟수", "%s 회" % Badges.with_commas(int(st.get("lifetime_runs", 0))), Color("7dffb0")],
		["최고 점수", "%s 점" % Badges.with_commas(int(st.get("best_score", 0))), Color("d4a8ff")],
		["최장 생존 시간", "%02d:%02d" % [int(best_sec / 60), best_sec % 60], Color("40dfe8")],
	]
	for r: Array in rows:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), Color(r[2], 0.55), 1, 10, 14, 12))
		_stats_grid.add_child(tile)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 6)
		tile.add_child(v)
		var l1 := Label.new()
		l1.text = String(r[0])
		l1.add_theme_font_size_override("font_size", 14)
		l1.add_theme_color_override("font_color", Color(0.80, 0.85, 0.95))
		v.add_child(l1)
		var l2 := Label.new()
		l2.text = String(r[1])
		l2.add_theme_font_override("font", Fonts.ui_bold())
		l2.add_theme_font_size_override("font_size", 24)
		l2.add_theme_color_override("font_color", r[2])
		v.add_child(l2)

	# Fill Name Styles
	for c: Node in _style_grid.get_children(): c.queue_free()
	var active_ns := String(App.profile.cosmetics.get("active_name_style", "plain_white"))
	for item: Dictionary in PlayerProfile.NAME_STYLES:
		var sid := String(item.id)
		var owned := PlayerProfile.owns_name_style(App.profile, sid)
		var eq := (sid == active_ns)
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg: Color = item.get("bg", Color(pal.panel, 0.92)) if bool(item.get("drive", false)) else Color(pal.panel, 0.92)
		box.add_theme_stylebox_override("panel", LobbyTheme.box(bg, Color("52f497") if eq else item.c1, 2 if eq else 1, 10, 12, 10))
		_style_grid.add_child(box)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		box.add_child(v)
		var nm := Label.new()
		nm.text = String(item.name)
		nm.add_theme_font_override("font", Fonts.ui_bold())
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", item.c1)
		v.add_child(nm)
		var ds := Label.new()
		ds.text = String(item.desc)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 12)
		ds.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		v.add_child(ds)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 34)
		var gcost := int(item.gems)
		btn.text = "장착 중" if eq else ("장착하기" if owned else "보석 %d★ 구매" % gcost)
		btn.disabled = eq or (not owned and int(App.profile.get("gems", 0)) < gcost)
		LobbyTheme.style_button(btn, Color(item.c1, 0.25), item.c1, Color.WHITE, 8, 13)
		btn.pressed.connect(func() -> void:
			var res := PlayerProfile.buy_or_equip_name_style(App.profile, sid)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 적용 완료!" % String(item.name)
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		v.add_child(btn)

	# Fill Profile Cards
	for c: Node in _card_grid.get_children(): c.queue_free()
	var active_c := String(App.profile.cosmetics.get("active_card", "card_default"))
	for item: Dictionary in PlayerProfile.PROFILE_CARDS:
		var cid := String(item.id)
		var owned := PlayerProfile.owns_card(App.profile, cid)
		var eq := (cid == active_c)
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", LobbyTheme.box(item.bg, Color("52f497") if eq else item.border, 2, 10, 12, 10))
		_card_grid.add_child(box)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		box.add_child(v)
		var nm := Label.new()
		nm.text = String(item.name)
		nm.add_theme_font_override("font", Fonts.ui_bold())
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", item.border)
		v.add_child(nm)
		var ds := Label.new()
		ds.text = String(item.desc)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 12)
		ds.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		v.add_child(ds)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 34)
		var gcost := int(item.gems)
		btn.text = "장착 중" if eq else ("장착하기" if owned else "보석 %d★ 구매" % gcost)
		btn.disabled = eq or (not owned and int(App.profile.get("gems", 0)) < gcost)
		LobbyTheme.style_button(btn, Color(item.border, 0.25), item.border, Color.WHITE, 8, 13)
		btn.pressed.connect(func() -> void:
			var res := PlayerProfile.buy_or_equip_card(App.profile, cid)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 적용 완료!" % String(item.name)
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		v.add_child(btn)
