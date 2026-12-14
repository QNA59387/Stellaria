extends Control
## Overwatch Workshop-style Custom Mode Editor Modal:
## - Base mode selector (일반 / 협동 / 대결), Global stat sliders, Custom HUD Button builder,
##   Event-Condition-Action rule editor, Code Export/Import (STW1:...), Templates, and Room Browser link.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Workshop = preload("res://scripts/meta/workshop.gd")

signal closed
signal launch_custom(preset: Dictionary)
signal open_rooms_requested(mode_filter: String)

var _preset: Dictionary = {}
var _name_edit: LineEdit
var _code_edit: LineEdit
var _status_lbl: Label
var _mode_btns: Array[Button] = []
var _sliders: Dictionary = {}
var _btn_list: VBoxContainer
var _rule_list: VBoxContainer
var _new_btn_label: LineEdit
var _new_btn_cd: SpinBox
var _ev_opt: OptionButton
var _cond_opt: OptionButton
var _act_opt: OptionButton
var _act_val: SpinBox

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preset = Workshop.default_preset()
	_build()
	_sync_ui()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.01, 0.04, 0.82)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -560
	frame.offset_right = 560
	frame.offset_top = -325
	frame.offset_bottom = 325
	frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), Color("c68cff"), 2, 14, 18, 14))
	add_child(frame)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	frame.add_child(root)

	# Header
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root.add_child(head)
	var title := Label.new()
	title.text = "🛠  스텔라리아 워크샵 (커스텀 모드 제작)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("d8a6ff"))
	head.add_child(title)

	var rooms_btn := Button.new()
	rooms_btn.text = "🌐 멀티 공개방 찾기"
	rooms_btn.custom_minimum_size = Vector2(160, 36)
	LobbyTheme.style_button(rooms_btn, Color("173545"), Color("40dfe8"), Color.WHITE, 8, 13)
	rooms_btn.pressed.connect(func() -> void: open_rooms_requested.emit("custom"))
	head.add_child(rooms_btn)

	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(88, 36)
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 14)
	close_btn.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	head.add_child(close_btn)

	# Templates + Code Import/Export bar
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 6)
	root.add_child(code_row)
	for tpl: Dictionary in Workshop.templates():
		var tb := Button.new()
		tb.text = String(tpl.name)
		tb.custom_minimum_size = Vector2(0, 30)
		LobbyTheme.style_button(tb, Color(pal.panel, 0.9), Color(pal.accent2, 0.55), Color("e0f6ff"), 7, 11)
		tb.pressed.connect(func() -> void:
			_preset = Workshop.sanitize(tpl)
			_status_lbl.text = "템플릿 [%s] 불러옴!" % String(tpl.name)
			_sync_ui())
		code_row.add_child(tb)

	_code_edit = LineEdit.new()
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_edit.custom_minimum_size = Vector2(0, 30)
	_code_edit.placeholder_text = "워크샵 코드 (STW1:...) 입력 또는 내보내기"
	code_row.add_child(_code_edit)

	var exp_btn := Button.new()
	exp_btn.text = "코드 생성"
	exp_btn.custom_minimum_size = Vector2(82, 30)
	LobbyTheme.style_button(exp_btn, Color("243050"), Color("7ce8ff"), Color.WHITE, 7, 12)
	exp_btn.pressed.connect(func() -> void:
		var code := Workshop.export_code(_preset)
		_code_edit.text = code
		DisplayServer.clipboard_set(code)
		_status_lbl.text = "워크샵 코드가 생성 및 클립보드에 복사되었습니다!")
	code_row.add_child(exp_btn)

	var imp_btn := Button.new()
	imp_btn.text = "불러오기"
	imp_btn.custom_minimum_size = Vector2(82, 30)
	LobbyTheme.style_button(imp_btn, Color("203c2c"), Color("52f497"), Color.WHITE, 7, 12)
	imp_btn.pressed.connect(func() -> void:
		var res := Workshop.import_code(_code_edit.text)
		if bool(res.ok):
			_preset = res.preset
			_status_lbl.text = "코드에서 [%s] 불러오기 성공!" % String(_preset.name)
			_sync_ui()
		else:
			_status_lbl.text = String(res.reason))
	code_row.add_child(imp_btn)

	# Main 2-column body
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	# Left Column: Mode + Name + Global Stat Sliders + Custom Buttons
	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(440, 0)
	left.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), Color(pal.accent, 0.45), 1, 10, 12, 10))
	body.add_child(left)
	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 6)
	left.add_child(lcol)

	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 8)
	lcol.add_child(nrow)
	var nlbl := Label.new()
	nlbl.text = "모드 이름"
	nlbl.add_theme_font_size_override("font_size", 13)
	nrow.add_child(nlbl)
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(func(t: String) -> void: _preset["name"] = t)
	nrow.add_child(_name_edit)

	# Base mode buttons (일반 / 협동 / 대결)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 6)
	lcol.add_child(mrow)
	for bm: Dictionary in Workshop.BASE_MODES:
		var mid := String(bm.id)
		var b := Button.new()
		b.text = String(bm.name)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.pressed.connect(func() -> void:
			_preset["base_mode"] = mid
			_sync_ui())
		mrow.add_child(b)
		_mode_btns.append(b)

	# Stat multiplier sliders
	var mod_defs := [
		["hp_mult", "체력 배율", 0.5, 4.0],
		["atk_mult", "공격력 배율", 0.5, 4.0],
		["rate_mult", "공속 배율", 0.5, 3.0],
		["speed_mult", "이동속도 배율", 0.5, 2.5],
		["ult_mult", "궁극기 충전 배율", 0.5, 4.0],
	]
	for md: Array in mod_defs:
		var key := String(md[0])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		lcol.add_child(h)
		var ml := Label.new()
		ml.text = String(md[1])
		ml.custom_minimum_size = Vector2(124, 0)
		ml.add_theme_font_size_override("font_size", 13)
		h.add_child(ml)
		var sl := HSlider.new()
		sl.min_value = float(md[2]); sl.max_value = float(md[3]); sl.step = 0.25
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vl := Label.new()
		vl.custom_minimum_size = Vector2(46, 0)
		vl.add_theme_font_size_override("font_size", 13)
		vl.add_theme_color_override("font_color", Color("ffdf6b"))
		sl.value_changed.connect(func(v: float) -> void:
			_preset.mods[key] = v
			vl.text = "×%.2f" % v)
		h.add_child(sl)
		h.add_child(vl)
		_sliders[key] = [sl, vl]

	# Custom HUD Buttons section
	var bhead := Label.new()
	bhead.text = "🔘 인게임 커스텀 버튼 추가 (최대 6개)"
	bhead.add_theme_font_override("font", Fonts.ui_bold())
	bhead.add_theme_font_size_override("font_size", 13)
	bhead.add_theme_color_override("font_color", Color("7ce8ff"))
	lcol.add_child(bhead)

	var badd := HBoxContainer.new()
	badd.add_theme_constant_override("separation", 6)
	lcol.add_child(badd)
	_new_btn_label = LineEdit.new()
	_new_btn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_btn_label.placeholder_text = "버튼 이름 (예: 긴급 폭발)"
	badd.add_child(_new_btn_label)
	_new_btn_cd = SpinBox.new()
	_new_btn_cd.min_value = 1; _new_btn_cd.max_value = 60; _new_btn_cd.value = 8; _new_btn_cd.suffix = "초"
	_new_btn_cd.custom_minimum_size = Vector2(78, 0)
	badd.add_child(_new_btn_cd)
	var bplus := Button.new()
	bplus.text = "+버튼"
	bplus.custom_minimum_size = Vector2(66, 30)
	LobbyTheme.style_button(bplus, Color("203c58"), Color("7ce8ff"), Color.WHITE, 6, 12)
	bplus.pressed.connect(_on_add_button)
	badd.add_child(bplus)

	var bscroll := ScrollContainer.new()
	bscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lcol.add_child(bscroll)
	_btn_list = VBoxContainer.new()
	_btn_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_list.add_theme_constant_override("separation", 4)
	bscroll.add_child(_btn_list)

	# Right Column: Event-Condition-Action Rule Builder
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), Color("c68cff", 0.55), 1, 10, 12, 10))
	body.add_child(right)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 6)
	right.add_child(rcol)

	var rhead := Label.new()
	rhead.text = "⚡ 이벤트–조건–액션 (ECA) 규칙 편집기"
	rhead.add_theme_font_override("font", Fonts.ui_bold())
	rhead.add_theme_font_size_override("font_size", 15)
	rhead.add_theme_color_override("font_color", Color("d8a6ff"))
	rcol.add_child(rhead)

	var add_rule_row := HBoxContainer.new()
	add_rule_row.add_theme_constant_override("separation", 6)
	rcol.add_child(add_rule_row)
	_ev_opt = OptionButton.new()
	for ev: Dictionary in Workshop.EVENTS: _ev_opt.add_item(String(ev.name))
	_ev_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_rule_row.add_child(_ev_opt)
	_cond_opt = OptionButton.new()
	for cd: Dictionary in Workshop.CONDITIONS: _cond_opt.add_item(String(cd.name))
	add_rule_row.add_child(_cond_opt)
	_act_opt = OptionButton.new()
	for ac: Dictionary in Workshop.ACTIONS: _act_opt.add_item(String(ac.name))
	_act_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_rule_row.add_child(_act_opt)
	_act_val = SpinBox.new()
	_act_val.min_value = 1; _act_val.max_value = 5000; _act_val.value = 25
	_act_val.custom_minimum_size = Vector2(74, 0)
	add_rule_row.add_child(_act_val)
	var rplus := Button.new()
	rplus.text = "+규칙"
	rplus.custom_minimum_size = Vector2(68, 32)
	LobbyTheme.style_button(rplus, Color("301d52"), Color("c68cff"), Color.WHITE, 7, 12)
	rplus.pressed.connect(_on_add_rule)
	add_rule_row.add_child(rplus)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rcol.add_child(rscroll)
	_rule_list = VBoxContainer.new()
	_rule_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule_list.add_theme_constant_override("separation", 5)
	rscroll.add_child(_rule_list)

	# Bottom bar: status + Launch Custom Run
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	root.add_child(foot)
	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	foot.add_child(_status_lbl)

	var play_btn := Button.new()
	play_btn.text = "▶  이 커스텀 규칙으로 출격"
	play_btn.custom_minimum_size = Vector2(260, 44)
	LobbyTheme.style_button(play_btn, Color("3c1c6e"), Color("c68cff"), Color.WHITE, 10, 16)
	play_btn.pressed.connect(func() -> void:
		launch_custom.emit(Workshop.sanitize(_preset)))
	foot.add_child(play_btn)

