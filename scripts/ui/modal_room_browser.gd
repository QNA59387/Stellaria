extends Control
## Public & Unlisted Multiplayer Room Browser Shell (accessible from Custom / Versus / Co-op):
## - Displays Public rooms + Unlisted join-by-code lookup + Create Room panel (Public / Unlisted / Private).
## - Local preview rooms & local hosted rooms work immediately; designed to bind cleanly to Cloudflare Durable Objects later.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const PlayerProfile = preload("res://scripts/meta/player_profile.gd")

signal closed
signal join_local_mode(mode: String)

var _filter_mode := "all" # "all" | "coop" | "versus" | "custom"
var _rooms: Array[Dictionary] = [
	{"id": "PUB-101", "title": "보통 난이도 협동 같이 돌아요!", "host": "별빛조종사", "mode": "coop", "visibility": "public", "players": 2, "max_players": 4, "note": "예상 대기 12초 · 성장도 비슷함"},
	{"id": "PUB-204", "title": "1v1 실력 대결 (방해카드 ON)", "host": "네뷸라에이스", "mode": "versus", "visibility": "public", "players": 1, "max_players": 2, "note": "예상 대기 8초"},
	{"id": "PUB-309", "title": "[워크샵] 오버드라이브 보스러쉬", "host": "워크샵장인", "mode": "custom", "visibility": "public", "players": 3, "max_players": 4, "note": "코드 STW1 공유방"},
]
var _filter_btns: Array[Button] = []
var _list: VBoxContainer
var _code_input: LineEdit
var _room_title_edit: LineEdit
var _vis_opt: OptionButton
var _mode_opt: OptionButton
var _status_lbl: Label

