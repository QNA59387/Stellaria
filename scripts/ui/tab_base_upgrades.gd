extends Control
## Tab 0: 16 Permanent Base Performance Upgrades + Random Coin/Ticket Draw + Legal Probability Disclosure.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const BaseUpgrades = preload("res://scripts/meta/base_upgrades.gd")
const Badges = preload("res://scripts/meta/badges.gd")

signal meta_changed

var _grid: GridContainer
var _coin_btn: Button
var _ticket_btn: Button
var _status_lbl: Label
var _summary_lbl: Label
var _prob_modal: PanelContainer
var _prob_list: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var root_row := HBoxContainer.new()
	root_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_row.offset_left = 26
	root_row.offset_right = -26
	root_row.offset_top = 12
	root_row.offset_bottom = -12
	root_row.add_theme_constant_override("separation", 18)
	add_child(root_row)

	# Left: 4x4 grid of all 16 Base Upgrades
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	root_row.add_child(left)

	var head := Label.new()
	head.text = "기본 성능 업그레이드 (16종 · 영구 적용)"
	head.add_theme_font_override("font", Fonts.ui_bold())
	head.add_theme_font_size_override("font_size", 20)
	head.add_theme_color_override("font_color", pal.text)
	left.add_child(head)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	left.add_child(_grid)

	# Right: Random draw & Probability disclosure card
	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(310, 0)
	right.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.94), Color(pal.accent, 0.65), 2, 12, 16, 16))
	root_row.add_child(right)

	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 12)
	right.add_child(rcol)

	var rtitle := Label.new()
	rtitle.text = "무작위 기본 강화"
	rtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rtitle.add_theme_font_override("font", Fonts.ui_bold())
	rtitle.add_theme_font_size_override("font_size", 22)
	rtitle.add_theme_color_override("font_color", pal.accent2)
	rcol.add_child(rtitle)

	var rdesc := Label.new()
	rdesc.text = "최대 레벨에 도달하지 않은 16종 중 1종이 균등 확률로 +1 강화됩니다.\n원하는 능력치 지정 구매는 [상점 → 지정 강화]에서 가능합니다."
	rdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rdesc.add_theme_font_size_override("font_size", 14)
	rdesc.add_theme_color_override("font_color", Color(0.82, 0.85, 0.95))
	rcol.add_child(rdesc)

	_summary_lbl = Label.new()
	_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_summary_lbl.add_theme_font_size_override("font_size", 16)
	_summary_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	rcol.add_child(_summary_lbl)

	_coin_btn = Button.new()
	_coin_btn.custom_minimum_size = Vector2(0, 52)
	LobbyTheme.style_button(_coin_btn, Color(pal.accent, 0.35), pal.accent, Color.WHITE, 10, 17)
	_coin_btn.pressed.connect(_on_draw_coin)
	rcol.add_child(_coin_btn)

	_ticket_btn = Button.new()
	_ticket_btn.custom_minimum_size = Vector2(0, 46)
	LobbyTheme.style_button(_ticket_btn, Color("2e204f"), Color("ff9e5e"), Color("ffe5c4"), 10, 16)
	_ticket_btn.pressed.connect(_on_draw_ticket)
	rcol.add_child(_ticket_btn)

	var prob_btn := Button.new()
	prob_btn.text = "확률 공개 표 보기"
	prob_btn.custom_minimum_size = Vector2(0, 40)
	LobbyTheme.style_button(prob_btn, Color(pal.bg, 0.9), Color(pal.accent2, 0.7), pal.accent2, 8, 15)
	prob_btn.pressed.connect(_open_prob_modal)
	rcol.add_child(prob_btn)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	rcol.add_child(_status_lbl)

	# Legal Probability Disclosure Modal (hidden by default)
	_prob_modal = PanelContainer.new()
	_prob_modal.visible = false
	_prob_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prob_modal.custom_minimum_size = Vector2(620, 440)
	_prob_modal.offset_left = -310
	_prob_modal.offset_right = 310
	_prob_modal.offset_top = -220
	_prob_modal.offset_bottom = 220
	_prob_modal.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), pal.accent2, 2, 14, 18, 14))
	add_child(_prob_modal)

	var mcol := VBoxContainer.new()
	mcol.add_theme_constant_override("separation", 8)
	_prob_modal.add_child(mcol)
	var mtitle := Label.new()
	mtitle.text = "무작위 기본 강화 확률 표 (법정 확률 공개)"
	mtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mtitle.add_theme_font_override("font", Fonts.ui_bold())
	mtitle.add_theme_font_size_override("font_size", 18)
	mtitle.add_theme_color_override("font_color", pal.accent2)
	mcol.add_child(mtitle)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mcol.add_child(scroll)
	_prob_list = VBoxContainer.new()
	_prob_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prob_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_prob_list)

	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(180, 38)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 15)
	close_btn.pressed.connect(func() -> void: _prob_modal.hide())
	mcol.add_child(close_btn)

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	for c: Node in _grid.get_children(): c.queue_free()
	for entry: Dictionary in BaseUpgrades.UPGRADES:
		var id := String(entry.id)
		var lv := BaseUpgrades.level_of(App.profile, id)
		var cap := int(entry.cap)
		var maxed := lv >= cap
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.tooltip_text = "%s\n현재 %s (최대 Lv.%d)" % [String(entry.desc), BaseUpgrades.format_value(entry, lv), cap]
		var border := Color("52f497") if maxed else (Color(pal.accent2, 0.7) if lv > 0 else Color(pal.accent, 0.35))
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.88), border, 2 if lv > 0 else 1, 8, 10, 8))
		_grid.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		card.add_child(col)
		var top := HBoxContainer.new()
		col.add_child(top)
		var nlbl := Label.new()
		nlbl.text = String(entry.name)
		nlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nlbl.add_theme_font_override("font", Fonts.ui_bold())
		nlbl.add_theme_font_size_override("font_size", 15)
		nlbl.add_theme_color_override("font_color", Color.WHITE)
		top.add_child(nlbl)
		var lvlbl := Label.new()
		lvlbl.text = "MAX" if maxed else "Lv.%d/%d" % [lv, cap]
		lvlbl.add_theme_font_size_override("font_size", 13)
		lvlbl.add_theme_color_override("font_color", Color("52f497") if maxed else Color("ffdf7a"))
		top.add_child(lvlbl)
		var vlbl := Label.new()
		vlbl.text = BaseUpgrades.format_value(entry, lv)
		vlbl.add_theme_font_override("font", Fonts.ui_bold())
		vlbl.add_theme_font_size_override("font_size", 17)
		vlbl.add_theme_color_override("font_color", pal.accent2 if lv > 0 else Color(0.6, 0.65, 0.78))
		col.add_child(vlbl)
		var bar := ProgressBar.new()
		bar.max_value = float(cap)
		bar.value = float(lv)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		col.add_child(bar)

	var total := BaseUpgrades.total_levels(App.profile)
	var max_t := BaseUpgrades.max_total_levels()
	_summary_lbl.text = "총 강화 단계: %d / %d" % [total, max_t]
	var cost := BaseUpgrades.random_coin_cost(App.profile)
	var coins := int(App.profile.get("coins", 0))
	var tickets := int(App.profile.get("tickets", 0))
	var done := BaseUpgrades.eligible_ids(App.profile).is_empty()
	_coin_btn.text = "모두 최대 레벨" if done else "코인 무작위 강화 (%s 코인)" % Badges.with_commas(cost)
	_coin_btn.disabled = done or coins < cost
	_ticket_btn.text = "뽑기권 사용 (보유 %d장)" % tickets
	_ticket_btn.disabled = done or tickets <= 0