func _sync_ui() -> void:
	var pal := LobbyTheme.palette(App.profile)
	_name_edit.text = String(_preset.name)
	var bm := String(_preset.base_mode)
	for i in Workshop.BASE_MODES.size():
		var sel := String(Workshop.BASE_MODES[i].id) == bm
		LobbyTheme.style_button(_mode_btns[i], Color(pal.accent, 0.52 if sel else 0.14), pal.accent2 if sel else Color(pal.accent, 0.4), Color.WHITE, 7, 13)
	for key: Variant in _sliders:
		var pair: Array = _sliders[key]
		var v := float(_preset.mods.get(String(key), 1.0))
		(pair[0] as HSlider).set_value_no_signal(v)
		(pair[1] as Label).text = "×%.2f" % v

	for c: Node in _btn_list.get_children(): c.queue_free()
	var btns: Array = _preset.buttons
	for idx in btns.size():
		var b: Dictionary = btns[idx]
		var h := HBoxContainer.new()
		_btn_list.add_child(h)
		var l := Label.new()
		l.text = "[%s] %s (쿨 %.0f초)" % [String(b.id), String(b.label), float(b.cooldown)]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", 12)
		h.add_child(l)
		var del := Button.new()
		del.text = "✕"
		del.custom_minimum_size = Vector2(28, 24)
		del.pressed.connect(func() -> void:
			btns.remove_at(idx)
			_sync_ui())
		h.add_child(del)

	for c: Node in _rule_list.get_children(): c.queue_free()
	var rules: Array = _preset.rules
	for idx in rules.size():
		var r: Dictionary = rules[idx]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.85), Color("c68cff", 0.35), 1, 7, 10, 6))
		_rule_list.add_child(row)
		var h := HBoxContainer.new()
		row.add_child(h)
		var l := Label.new()
		l.text = "#%d  [%s%s] → 조건:%s → 액션:%s (%.1f)" % [
			idx + 1, String(r.event), ("(" + String(r.event_param) + ")") if String(r.event_param) != "" else "",
			String(r.condition), String(r.action), float(r.action_value)
		]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 12)
		h.add_child(l)
		var del := Button.new()
		del.text = "삭제"
		del.custom_minimum_size = Vector2(54, 26)
		LobbyTheme.style_button(del, Color("3b1622"), Color("ff5c77"), Color.WHITE, 6, 11)
		del.pressed.connect(func() -> void:
			rules.remove_at(idx)
			_sync_ui())
		h.add_child(del)