func setup(initial_mode: String = "all") -> void:
	_filter_mode = initial_mode

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.01, 0.04, 0.80)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -480
	frame.offset_right = 480
	frame.offset_top = -300
	frame.offset_bottom = 300
	frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), Color("40dfe8"), 2, 14, 18, 14))
	add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "🌐  멀티 파티 / 공개방 찾기 (공개 · 일부 공개)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("40dfe8"))
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(90, 36)
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 14)
	close_btn.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	head.add_child(close_btn)

	# Filter Tabs + Unlisted Room Code Join
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	col.add_child(top_row)
	for f: Array in [["all", "전체"], ["coop", "협동"], ["versus", "대결"], ["custom", "커스텀"]]:
		var fid := String(f[0])
		var b := Button.new()
		b.text = String(f[1])
		b.custom_minimum_size = Vector2(78, 34)
		b.pressed.connect(func() -> void:
			_filter_mode = fid
			refresh())
		top_row.add_child(b)
		_filter_btns.append(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(sp)
	_code_input = LineEdit.new()
	_code_input.custom_minimum_size = Vector2(200, 34)
	_code_input.placeholder_text = "일부 공개 방 코드 입력..."
	top_row.add_child(_code_input)
	var jcode := Button.new()
	jcode.text = "코드 참가"
	jcode.custom_minimum_size = Vector2(92, 34)
	LobbyTheme.style_button(jcode, Color("173d30"), Color("52f497"), Color.WHITE, 7, 13)
	jcode.pressed.connect(_on_join_by_code)
	top_row.add_child(jcode)

	# Create Room Bar
	var create_box := PanelContainer.new()
	create_box.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), Color(pal.accent, 0.5), 1, 9, 10, 8))
	col.add_child(create_box)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 8)
	create_box.add_child(crow)
	_room_title_edit = LineEdit.new()
	_room_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_title_edit.placeholder_text = "새 방 제목 입력 (예: 같이 보스 잡아요!)"
	crow.add_child(_room_title_edit)
	_mode_opt = OptionButton.new()
	for m: String in ["협동", "대결", "커스텀"]: _mode_opt.add_item(m)
	crow.add_child(_mode_opt)
	_vis_opt = OptionButton.new()
	for v: String in ["공개", "일부 공개 (코드)", "비공개"]: _vis_opt.add_item(v)
	crow.add_child(_vis_opt)
	var cbtn := Button.new()
	cbtn.text = "+ 방 만들기"
	cbtn.custom_minimum_size = Vector2(110, 34)
	LobbyTheme.style_button(cbtn, Color("2e1d52"), Color("c68cff"), Color.WHITE, 8, 13)
	cbtn.pressed.connect(_on_create_room)
	crow.add_child(cbtn)

	# Room List
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	var note := Label.new()
	note.text = "※ 현재 온라인 서버 배포 전 로컬 파티/방 찾기 미리보기 셸입니다. 서버 연동 시 실시간 공개·일부 공개 방 목록과 기체 성장도 매칭이 자동 활성화됩니다."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	col.add_child(note)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	col.add_child(_status_lbl)

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var keys := ["all", "coop", "versus", "custom"]
	for i in _filter_btns.size():
		var sel: bool = String(keys[i]) == _filter_mode
		LobbyTheme.style_button(_filter_btns[i], Color(pal.accent, 0.45 if sel else 0.14), pal.accent2 if sel else Color(pal.accent, 0.4), Color.WHITE, 7, 13)
	for c: Node in _list.get_children(): c.queue_free()
	var mode_kr := {"coop": "협동", "versus": "대결", "custom": "커스텀"}
	for r: Dictionary in _rooms:
		if String(r.visibility) == "private": continue
		if _filter_mode != "all" and String(r.mode) != _filter_mode: continue
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), Color("40dfe8", 0.5), 1, 10, 12, 8))
		_list.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var vis_tag := "🌐 공개" if String(r.visibility) == "public" else "🔗 일부 공개"
		var l1 := Label.new()
		l1.text = "[%s] %s  ·  %s (%s)" % [String(mode_kr.get(String(r.mode), "협동")), String(r.title), vis_tag, String(r.id)]
		l1.add_theme_font_override("font", Fonts.ui_bold())
		l1.add_theme_font_size_override("font_size", 15)
		v.add_child(l1)
		var l2 := Label.new()
		l2.text = "방장: %s  ·  인원 %d/%d  ·  %s" % [String(r.host), int(r.players), int(r.max_players), String(r.note)]
		l2.add_theme_font_size_override("font_size", 12)
		l2.add_theme_color_override("font_color", Color(0.80, 0.86, 0.95))
		v.add_child(l2)
		var join := Button.new()
		join.text = "참가하기"
		join.custom_minimum_size = Vector2(96, 36)
		LobbyTheme.style_button(join, Color("173d30"), Color("52f497"), Color.WHITE, 8, 13)
		join.pressed.connect(func() -> void:
			_status_lbl.text = "[%s] 방 참가 준비 완료! (현재 로컬 봇 모드로 바로 시작 가능)" % String(r.title)
			join_local_mode.emit(String(r.mode)))
		h.add_child(join)

func _on_create_room() -> void:
	var t := _room_title_edit.text.strip_edges()
	if t == "": t = "새 멀티 파티 방"
	var m_ids := ["coop", "versus", "custom"]
	var v_ids := ["public", "unlisted", "private"]
	var rid := "RM-%d" % randi_range(100, 999)
	var nick := String(PlayerProfile.ensure(App.profile).get("nickname", "조종사"))
	_rooms.insert(0, {
		"id": rid, "title": t, "host": nick,
		"mode": m_ids[_mode_opt.selected], "visibility": v_ids[_vis_opt.selected],
		"players": 1, "max_players": 4 if _mode_opt.selected != 1 else 2,
		"note": "내가 생성한 방 (코드: %s)" % rid,
	})
	_room_title_edit.text = ""
	_status_lbl.text = "방 [%s] 생성 완료! 공유 코드: %s" % [t, rid]
	refresh()

func _on_join_by_code() -> void:
	var c := _code_input.text.strip_edges().to_upper()
	if c == "":
		_status_lbl.text = "방 코드를 입력하세요."
		return
	for r: Dictionary in _rooms:
		if String(r.id).to_upper() == c:
			_status_lbl.text = "코드 [%s] 방 찾음: %s" % [c, String(r.title)]
			join_local_mode.emit(String(r.mode))
			return
	_status_lbl.text = "코드 [%s]에 해당하는 방을 찾을 수 없습니다." % c
