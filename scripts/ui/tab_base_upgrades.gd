extends Control
## Tab 0: 5x5 Adjacent-Unlock Permanent Base Performance Grid.
## - Center (#13 공격력) starts owned (Red, Lv.1).
## - Red = Owned (lv >= 1), Orange = Frontier (lv == 0, adjacent to Red — drawable & direct-buyable),
##   Dim/White = Locked (must unlock an adjacent tile first).
## - Tile #3 unlocks special ship [노바 코어] on Lv.1 and levels it up exclusively on Lv.2..31.
## - Full-tile hover tooltip (all inner children use MOUSE_FILTER_IGNORE) shows description & next-level gain.
## - Clicking any Red/Orange tile selects it for direct targeted Gem upgrade right inside this tab.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const BaseUpgrades = preload("res://scripts/meta/base_upgrades.gd")
const Badges = preload("res://scripts/meta/badges.gd")

signal meta_changed

var _grid: GridContainer
var _coin_btn: Button
var _ticket_btn: Button
var _direct_box: PanelContainer
var _direct_title: Label
var _direct_desc: Label
var _direct_stat: Label
var _direct_buy_btn: Button
var _status_lbl: Label
var _summary_lbl: Label
var _prob_modal: PanelContainer
var _prob_list: VBoxContainer
var _selected_id := BaseUpgrades.CENTER_ID

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var root_row := HBoxContainer.new()
	root_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_row.offset_left = 24
	root_row.offset_right = -24
	root_row.offset_top = 10
	root_row.offset_bottom = -10
	root_row.add_theme_constant_override("separation", 16)
	add_child(root_row)

	# Left: 5x5 Adjacent-Unlock Grid
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	root_row.add_child(left)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 12)
	left.add_child(head_row)

	var head := Label.new()
	head.text = "기본 강화 매트릭스 (5×5 인접 해금 · 영구 적용)"
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_font_override("font", Fonts.ui_bold())
	head.add_theme_font_size_override("font_size", 19)
	head.add_theme_color_override("font_color", pal.text)
	head_row.add_child(head)

	var legend := Label.new()
	legend.text = "■ 보유(강화 가능)  ■ 인접 후보(뽑기 가능)  ■ 미개방  ★ #3 노바 코어"
	legend.add_theme_font_size_override("font_size", 12)
	legend.add_theme_color_override("font_color", Color("d2dcff"))
	head_row.add_child(legend)

	_grid = GridContainer.new()
	_grid.columns = BaseUpgrades.GRID_SIZE
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	left.add_child(_grid)

	# Right: Random Draw + Direct Targeted Gem Upgrade + Legal Probabilities
	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(328, 0)
	right.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.94), Color(pal.accent, 0.65), 2, 12, 14, 12))
	root_row.add_child(right)

	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 9)
	right.add_child(rcol)

	var rtitle := Label.new()
	rtitle.text = "기본 강화 제어"
	rtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rtitle.add_theme_font_override("font", Fonts.ui_bold())
	rtitle.add_theme_font_size_override("font_size", 20)
	rtitle.add_theme_color_override("font_color", pal.accent2)
	rcol.add_child(rtitle)

	var rdesc := Label.new()
	rdesc.text = "중앙(#13 공격력)에서 상하좌우로 뻗어 나갑니다.\n빨간(보유)·주황(인접) 칸만 무작위 뽑기 및 보석 지정 강화 대상이 됩니다."
	rdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rdesc.add_theme_font_size_override("font_size", 12)
	rdesc.add_theme_color_override("font_color", Color(0.82, 0.86, 0.96))
	rcol.add_child(rdesc)

	_summary_lbl = Label.new()
	_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_summary_lbl.add_theme_font_size_override("font_size", 15)
	_summary_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	rcol.add_child(_summary_lbl)

	_coin_btn = Button.new()
	_coin_btn.custom_minimum_size = Vector2(0, 44)
	LobbyTheme.style_button(_coin_btn, Color(pal.accent, 0.38), pal.accent, Color.WHITE, 10, 15)
	_coin_btn.pressed.connect(_on_draw_coin)
	rcol.add_child(_coin_btn)

	_ticket_btn = Button.new()
	_ticket_btn.custom_minimum_size = Vector2(0, 40)
	LobbyTheme.style_button(_ticket_btn, Color("2e204f"), Color("ff9e5e"), Color("ffe5c4"), 10, 14)
	_ticket_btn.pressed.connect(_on_draw_ticket)
	rcol.add_child(_ticket_btn)

	# Selected tile detail + Direct Gem Upgrade box (right inside Base Upgrades tab!)
	_direct_box = PanelContainer.new()
	_direct_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_direct_box.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.85), Color("ff9b4a", 0.65), 1, 10, 12, 10))
	rcol.add_child(_direct_box)

	var dcol := VBoxContainer.new()
	dcol.add_theme_constant_override("separation", 6)
	_direct_box.add_child(dcol)

	var dtag := Label.new()
	dtag.text = "선택한 칸 지정 강화 (보석 ★)"
	dtag.add_theme_font_override("font", Fonts.ui_bold())
	dtag.add_theme_font_size_override("font_size", 13)
	dtag.add_theme_color_override("font_color", Color("ffb86b"))
	dcol.add_child(dtag)

	_direct_title = Label.new()
	_direct_title.add_theme_font_override("font", Fonts.ui_bold())
	_direct_title.add_theme_font_size_override("font_size", 17)
	_direct_title.add_theme_color_override("font_color", Color.WHITE)
	dcol.add_child(_direct_title)

	_direct_stat = Label.new()
	_direct_stat.add_theme_font_override("font", Fonts.ui_bold())
	_direct_stat.add_theme_font_size_override("font_size", 14)
	_direct_stat.add_theme_color_override("font_color", Color("7dffb0"))
	dcol.add_child(_direct_stat)

	_direct_desc = Label.new()
	_direct_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_direct_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_direct_desc.add_theme_font_size_override("font_size", 12)
	_direct_desc.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	dcol.add_child(_direct_desc)

	_direct_buy_btn = Button.new()
	_direct_buy_btn.custom_minimum_size = Vector2(0, 40)
	LobbyTheme.style_button(_direct_buy_btn, Color("203c58"), Color("7ce8ff"), Color.WHITE, 9, 14)
	_direct_buy_btn.pressed.connect(_on_buy_selected)
	dcol.add_child(_direct_buy_btn)

	var prob_btn := Button.new()
	prob_btn.text = "현재 뽑기 확률 표 보기 (법정 공개)"
	prob_btn.custom_minimum_size = Vector2(0, 34)
	LobbyTheme.style_button(prob_btn, Color(pal.bg, 0.9), Color(pal.accent2, 0.7), pal.accent2, 8, 13)
	prob_btn.pressed.connect(_open_prob_modal)
	rcol.add_child(prob_btn)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	rcol.add_child(_status_lbl)

	# Legal Probability Disclosure Modal
	_prob_modal = PanelContainer.new()
	_prob_modal.visible = false
	_prob_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prob_modal.custom_minimum_size = Vector2(640, 460)
	_prob_modal.offset_left = -320
	_prob_modal.offset_right = 320
	_prob_modal.offset_top = -230
	_prob_modal.offset_bottom = 230
	_prob_modal.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), pal.accent2, 2, 14, 18, 14))
	add_child(_prob_modal)

	var mcol := VBoxContainer.new()
	mcol.add_theme_constant_override("separation", 8)
	_prob_modal.add_child(mcol)
	var mtitle := Label.new()
	mtitle.text = "5×5 기본 강화 뽑기 확률 표 (인접 해금 기준 · 법정 공개)"
	mtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mtitle.add_theme_font_override("font", Fonts.ui_bold())
	mtitle.add_theme_font_size_override("font_size", 17)
	mtitle.add_theme_color_override("font_color", pal.accent2)
	mcol.add_child(mtitle)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mcol.add_child(scroll)
	_prob_list = VBoxContainer.new()
	_prob_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prob_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_prob_list)

	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(180, 36)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 15)
	close_btn.pressed.connect(func() -> void: _prob_modal.hide())
	mcol.add_child(close_btn)

