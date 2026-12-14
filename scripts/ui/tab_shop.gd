extends Control
## Tab 4: Shop — 4 sub-tabs:
## (0) Daily Shop (6 date-seeded slots, guaranteed 50% off, coin & gem items)
## (1) Targeted Base Upgrades (gem shop)
## (2) Theme Cosmetics (5 UI themes with live preview & apply)
## (3) PC Free Daily Rewards (free daily Nether-Star gems + 2x Ship XP boost)

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const DailyShop = preload("res://scripts/meta/daily_shop.gd")
const BaseUpgrades = preload("res://scripts/meta/base_upgrades.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const Badges = preload("res://scripts/meta/badges.gd")

signal meta_changed
signal palette_changed

var _subtab := 0
var _sub_row: HBoxContainer
var _body: Control
var _status_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func open_subtab(idx: int) -> void:
	_subtab = clampi(idx, 0, 3)
	refresh()

func _build() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 26
	col.offset_right = -26
	col.offset_top = 10
	col.offset_bottom = -10
	col.add_theme_constant_override("separation", 10)
	add_child(col)

	_sub_row = HBoxContainer.new()
	_sub_row.add_theme_constant_override("separation", 8)
	col.add_child(_sub_row)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_body)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	col.add_child(_status_lbl)

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	for c: Node in _sub_row.get_children(): c.queue_free()
	var names := ["일일 상점 (50% 특가)", "지정 기본 강화 (보석)", "UI 테마 꾸미기", "PC 무료 일일 보상"]
	for i in names.size():
		var btn := Button.new()
		btn.text = names[i]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		var sel := i == _subtab
		LobbyTheme.style_button(btn, Color(pal.accent, 0.45 if sel else 0.14), pal.accent2 if sel else Color(pal.accent, 0.4), Color.WHITE, 9, 15)
		btn.pressed.connect(func() -> void:
			_subtab = i
			_status_lbl.text = ""
			refresh())
		_sub_row.add_child(btn)

	for c: Node in _body.get_children(): c.queue_free()
	match _subtab:
		0: _build_daily(pal)
		1: _build_targeted(pal)
		2: _build_themes(pal)
		3: _build_daily_rewards(pal)

