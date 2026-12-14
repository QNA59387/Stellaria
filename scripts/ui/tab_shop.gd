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
var _preview_theme_id := ""
var _sub_row: HBoxContainer
var _body: Control
var _status_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func open_subtab(idx: int) -> void:
	_subtab = clampi(idx, 0, 3)
	if _subtab != 3 and LobbyTheme.preview_theme_id != "":
		LobbyTheme.preview_theme_id = ""
		_preview_theme_id = ""
		palette_changed.emit()
	refresh()

func clear_preview() -> void:
	_preview_theme_id = ""
	if LobbyTheme.preview_theme_id != "":
		LobbyTheme.preview_theme_id = ""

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

	# Scrollable area holding Ticket/Coin Exchange + Mobile Tiered Gem Shop
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(scroll)
	var scol := VBoxContainer.new()
	scol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scol.add_theme_constant_override("separation", 12)
	scroll.add_child(scol)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scol.add_child(grid)
	var gems := int(App.profile.get("gems", 0))
	for off: Dictionary in DailyShop.EXCHANGE_OFFERS:
		var oid := String(off.id)
		var cost := int(off.gems)
		var is_tkt := String(off.kind) == "ticket"
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bd := Color("ff9e5e") if is_tkt else Color("f6c343")
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), bd, 2, 10, 12, 8))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var tag := Label.new()
		tag.text = "뽑기권 상점" if is_tkt else "보석 → 코인 환전"
		tag.add_theme_font_override("font", Fonts.ui_bold())
		tag.add_theme_font_size_override("font_size", 11)
		tag.add_theme_color_override("font_color", bd)
		v.add_child(tag)
		var title := Label.new()
		title.text = String(off.name)
		title.add_theme_font_override("font", Fonts.ui_bold())
		title.add_theme_font_size_override("font_size", 16)
		v.add_child(title)
		var desc := Label.new()
		desc.text = String(off.desc)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		v.add_child(desc)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 34)
		btn.text = "보석 %d★로 구매" % cost
		btn.disabled = gems < cost
		LobbyTheme.style_button(btn, Color("1d244a"), Color("8fd8ff"), Color.WHITE, 8, 14)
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

	# Mobile Tiered Gem IAP Store (higher price -> larger bonus gems!)
	var ghead := Label.new()
	ghead.text = "✦ 모바일 보석 충전소 (가격이 높을수록 추가 보석 보너스 증가 · %s)" % ("PC 버전은 무료 보상 전용" if App.pc_mode else "인앱결제")
	ghead.add_theme_font_override("font", Fonts.ui_bold())
	ghead.add_theme_font_size_override("font_size", 15)
	ghead.add_theme_color_override("font_color", Color("8fd8ff"))
	scol.add_child(ghead)

	var ggrid := GridContainer.new()
	ggrid.columns = 3
	ggrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ggrid.add_theme_constant_override("h_separation", 10)
	ggrid.add_theme_constant_override("v_separation", 10)
	scol.add_child(ggrid)
	for pack: Dictionary in DailyShop.MOBILE_GEM_PACKS:
		var pid := String(pack.id)
		var base_g := int(pack.base_gems)
		var bonus_g := int(pack.bonus_gems)
		var total_g := DailyShop.mobile_gem_pack_total(pack)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bd := Color("ffdf6b") if bonus_g >= 1500 else Color("8fd8ff")
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), bd, 2 if bonus_g >= 1500 else 1, 10, 12, 8))
		ggrid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var ptag := Label.new()
		ptag.text = "모바일 IAP · %s" % String(pack.tag)
		ptag.add_theme_font_override("font", Fonts.ui_bold())
		ptag.add_theme_font_size_override("font_size", 11)
		ptag.add_theme_color_override("font_color", Color("ffdf6b") if bonus_g > 0 else Color("8fd8ff"))
		v.add_child(ptag)
		var ptitle := Label.new()
		ptitle.text = "%s (%s★)" % [String(pack.name), Badges.with_commas(total_g)]
		ptitle.add_theme_font_override("font", Fonts.ui_bold())
		ptitle.add_theme_font_size_override("font_size", 15)
		v.add_child(ptitle)
		var pdesc := Label.new()
		pdesc.text = "기본 %s★%s" % [Badges.with_commas(base_g), (" + 추가 보너스 %s★!" % Badges.with_commas(bonus_g)) if bonus_g > 0 else ""]
		pdesc.add_theme_font_size_override("font_size", 12)
		pdesc.add_theme_color_override("font_color", Color("7dffb0") if bonus_g > 0 else Color(0.84, 0.88, 0.96))
		v.add_child(pdesc)
		var pbtn := Button.new()
		pbtn.custom_minimum_size = Vector2(0, 34)
		pbtn.text = "%s (모바일 전용)" % String(pack.price_text) if App.pc_mode else "%s 결제" % String(pack.price_text)
		pbtn.disabled = App.pc_mode
		LobbyTheme.style_button(pbtn, Color("1d3258"), bd, Color.WHITE, 8, 13)
		pbtn.pressed.connect(func() -> void:
			var res := DailyShop.grant_mobile_gem_pack(App.profile, pid, App.pc_mode)
			if bool(res.ok):
				App.save_meta()
				_status_lbl.text = "보석 +%s★ 충전 완료!" % Badges.with_commas(int(res.gems))
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		v.add_child(pbtn)

func _build_themes(pal: Dictionary) -> void:
	var active_id := String(App.profile.get("active_theme", "cyber_violet"))
	var preview_active := LobbyTheme.preview_theme_id != ""
	var shown_id := LobbyTheme.preview_theme_id if preview_active else active_id
	_preview_theme_id = shown_id
	var prev_t := DailyShop.theme_by_id(shown_id)

	var top_row := HBoxContainer.new()
	top_row.custom_minimum_size = Vector2(0, 86)
	top_row.add_theme_constant_override("separation", 12)
	_body.add_child(top_row)

	var preview_panel := PanelContainer.new()
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.custom_minimum_size = Vector2(0, 86)
	preview_panel.clip_contents = true
	preview_panel.add_theme_stylebox_override("panel", LobbyTheme.box(Color(prev_t.bg, 0.94), prev_t.accent, 2, 12, 14, 8))
	top_row.add_child(preview_panel)

	var pv := HBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	preview_panel.add_child(pv)

	var p_info := VBoxContainer.new()
	p_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_info.alignment = BoxContainer.ALIGNMENT_CENTER
	p_info.add_theme_constant_override("separation", 3)
	pv.add_child(p_info)
	var p_tag := Label.new()
	var tier_t := String(prev_t.get("tier_tag", ""))
	p_tag.text = ("👁 전체 화면 미리보기 적용 중: %s [%s]" if preview_active else "✦ 현재 적용 테마: %s [%s]") % [String(prev_t.name), tier_t]
	p_tag.add_theme_font_override("font", Fonts.ui_bold())
	p_tag.add_theme_font_size_override("font_size", 15)
	p_tag.add_theme_color_override("font_color", prev_t.accent2)
	p_info.add_child(p_tag)
	var p_desc := Label.new()
	p_desc.text = String(prev_t.desc) + ("  (다른 탭 이동 시 자동 해제)" if preview_active else "  · 미리보기를 누르면 현재 탭 전체 분위기가 즉시 바뀝니다.")
	p_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_desc.add_theme_font_size_override("font_size", 12)
	p_desc.add_theme_color_override("font_color", prev_t.text)
	p_info.add_child(p_desc)

	if preview_active:
		var cancel_btn := Button.new()
		cancel_btn.text = "미리보기 해제"
		cancel_btn.custom_minimum_size = Vector2(126, 40)
		cancel_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		LobbyTheme.style_button(cancel_btn, Color(prev_t.panel, 0.95), prev_t.accent2, prev_t.text, 8, 13)
		cancel_btn.pressed.connect(func() -> void:
			LobbyTheme.preview_theme_id = ""
			_preview_theme_id = active_id
			palette_changed.emit()
			refresh())
		pv.add_child(cancel_btn)

	# Ship Skin Box Placeholder (3D conversion planned — no skins authored yet per user direction)
	var skin_box := PanelContainer.new()
	skin_box.custom_minimum_size = Vector2(315, 86)
	skin_box.clip_contents = true
	skin_box.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), Color("ffdf6b", 0.72), 2, 12, 12, 8))
	top_row.add_child(skin_box)
	var sv := VBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 3)
	skin_box.add_child(sv)
	var st1 := Label.new()
	st1.text = "📦  기체 스킨 상자 (3D 전환 준비 중)"
	st1.add_theme_font_override("font", Fonts.ui_bold())
	st1.add_theme_font_size_override("font_size", 13)
	st1.add_theme_color_override("font_color", Color("ffdf6b"))
	sv.add_child(st1)
	var st2 := Label.new()
	st2.text = "하급: 색상 커스텀 · 상급+: 기체 외형·총알·사망·궁극기 이펙트 전면 개편"
	st2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st2.add_theme_font_size_override("font_size", 11)
	st2.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	sv.add_child(st2)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.clip_contents = true
	_body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for t: Dictionary in DailyShop.THEMES:
		var tid := String(t.id)
		var owned := DailyShop.owns_theme(App.profile, tid)
		var equipped := tid == active_id
		var previewing := preview_active and tid == LobbyTheme.preview_theme_id
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bd: Color = t.accent2 if previewing else (t.accent if equipped else Color(t.accent, 0.45))
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(t.panel, 0.94), bd, 3 if (equipped or previewing) else 1, 10, 12, 10))
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		card.add_child(v)
		var swatch := HBoxContainer.new()
		swatch.add_theme_constant_override("separation", 5)
		v.add_child(swatch)
		for col: Color in [t.bg, t.panel, t.accent, t.accent2]:
			var cr := ColorRect.new()
			cr.color = col
			cr.custom_minimum_size = Vector2(20, 11)
			swatch.add_child(cr)
		var tbadge := Label.new()
		tbadge.text = String(t.get("tier_tag", ""))
		tbadge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbadge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tbadge.add_theme_font_override("font", Fonts.ui_bold())
		tbadge.add_theme_font_size_override("font_size", 11)
		tbadge.add_theme_color_override("font_color", t.accent2)
		swatch.add_child(tbadge)
		var name_l := Label.new()
		name_l.text = String(t.name)
		name_l.add_theme_font_override("font", Fonts.ui_bold())
		name_l.add_theme_font_size_override("font_size", 16)
		name_l.add_theme_color_override("font_color", t.text)
		v.add_child(name_l)
		var desc_l := Label.new()
		desc_l.text = String(t.desc)
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.custom_minimum_size = Vector2(0, 36)
		desc_l.add_theme_font_size_override("font_size", 12)
		desc_l.add_theme_color_override("font_color", Color(0.86, 0.89, 0.96))
		v.add_child(desc_l)
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 6)
		v.add_child(brow)
		var pbtn := Button.new()
		pbtn.text = "미리보기 중" if previewing else "미리보기"
		pbtn.custom_minimum_size = Vector2(90, 34)
		pbtn.disabled = previewing
		LobbyTheme.style_button(pbtn, Color(t.bg, 0.92), t.accent2, t.text, 7, 12)
		pbtn.pressed.connect(func() -> void:
			LobbyTheme.preview_theme_id = tid
			_preview_theme_id = tid
			palette_changed.emit()
			refresh())
		brow.add_child(pbtn)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		btn.text = "적용 중" if equipped else ("적용하기" if owned else "보석 %d★ 구매" % int(t.gems))
		btn.disabled = equipped or (not owned and int(App.profile.get("gems", 0)) < int(t.gems))
		LobbyTheme.style_button(btn, Color(t.accent, 0.35), t.accent2, Color.WHITE, 7, 13)
		btn.pressed.connect(func() -> void:
			var res := DailyShop.buy_or_equip_theme(App.profile, tid)
			if bool(res.ok):
				LobbyTheme.preview_theme_id = ""
				_preview_theme_id = tid
				App.save_meta()
				_status_lbl.text = "[%s] 테마 적용 완료!" % String(t.name)
				palette_changed.emit()
				refresh()
				meta_changed.emit()
			else:
				_status_lbl.text = String(res.reason))
		brow.add_child(btn)