func refresh() -> void:
	BaseUpgrades.ensure(App.profile)
	var pal := LobbyTheme.palette(App.profile)
	for c: Node in _grid.get_children(): c.queue_free()

	for entry: Dictionary in BaseUpgrades.UPGRADES:
		var id := String(entry.id)
		var slot := int(entry.slot)
		var lv := BaseUpgrades.level_of(App.profile, id)
		var cap := int(entry.cap)
		var maxed := lv >= cap
		var st := BaseUpgrades.tile_state(App.profile, id)
		var is_special := (id == BaseUpgrades.SPECIAL_SHIP_TILE_ID)
		var is_sel := (id == _selected_id)

		# Color coding matching user's 5x5 Paint diagram:
		# Owned = Red/Crimson, Frontier = Orange/Amber, Locked = Slate/White, Selected = bright white rim, #3 = Gold tint
		var bg := Color(0.11, 0.13, 0.20, 0.85)
		var border := Color(0.45, 0.50, 0.62, 0.45)
		if st == "owned":
			bg = Color(0.38, 0.12, 0.16, 0.92) if not is_special else Color(0.36, 0.24, 0.08, 0.95)
			border = Color("52f497") if maxed else (Color("ffdf6b") if is_special else Color("ff5c72"))
		elif st == "frontier":
			bg = Color(0.34, 0.21, 0.08, 0.90)
			border = Color("ffdf6b") if is_special else Color("ffa84a")
		elif is_special:
			bg = Color(0.19, 0.16, 0.10, 0.86)
			border = Color("ffd26a", 0.55)
		if is_sel:
			border = Color.WHITE

		var tile := Button.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.focus_mode = Control.FOCUS_NONE
		var cur_txt := BaseUpgrades.format_value(entry, lv)
		var next_txt := BaseUpgrades.format_next_delta(entry, lv)
		var state_kr := "보유 중 (강화 가능)" if st == "owned" else ("인접 개방 (뽑기/구매 가능)" if st == "frontier" else "미개방 (인접한 빨간 칸 필요)")
		tile.tooltip_text = "#%d %s [%s]\n%s\n현재: %s (Lv.%d/%d)\n다음 레벨 증가: %s" % [
			slot, String(entry.name), state_kr, String(entry.desc), cur_txt, lv, cap, next_txt
		]
		var sb := LobbyTheme.box(bg, border, 3 if is_sel else (2 if st != "locked" else 1), 8, 8, 6)
		var sb_hover := LobbyTheme.box(bg.lightened(0.12), Color.WHITE, 2, 8, 8, 6)
		tile.add_theme_stylebox_override("normal", sb)
		tile.add_theme_stylebox_override("hover", sb_hover)
		tile.add_theme_stylebox_override("pressed", sb_hover)
		tile.pressed.connect(func() -> void:
			_selected_id = id
			refresh()
		)
		_grid.add_child(tile)

		# Inner content — EVERY child sets MOUSE_FILTER_IGNORE so tooltip & click work across 100% of the tile!
		var col := VBoxContainer.new()
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 8
		col.offset_right = -8
		col.offset_top = 6
		col.offset_bottom = -6
		col.add_theme_constant_override("separation", 2)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(col)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(top)

		var slot_lbl := Label.new()
		slot_lbl.text = "#%d" % slot
		slot_lbl.add_theme_font_size_override("font_size", 11)
		slot_lbl.add_theme_color_override("font_color", Color("ffd26a") if is_special else Color(0.75, 0.80, 0.92, 0.8))
		slot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(slot_lbl)

		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(spacer)

		var lvlbl := Label.new()
		lvlbl.text = "MAX" if maxed else ("잠김" if st == "locked" else ("후보" if st == "frontier" else "Lv.%d" % lv))
		lvlbl.add_theme_font_override("font", Fonts.ui_bold())
		lvlbl.add_theme_font_size_override("font_size", 11)
		lvlbl.add_theme_color_override("font_color", Color("52f497") if maxed else (Color("ff9e9e") if st == "owned" else (Color("ffc270") if st == "frontier" else Color(0.58, 0.62, 0.72))))
		lvlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(lvlbl)

		var nlbl := Label.new()
		nlbl.text = String(entry.name)
		nlbl.add_theme_font_override("font", Fonts.ui_bold())
		nlbl.add_theme_font_size_override("font_size", 13)
		nlbl.add_theme_color_override("font_color", Color("ffe680") if is_special else (Color.WHITE if st != "locked" else Color(0.68, 0.72, 0.82)))
		nlbl.clip_text = true
		nlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(nlbl)

		var vlbl := Label.new()
		vlbl.text = cur_txt if lv > 0 else ("다음 %s" % next_txt)
		vlbl.add_theme_font_override("font", Fonts.ui_bold())
		vlbl.add_theme_font_size_override("font_size", 13)
		vlbl.add_theme_color_override("font_color", Color("7dffb0") if lv > 0 else (Color("ffd08a") if st == "frontier" else Color(0.52, 0.56, 0.66)))
		vlbl.clip_text = true
		vlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(vlbl)

		var bar := ProgressBar.new()
		bar.max_value = float(cap)
		bar.value = float(lv)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 5)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(bar)

	var total := BaseUpgrades.total_levels(App.profile)
	var max_t := BaseUpgrades.max_total_levels()
	var elig := BaseUpgrades.eligible_ids(App.profile)
	_summary_lbl.text = "총 강화 %d / %d  ·  뽑기 후보 %d칸" % [total, max_t, elig.size()]
	var cost := BaseUpgrades.random_coin_cost(App.profile)
	var coins := int(App.profile.get("coins", 0))
	var tickets := int(App.profile.get("tickets", 0))
	var done := elig.is_empty()
	_coin_btn.text = "모두 최대 레벨" if done else "코인 무작위 강화 (%s 코인)" % Badges.with_commas(cost)
	_coin_btn.disabled = done or coins < cost
	_ticket_btn.text = "뽑기권 사용 (보유 %d장)" % tickets
	_ticket_btn.disabled = done or tickets <= 0

	_refresh_selected_panel()