func _build_daily(pal: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_body.add_child(grid)
	var items := DailyShop.daily_items(App.profile)
	for item: Dictionary in items:
		var slot := int(item.slot)
		var disc := int(item.discount)
		var bought := bool(item.bought)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bd: Color = Color("ff5c77") if disc >= 50 else (Color(pal.accent2) if disc > 0 else Color(pal.accent, 0.45))
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), bd, 2 if disc >= 50 else 1, 10, 14, 12))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var top := HBoxContainer.new()
		v.add_child(top)
		var tag := Label.new()
		tag.text = "🔥 50% 특가!" if disc >= 50 else ("-%d%% 할인" % disc if disc > 0 else "정가")
		tag.add_theme_font_override("font", Fonts.ui_bold())
		tag.add_theme_font_size_override("font_size", 13)
		tag.add_theme_color_override("font_color", Color("ff6c90") if disc >= 50 else Color("ffdf7a"))
		top.add_child(tag)
		var title := Label.new()
		title.text = String(item.title)
		title.add_theme_font_override("font", Fonts.ui_bold())
		title.add_theme_font_size_override("font_size", 18)
		title.add_theme_color_override("font_color", Color.WHITE)
		v.add_child(title)
		var desc := Label.new()
		desc.text = String(item.desc)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", Color(0.84, 0.87, 0.95))
		v.add_child(desc)
		var cur := String(item.currency)
		var price := int(item.price)
		var can_pay := int(App.profile.get(cur, 0)) >= price
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 40)
		var unit := "코인" if cur == "coins" else "보석 ★"
		btn.text = "구매 완료" if bought else "%s %s" % [Badges.with_commas(price), unit]
		btn.disabled = bought or not can_pay
		var b_bd := Color("f6c343") if cur == "coins" else Color("8fd8ff")
		LobbyTheme.style_button(btn, Color(b_bd, 0.25), b_bd, Color.WHITE, 8, 15)
		btn.pressed.connect(func() -> void:
			var res := DailyShop.buy_daily(App.profile, slot)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 구매 완료!" % String(item.title)
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		v.add_child(btn)

func _build_targeted(pal: Dictionary) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var gems := int(App.profile.get("gems", 0))
	for entry: Dictionary in BaseUpgrades.UPGRADES:
		var id := String(entry.id)
		var lv := BaseUpgrades.level_of(App.profile, id)
		var cap := int(entry.cap)
		var cost := BaseUpgrades.targeted_gem_cost(App.profile, id)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.9), Color(pal.accent2, 0.45), 1, 8, 10, 8))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var lbl := Label.new()
		lbl.text = "%s  (Lv.%d/%d)" % [String(entry.name), lv, cap]
		lbl.add_theme_font_override("font", Fonts.ui_bold())
		lbl.add_theme_font_size_override("font_size", 14)
		v.add_child(lbl)
		var cur_lbl := Label.new()
		cur_lbl.text = "현재: " + BaseUpgrades.format_value(entry, lv)
		cur_lbl.add_theme_font_size_override("font_size", 13)
		cur_lbl.add_theme_color_override("font_color", pal.accent2)
		v.add_child(cur_lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 34)
		btn.text = "MAX" if lv >= cap else "보석 %d★" % cost
		btn.disabled = lv >= cap or gems < cost
		LobbyTheme.style_button(btn, Color("1d244a"), Color("8fd8ff"), Color.WHITE, 7, 14)
		btn.pressed.connect(func() -> void:
			var res := BaseUpgrades.buy_targeted(App.profile, id)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 지정 강화 Lv.%d 완료!" % [String(entry.name), int(res.level)]
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		v.add_child(btn)

func _build_themes(pal: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_body.add_child(grid)
	var active_id := String(App.profile.get("active_theme", "cyber_violet"))
	for t: Dictionary in DailyShop.THEMES:
		var tid := String(t.id)
		var owned := DailyShop.owns_theme(App.profile, tid)
		var equipped := tid == active_id
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(t.panel, 0.94), t.accent if equipped else Color(t.accent, 0.5), 3 if equipped else 1, 10, 14, 12))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var swatch := HBoxContainer.new()
		swatch.add_theme_constant_override("separation", 6)
		v.add_child(swatch)
		for col: Color in [t.bg, t.panel, t.accent, t.accent2]:
			var cr := ColorRect.new()
			cr.color = col
			cr.custom_minimum_size = Vector2(26, 16)
			swatch.add_child(cr)
		var name_l := Label.new()
		name_l.text = String(t.name)
		name_l.add_theme_font_override("font", Fonts.ui_bold())
		name_l.add_theme_font_size_override("font_size", 18)
		name_l.add_theme_color_override("font_color", t.text)
		v.add_child(name_l)
		var desc_l := Label.new()
		desc_l.text = String(t.desc)
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_l.add_theme_font_size_override("font_size", 13)
		v.add_child(desc_l)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = "적용 중" if equipped else ("적용하기" if owned else "보석 %d★ 구매" % int(t.gems))
		btn.disabled = equipped or (not owned and int(App.profile.get("gems", 0)) < int(t.gems))
		LobbyTheme.style_button(btn, Color(t.accent, 0.35), t.accent2, Color.WHITE, 8, 15)
		btn.pressed.connect(func() -> void:
			var res := DailyShop.buy_or_equip_theme(App.profile, tid)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 테마 적용 완료!" % String(t.name)
				refresh()
				meta_changed.emit()
				palette_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		v.add_child(btn)

func _build_daily_rewards(pal: Dictionary) -> void:
	var dr := Economy.sync_daily_rewards(App.profile)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	_body.add_child(row)

	# Card 1: Free Daily Nether-Star Gems (PC ad-free + 1.5x PC bonus)
	var c1 := PanelContainer.new()
	c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c1.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), Color("8fd8ff"), 2, 12, 20, 18))
	row.add_child(c1)
	var v1 := VBoxContainer.new()
	v1.add_theme_constant_override("separation", 12)
	c1.add_child(v1)
	var h1 := Label.new()
	h1.text = "일일 무료 네더의 별 보석 (PC 혜택 ×1.5)"
	h1.add_theme_font_override("font", Fonts.ui_bold())
	h1.add_theme_font_size_override("font_size", 20)
	h1.add_theme_color_override("font_color", Color("b4ecff"))
	v1.add_child(h1)
	var gem_amt := Economy.scale_gems(Economy.DAILY_FREE_GEMS, App.pc_mode)
	var d1 := Label.new()
	d1.text = "PC 버전에서는 광고 없이 매일 %d★ 보석을 무료로 수령할 수 있습니다.\n또한 상자·업적·계정 레벨 보석 획득량이 1.5배로 적용됩니다." % gem_amt
	d1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d1.add_theme_font_size_override("font_size", 15)
	v1.add_child(d1)
	var b1 := Button.new()
	b1.custom_minimum_size = Vector2(0, 50)
	var claimed := bool(dr.get("gems_claimed", false))
	b1.text = "오늘 수령 완료" if claimed else "무료 보석 +%d★ 받기" % gem_amt
	b1.disabled = claimed
	LobbyTheme.style_button(b1, Color("203060"), Color("8fd8ff"), Color.WHITE, 10, 17)
	b1.pressed.connect(func() -> void:
		var res := Economy.claim_daily_free_gems(App.profile, App.pc_mode)
		if bool(res.ok):
			App.save_meta()
			_status_lbl.text = "네더의 별 보석 +%d★ 수령 완료!" % int(res.gems)
			refresh()
			meta_changed.emit())
	v1.add_child(b1)

	# Card 2: Free 2x Ship XP Boost (2/day on PC)
	var c2 := PanelContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), Color("ffdf7a"), 2, 12, 20, 18))
	row.add_child(c2)
	var v2 := VBoxContainer.new()
	v2.add_theme_constant_override("separation", 12)
	c2.add_child(v2)
	var h2 := Label.new()
	h2.text = "다음 판 기체 경험치 2배 부스트"
	h2.add_theme_font_override("font", Fonts.ui_bold())
	h2.add_theme_font_size_override("font_size", 20)
	h2.add_theme_color_override("font_color", Color("ffdf7a"))
	v2.add_child(h2)
	var charges := int(dr.get("xp_charges", 0))
	var active := bool(dr.get("xp_active", false))
	var d2 := Label.new()
	d2.text = "다음 싱글 출격 종료 시 기체 경험치를 2배로 획득합니다.\n기체 Lv.10(시작 강화 4)과 Lv.20(시작 강화 5) 달성에 큰 도움이 됩니다.\n오늘 남은 횟수: %d / %d" % [charges, Economy.DAILY_DOUBLE_XP_CHARGES]
	d2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d2.add_theme_font_size_override("font_size", 15)
	v2.add_child(d2)
	var b2 := Button.new()
	b2.custom_minimum_size = Vector2(0, 50)
	b2.text = "다음 판 2배 활성화 중!" if active else ("오늘 횟수 소진" if charges <= 0 else "경험치 2배 활성화 (무료)")
	b2.disabled = active or charges <= 0
	LobbyTheme.style_button(b2, Color("3c2f10"), Color("ffdf7a"), Color.WHITE, 10, 17)
	b2.pressed.connect(func() -> void:
		var res := Economy.activate_double_xp(App.profile)
		if bool(res.ok):
			App.save_meta()
			_status_lbl.text = "다음 판 기체 경험치 2배 부스트 활성화!"
			refresh()
			meta_changed.emit())
	v2.add_child(b2)
