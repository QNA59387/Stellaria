extends Control
## Friends & Party Modal (local/offline-ready shell prepared for future online multiplayer & matchmaking).

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const PlayerProfile = preload("res://scripts/meta/player_profile.gd")

signal closed
signal meta_changed

var _tag_input: LineEdit
var _party_lbl: Label
var _friends_list: VBoxContainer
var _status_lbl: Label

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
	frame.offset_left = -380
	frame.offset_right = 380
	frame.offset_top = -270
	frame.offset_bottom = 270
	frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), Color("52f497"), 2, 14, 18, 14))
	add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "👥  친구 · 파티"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("52f497"))
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(90, 36)
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 14)
	close_btn.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	head.add_child(close_btn)

	# Party Banner
	var party_box := PanelContainer.new()
	party_box.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), Color("40dfe8", 0.6), 1, 10, 12, 10))
	col.add_child(party_box)
	_party_lbl = Label.new()
	_party_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_party_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_party_lbl.add_theme_font_size_override("font_size", 14)
	_party_lbl.add_theme_color_override("font_color", Color("c8f4ff"))
	party_box.add_child(_party_lbl)

	# Add Friend row
	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 8)
	col.add_child(add_row)
	_tag_input = LineEdit.new()
	_tag_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tag_input.custom_minimum_size = Vector2(0, 36)
	_tag_input.placeholder_text = "친구 닉네임 또는 태그 입력 (예: Pilot#1234)"
	add_row.add_child(_tag_input)
	var add_btn := Button.new()
	add_btn.text = "친구 추가"
	add_btn.custom_minimum_size = Vector2(110, 36)
	LobbyTheme.style_button(add_btn, Color("173d30"), Color("52f497"), Color.WHITE, 8, 14)
	add_btn.pressed.connect(_on_add_friend)
	add_row.add_child(add_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_friends_list = VBoxContainer.new()
	_friends_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_friends_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_friends_list)

	var note := Label.new()
	note.text = "※ 현재 로컬/오프라인 친구·파티 관리 모드입니다. 온라인 서버 도입 시 실시간 초대 및 매칭(기체 성장도 기반 MMR·예상 대기시간 표시)으로 자동 연동됩니다."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	col.add_child(note)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	col.add_child(_status_lbl)

func refresh() -> void:
	PlayerProfile.ensure(App.profile)
	var pal := LobbyTheme.palette(App.profile)
	var party: Array = App.profile.social.party
	var my_nick := String(App.profile.cosmetics.get("nickname", "조종사"))
	var names: Array[String] = ["%s (파티장)" % my_nick]
	for p: Variant in party: names.append(String(p))
	_party_lbl.text = "현재 파티 (%d / 4):  %s" % [names.size(), ",  ".join(names)]

	for c: Node in _friends_list.get_children(): c.queue_free()
	var friends: Array = App.profile.social.friends
	if friends.is_empty():
		var emp := Label.new()
		emp.text = "등록된 친구가 없습니다. 위 입력창에서 친구 닉네임을 추가해 파티를 구성해 보세요."
		emp.add_theme_font_size_override("font_size", 14)
		emp.add_theme_color_override("font_color", Color(0.72, 0.76, 0.86))
		_friends_list.add_child(emp)
		return
	for f: Variant in friends:
		if f is not Dictionary: continue
		var fd: Dictionary = f
		var tag := String(fd.get("tag", ""))
		var in_party := tag in party
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), Color("52f497") if in_party else Color(pal.accent, 0.4), 1, 8, 12, 8))
		_friends_list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)
		var lbl := Label.new()
		lbl.text = "%s  ·  %s" % [tag, String(fd.get("status", "오프라인"))]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 14)
		h.add_child(lbl)
		var pbtn := Button.new()
		pbtn.text = "파티 제외" if in_party else "파티 초대"
		pbtn.custom_minimum_size = Vector2(96, 32)
		LobbyTheme.style_button(pbtn, Color("224433") if not in_party else Color("443318"), Color("52f497") if not in_party else Color("ffdf6b"), Color.WHITE, 7, 12)
		pbtn.pressed.connect(func() -> void:
			var res := PlayerProfile.toggle_party_member(App.profile, tag)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "%s 파티 %s" % [tag, "합류!" if bool(res.in_party) else "제외됨"]
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		h.add_child(pbtn)
		var rbtn := Button.new()
		rbtn.text = "삭제"
		rbtn.custom_minimum_size = Vector2(64, 32)
		LobbyTheme.style_button(rbtn, Color("3b1622"), Color("ff5c77"), Color.WHITE, 7, 12)
		rbtn.pressed.connect(func() -> void:
			PlayerProfile.remove_friend(App.profile, tag)
			App.save_meta()
			_status_lbl.text = "%s 친구 삭제됨" % tag
			refresh())
		h.add_child(rbtn)

func _on_add_friend() -> void:
	var res := PlayerProfile.add_friend(App.profile, _tag_input.text)
	if bool(res.ok):
		_tag_input.text = ""
		App.save_meta()
		_status_lbl.text = "친구가 추가되었습니다!"
		refresh()
	else:
		_status_lbl.text = String(res.reason)