func _refresh_selected_panel() -> void:
	var entry := BaseUpgrades.by_id(_selected_id)
	if entry.is_empty():
		entry = BaseUpgrades.by_id(BaseUpgrades.CENTER_ID)
		_selected_id = BaseUpgrades.CENTER_ID
	var id := String(entry.id)
	var lv := BaseUpgrades.level_of(App.profile, id)
	var cap := int(entry.cap)
	var st := BaseUpgrades.tile_state(App.profile, id)
	_direct_title.text = "#%d %s (Lv.%d/%d)" % [int(entry.slot), String(entry.name), lv, cap]
	var cur := BaseUpgrades.format_value(entry, lv)
	var nxt := BaseUpgrades.format_next_delta(entry, lv)
	_direct_stat.text = "현재 %s  →  다음 %s" % [cur, nxt]
	_direct_desc.text = String(entry.desc)
	var gcost := BaseUpgrades.targeted_gem_cost(App.profile, id)
	var gems := int(App.profile.get("gems", 0))
	if lv >= cap:
		_direct_buy_btn.text = "최대 레벨 달성"
		_direct_buy_btn.disabled = true
	elif st == "locked":
		_direct_buy_btn.text = "인접 칸을 먼저 해금하세요"
		_direct_buy_btn.disabled = true
	else:
		_direct_buy_btn.text = "지정 강화 (%d 보석 ★)" % gcost
		_direct_buy_btn.disabled = gems < gcost

