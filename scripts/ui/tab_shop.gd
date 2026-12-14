extends Control
## Tab 4: Shop (Reworked) — 4 sub-tabs:
## (0) Special Deals & Passes (Starter Pack, Ad-Free, 2x Coins, 3x Speed synced with Skill Tree, All Ships, 50% Flash Ship — Gem unlockable on PC!)
## (1) Daily Shop (6 date-seeded discounted slots, guaranteed 50% off, zero duplicate full-price draw)
## (2) Exchange & Ticket Bundles + PC Free Daily Rewards
## (3) UI Theme Cosmetics (5 themes)

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const DailyShop = preload("res://scripts/meta/daily_shop.gd")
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
	var names := ["🔥 특가 & 패스", "일일 상점 (50% 특가)", "환전 · 뽑기권 · 일일보상", "UI 테마 꾸미기"]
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
		0: _build_special_deals(pal)
		1: _build_daily(pal)
		2: _build_exchange(pal)
		3: _build_themes(pal)

func _build_special_deals(pal: Dictionary) -> void:
	var info_lbl := Label.new()
	info_lbl.text = "모바일에서는 인앱결제, PC 버전에서는 모든 특가 패스를 네더의 별 보석(★)으로 해금할 수 있습니다!"
	info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_lbl.add_theme_font_size_override("font_size", 13)
	info_lbl.add_theme_color_override("font_color", Color("b4ecff"))
	_body.add_child(info_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_body.add_child(grid)

	var gems := int(App.profile.get("gems", 0))
	for deal: Dictionary in DailyShop.SPECIAL_DEALS:
		var did := String(deal.id)
		if App.pc_mode and not bool(deal.get("pc_visible", true)): continue # PC has no ads -> hide Ad-Free pass!
		var owned := Economy.has_pass(App.profile, did)
		var cost := int(deal.gems)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bd: Color = Color("52f497") if owned else (Color("ffdf7a") if did in ["starter_pack", "speed_3x"] else Color(pal.accent2))
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), bd, 2, 10, 14, 10))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		card.add_child(v)
		var tag := Label.new()
		tag.text = "보유 완료" if owned else "%s  (모바일 %s)" % [String(deal.tag), String(deal.mobile_price)]
		tag.add_theme_font_override("font", Fonts.ui_bold())
		tag.add_theme_font_size_override("font_size", 12)
		tag.add_theme_color_override("font_color", Color("52f497") if owned else Color("ffdf7a"))
		v.add_child(tag)
		var title := Label.new()
		title.text = String(deal.name)
		title.add_theme_font_override("font", Fonts.ui_bold())
		title.add_theme_font_size_override("font_size", 17)
		title.add_theme_color_override("font_color", Color.WHITE)
		v.add_child(title)
		var desc := Label.new()
		desc.text = String(deal.desc)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		v.add_child(desc)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = "적용 중" if owned else "보석 %s★로 해금" % Badges.with_commas(cost)
		btn.disabled = owned or gems < cost
		LobbyTheme.style_button(btn, Color("1d2a56"), Color("8fd8ff"), Color.WHITE, 8, 15)
		btn.pressed.connect(func() -> void:
			var res := DailyShop.buy_special_deal(App.profile, did)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 해금 완료!" % String(deal.name)
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		v.add_child(btn)

	# 6th Slot: 50% OFF Flash Ship Deal!
	var flash := DailyShop.flash_ship_deal(App.profile)
	var fcard := PanelContainer.new()
	fcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fcard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fcard.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), Color("ff5c77"), 2, 10, 14, 10))
	grid.add_child(fcard)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 5)
	fcard.add_child(fv)
	var ftag := Label.new()
	ftag.text = "🔥 보석 기체 파격 할인 (모바일 ₩1,990)"
	ftag.add_theme_font_override("font", Fonts.ui_bold())
	ftag.add_theme_font_size_override("font_size", 12)
	ftag.add_theme_color_override("font_color", Color("ff6c90"))
	fv.add_child(ftag)
	if flash.is_empty():
		var ft := Label.new()
		ft.text = "보석 기체 전체 보유 중!"
		ft.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ft.add_theme_font_override("font", Fonts.ui_bold())
		ft.add_theme_font_size_override("font_size", 17)
		fv.add_child(ft)
	else:
		var ft := Label.new()
		ft.text = "%s 파격 할인!" % String(flash.name)
		ft.add_theme_font_override("font", Fonts.ui_bold())
		ft.add_theme_font_size_override("font_size", 17)
		fv.add_child(ft)
		var fd := Label.new()
		fd.text = "보석 전용 기체(%s)를 정가 %d★ → 400★로 즉시 영구 해금합니다." % [String(flash.role), int(flash.base_price)]
		fd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fd.size_flags_vertical = Control.SIZE_EXPAND_FILL
		fd.add_theme_font_size_override("font_size", 13)
		fd.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		fv.add_child(fd)
		var fbtn := Button.new()
		fbtn.custom_minimum_size = Vector2(0, 38)
		var fprice := int(flash.price)
		fbtn.text = "보석 %d★로 해금 (특가)" % fprice
		fbtn.disabled = int(App.profile.get("gems", 0)) < fprice
		LobbyTheme.style_button(fbtn, Color("4a182e"), Color("ff5c77"), Color.WHITE, 8, 15)
		fbtn.pressed.connect(func() -> void:
			var res := DailyShop.buy_flash_ship(App.profile)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 50%% 특가 기체 해금 완료!" % String(flash.name)
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		fv.add_child(fbtn)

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
		var tag := Label.new()
		tag.text = "🔥 50% 특가!" if disc >= 50 else "-%d%% 할인" % disc
		tag.add_theme_font_override("font", Fonts.ui_bold())
		tag.add_theme_font_size_override("font_size", 13)
		tag.add_theme_color_override("font_color", Color("ff6c90") if disc >= 50 else Color("ffdf7a"))
		v.add_child(tag)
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

func _build_exchange(pal: Dictionary) -> void:
	# Top strip: PC Free Daily Rewards (Gems + 2x Ship XP)
	var dr := Economy.sync_daily_rewards(App.profile)
	var pc_row := HBoxContainer.new()
	pc_row.add_theme_constant_override("separation", 12)
	_body.add_child(pc_row)

	var gem_amt := Economy.scale_gems(Economy.DAILY_FREE_GEMS, App.pc_mode)
	var claimed := bool(dr.get("gems_claimed", false))
	var b1 := Button.new()
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.custom_minimum_size = Vector2(0, 44)
	b1.text = "오늘의 무료 보석 수령 완료" if claimed else "★ PC 일일 무료 보석 +%d★ 받기" % gem_amt
	b1.disabled = claimed
	LobbyTheme.style_button(b1, Color("1d305c"), Color("8fd8ff"), Color.WHITE, 9, 15)
	b1.pressed.connect(func() -> void:
		var res := Economy.claim_daily_free_gems(App.profile, App.pc_mode)
		if bool(res.ok):
			App.save_meta()
			_status_lbl.text = "네더의 별 보석 +%d★ 수령 완료!" % int(res.gems)
			refresh()
			meta_changed.emit())
	pc_row.add_child(b1)

	var charges := int(dr.get("xp_charges", 0))
	var active := bool(dr.get("xp_active", false))
	var b2 := Button.new()
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.custom_minimum_size = Vector2(0, 44)
	b2.text = "다음 판 경험치 2배 활성화 중!" if active else "⚡ 기체 경험치 2배 활성화 (남은 %d회)" % charges
	b2.disabled = active or charges <= 0
	LobbyTheme.style_button(b2, Color("3c2f10"), Color("ffdf7a"), Color.WHITE, 9, 15)
	b2.pressed.connect(func() -> void:
		var res := Economy.activate_double_xp(App.profile)
		if bool(res.ok):
			App.save_meta()
			_status_lbl.text = "다음 판 기체 경험치 2배 부스트 활성화!"
			refresh()
			meta_changed.emit())
	pc_row.add_child(b2)

	# 3x2 grid: Ticket Bundles (top row) + Gem -> Coin Exchange (bottom row)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_body.add_child(grid)
	var gems := int(App.profile.get("gems", 0))
	for off: Dictionary in DailyShop.EXCHANGE_OFFERS:
		var oid := String(off.id)
		var cost := int(off.gems)
		var is_tkt := String(off.kind) == "ticket"
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bd := Color("ff9e5e") if is_tkt else Color("f6c343")
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), bd, 2, 10, 14, 10))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		card.add_child(v)
		var tag := Label.new()
		tag.text = "뽑기권 상점" if is_tkt else "보석 → 코인 환전"
		tag.add_theme_font_override("font", Fonts.ui_bold())
		tag.add_theme_font_size_override("font_size", 12)
		tag.add_theme_color_override("font_color", bd)
		v.add_child(tag)
		var title := Label.new()
		title.text = String(off.name)
		title.add_theme_font_override("font", Fonts.ui_bold())
		title.add_theme_font_size_override("font_size", 18)
		v.add_child(title)
		var desc := Label.new()
		desc.text = String(off.desc)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		v.add_child(desc)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = "보석 %d★로 구매" % cost
		btn.disabled = gems < cost
		LobbyTheme.style_button(btn, Color("1d244a"), Color("8fd8ff"), Color.WHITE, 8, 15)
		btn.pressed.connect(func() -> void:
			var res := DailyShop.buy_exchange(App.profile, oid)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "[%s] 구매 완료!" % String(off.name)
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