func _on_add_button() -> void:
	var btns: Array = _preset.buttons
	if btns.size() >= Workshop.MAX_BUTTONS:
		_status_lbl.text = "커스텀 버튼은 최대 %d개까지 추가할 수 있습니다." % Workshop.MAX_BUTTONS
		return
	var lbl := _new_btn_label.text.strip_edges()
	if lbl == "": lbl = "스킬 %d" % (btns.size() + 1)
	btns.append({"id": "btn_%d" % (btns.size() + 1), "label": lbl, "cooldown": float(_new_btn_cd.value), "color": "7ce8ff"})
	_new_btn_label.text = ""
	_status_lbl.text = "커스텀 버튼 [%s] 추가 완료!" % lbl
	_sync_ui()

func _on_add_rule() -> void:
	var rules: Array = _preset.rules
	if rules.size() >= Workshop.MAX_RULES:
		_status_lbl.text = "규칙은 최대 %d개까지 추가할 수 있습니다." % Workshop.MAX_RULES
		return
	var ev := String(Workshop.EVENTS[_ev_opt.selected].id)
	var ev_param := ""
	if ev == "on_button":
		var btns: Array = _preset.buttons
		ev_param = String(btns[0].id) if not btns.is_empty() else "btn_1"
	elif ev == "periodic":
		ev_param = "10"
	var cond := String(Workshop.CONDITIONS[_cond_opt.selected].id)
	var act := String(Workshop.ACTIONS[_act_opt.selected].id)
	rules.append({
		"event": ev, "event_param": ev_param,
		"condition": cond, "cond_value": 50.0 if cond == "hp_below" else 10.0,
		"action": act, "action_value": float(_act_val.value), "action_text": "워크샵 발동!",
	})
	_status_lbl.text = "새 ECA 규칙이 추가되었습니다!"
	_sync_ui()