func _on_draw_coin() -> void:
	var res := BaseUpgrades.draw_random(App.profile, false, null, App.pc_mode)
	if bool(res.ok):
		_selected_id = String(res.id)
		App.save_meta()
		_status_lbl.text = _format_draw_status(res, false)
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_draw_ticket() -> void:
	var res := BaseUpgrades.draw_random(App.profile, true, null, App.pc_mode)
	if bool(res.ok):
		_selected_id = String(res.id)
		App.save_meta()
		_status_lbl.text = _format_draw_status(res, true)
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_buy_selected() -> void:
	var res := BaseUpgrades.buy_targeted(App.profile, _selected_id, 0, App.pc_mode)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "보석 지정 강화! [%s] Lv.%d 달성!" % [String(res.name), int(res.level)]
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _format_draw_status(res: Dictionary, via_ticket: bool) -> String:
	var prefix := "뽑기권: " if via_ticket else ""
	var sp: Dictionary = res.get("special", {})
	if String(sp.get("unlocked_ship", "")) != "":
		return "%s★ 특수 기체 [노바 코어] 해금 완료!" % prefix
	if int(sp.get("ship_level", 0)) > 0:
		return "%s★ [노바 코어] 기체 Lv.%d 달성!" % [prefix, int(sp.ship_level)]
	return "%s[%s] Lv.%d 달성!" % [prefix, String(res.name), int(res.level)]

func _open_prob_modal() -> void:
	for c: Node in _prob_list.get_children(): c.queue_free()
	for row: Dictionary in BaseUpgrades.probabilities(App.profile):
		var h := HBoxContainer.new()
		_prob_list.add_child(h)
		var st := String(row.state)
		var tag := "[보유]" if st == "owned" else ("[후보]" if st == "frontier" else "[잠김]")
		var l1 := Label.new()
		l1.text = "#%02d %s %s (Lv.%d/%d)" % [int(row.slot), tag, String(row.name), int(row.level), int(row.cap)]
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.add_theme_font_size_override("font_size", 14)
		l1.add_theme_color_override("font_color", Color.WHITE if st != "locked" else Color(0.55, 0.58, 0.66))
		h.add_child(l1)
		var l2 := Label.new()
		l2.text = "%.2f%%" % (float(row.prob) * 100.0)
		l2.add_theme_font_override("font", Fonts.ui_bold())
		l2.add_theme_font_size_override("font_size", 14)
		l2.add_theme_color_override("font_color", Color("7dffb0") if float(row.prob) > 0.0 else Color(0.50, 0.54, 0.62))
		h.add_child(l2)
	_prob_modal.show()