func _on_draw_coin() -> void:
	var res := BaseUpgrades.draw_random(App.profile, false)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "[%s] Lv.%d 달성!" % [String(res.name), int(res.level)]
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_draw_ticket() -> void:
	var res := BaseUpgrades.draw_random(App.profile, true)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "뽑기권으로 [%s] Lv.%d 달성!" % [String(res.name), int(res.level)]
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _open_prob_modal() -> void:
	for c: Node in _prob_list.get_children(): c.queue_free()
	for row: Dictionary in BaseUpgrades.probabilities(App.profile):
		var h := HBoxContainer.new()
		_prob_list.add_child(h)
		var l1 := Label.new()
		l1.text = "%s (Lv.%d/%d)" % [String(row.name), int(row.level), int(row.cap)]
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.add_theme_font_size_override("font_size", 15)
		h.add_child(l1)
		var l2 := Label.new()
		l2.text = "%.2f%%" % (float(row.prob) * 100.0)
		l2.add_theme_font_override("font", Fonts.ui_bold())
		l2.add_theme_font_size_override("font_size", 15)
		l2.add_theme_color_override("font_color", Color("7dffb0") if float(row.prob) > 0.0 else Color(0.55, 0.58, 0.65))
		h.add_child(l2)
	_prob_modal.show()
