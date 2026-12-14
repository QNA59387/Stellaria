extends Control
## Modal: Unified Inventory / Bag (🎒 가방) — displays EVERY owned currency, consumable, chest,
## permanent pass, cosmetic (UI theme / Drive name style / Profile card), and unlocked ship with
## direct one-click use/open/equip actions!

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const SkillTree = preload("res://scripts/meta/skill_tree.gd")
const Chests = preload("res://scripts/meta/chests.gd")
const DailyShop = preload("res://scripts/meta/daily_shop.gd")
const PlayerProfile = preload("res://scripts/meta/player_profile.gd")
const SeasonPass = preload("res://scripts/meta/season_pass.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Badges = preload("res://scripts/meta/badges.gd")

signal closed
signal meta_changed
signal navigate_tab(tab_idx: int)

const TABS := ["전체", "소모품·상자", "패스·혜택", "꾸미기", "기체"]

var _tab := 0
var _tab_row: HBoxContainer
var _summary_lbl: Label
var _status_lbl: Label
var _grid: GridContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.07, 0.80)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var pal := LobbyTheme.palette(App.profile)
	var box := PanelContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -480
	box.offset_right = 480
	box.offset_top = -300
	box.offset_bottom = 300
	box.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), pal.accent2, 2, 16, 22, 18))
	add_child(box)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	box.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "🎒  가방 (소지품 전체)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", pal.accent2)
	head.add_child(title)
	var close_x := Button.new()
	close_x.text = "닫기  /  ESC"
	close_x.custom_minimum_size = Vector2(130, 36)
	LobbyTheme.style_button(close_x, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 14)
	close_x.pressed.connect(func() -> void: closed.emit())
	head.add_child(close_x)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_summary_lbl.add_theme_font_size_override("font_size", 14)
	_summary_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	col.add_child(_summary_lbl)

	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 8)
	col.add_child(_tab_row)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	col.add_child(_status_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)

	refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_codex") and not event.is_echo():
		get_viewport().set_input_as_handled()
		closed.emit()

func select_tab(idx: int) -> void:
	_tab = clampi(idx, 0, TABS.size() - 1)
	refresh()

static func bag_badge_count(profile: Dictionary) -> int:
	var c := Chests.pending(profile).size()
	c += int(profile.get("tickets", 0))
	c += int(profile.get("ship_vouchers", 0))
	return c

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var conv := Economy.auto_convert_excess_vouchers(App.profile)
	if int(conv.coins) > 0:
		App.save_meta()
		_status_lbl.text = "1,500C 기체를 모두 보유하여 여분 구매권 %d장이 %s 코인으로 자동 판매되었습니다!" % [
			int(conv.converted), Badges.with_commas(int(conv.coins))]

	var sp_avail := SkillTree.available_points(App.profile)
	var owned_ships := Economy.unlocked_list(App.profile)
	_summary_lbl.text = "💰 코인 %s   ·   ✦ 보석 %s★   ·   ⚡ 공용 SP %d   ·   🚀 보유 기체 %d/%d" % [
		Badges.with_commas(int(App.profile.get("coins", 0))),
		Badges.with_commas(int(App.profile.get("gems", 0))),
		sp_avail, owned_ships.size(), Ships.SHIPS.size()]

	for c: Node in _tab_row.get_children(): c.queue_free()
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		var active := i == _tab
		LobbyTheme.style_button(b, Color(pal.accent, 0.45 if active else 0.14), pal.accent2 if active else Color(pal.accent, 0.42), Color.WHITE, 8, 14)
		b.pressed.connect(select_tab.bind(i))
		_tab_row.add_child(b)

	for c: Node in _grid.get_children(): c.queue_free()
	var added := 0

	# --- 1. Consumables & Unopened Chests ---
	if _tab in [0, 1]:
		var tickets := int(App.profile.get("tickets", 0))
		if tickets > 0 or _tab == 1:
			_add_card(pal, "🎟 기본 강화 뽑기권 ×%d" % tickets, "5×5 기본 강화 무작위 1회 무료 뽑기권", Color("ffdf6b"),
				"기본 강화 이동" if tickets > 0 else "보유 없음", tickets <= 0, func() -> void:
					closed.emit()
					navigate_tab.emit(0))
			added += 1
		var vouchers := int(App.profile.get("ship_vouchers", 0))
		if vouchers > 0 or _tab == 1:
			_add_card(pal, "🎫 코인 기체 구매권 ×%d" % vouchers, "1,500 코인 기체 무료 해금 (모두 보유 시 1,500 코인 자동 판매)", Color("52f497"),
				"격납고에서 사용" if vouchers > 0 else "보유 없음", vouchers <= 0, func() -> void:
					closed.emit()
					navigate_tab.emit(3))
			added += 1
		var dr := Economy.sync_daily_rewards(App.profile)
		var xp_ch := int(dr.get("xp_charges", 0))
		var xp_on := bool(dr.get("xp_active", false))
		_add_card(pal, "⚡ 기체 경험치 2배 (%s)" % ("활성화됨!" if xp_on else "남은 %d회" % xp_ch),
			"다음 솔로 출격에서 기체 경험치 2배 획득", Color("7ce8ff"),
			"적용 중" if xp_on else ("활성화" if xp_ch > 0 else "소진"), xp_on or xp_ch <= 0, func() -> void:
				var r := Economy.activate_double_xp(App.profile)
				_status_lbl.text = "다음 출격 기체 경험치 2배 활성화!" if bool(r.ok) else String(r.reason)
				App.save_meta()
				meta_changed.emit()
				refresh())
		added += 1
		var chests := Chests.pending(App.profile)
		for ci in chests.size():
			var ch: Dictionary = chests[ci]
			var tier := clampi(int(ch.get("tier", 0)), 0, 6)
			var tname := String(Chests.TIER_NAMES[tier])
			var tcol: Color = Chests.TIER_COLORS[tier]
			_add_card(pal, "🎁 %s 상자" % tname, "획득처: %s · 바로 개봉해 코인/보석 획득" % String(ch.get("source", "보스")), tcol,
				"즉시 개봉", false, func() -> void:
					var res := Chests.open_at(App.profile, ci, App.selected_ship, App.pc_mode)
					if bool(res.ok):
						_status_lbl.text = "%s 상자 개봉! 코인 +%d · 보석 +%d★" % [tname, int(res.coins), int(res.gems)]
						App.save_meta()
						meta_changed.emit()
						refresh())
			added += 1

	# --- 2. Permanent Passes & Perks ---
	if _tab in [0, 2]:
		var passes: Dictionary = App.profile.get("passes", {})
		for deal: Dictionary in DailyShop.SPECIAL_DEALS:
			var pid := String(deal.id)
			if bool(passes.get(pid, false)):
				_add_card(pal, "👑 %s" % String(deal.name), String(deal.desc), Color("ffbe47"), "보유 · 적용 중", true, func() -> void: pass)
				added += 1
		var sp_data := SeasonPass.ensure(App.profile)
		if bool(sp_data.get("pro_unlocked", false)):
			_add_card(pal, "👑 프로 시즌 패스 (활성)", "시즌 패스 XP +50% · 프로 트랙 50티어 & 프로 퀘스트 해금", Color("ffdf6b"), "활성화됨", true, func() -> void: pass)
			added += 1

	# --- 3. Cosmetics (UI Themes, Drive Name Styles, Profile Cards) ---
	if _tab in [0, 3]:
		var active_th := String(App.profile.get("active_theme", "cyber_violet"))
		for t: Dictionary in DailyShop.THEMES:
			var tid := String(t.id)
			if DailyShop.owns_theme(App.profile, tid):
				var eq := tid == active_th
				_add_card(pal, "🎨 테마 · %s" % String(t.name), String(t.desc), Color(t.accent),
					"장착 중" if eq else "장착", eq, func() -> void:
						App.profile["active_theme"] = tid
						App.save_meta()
						_status_lbl.text = "'%s' UI 테마를 장착했습니다!" % String(t.name)
						meta_changed.emit()
						refresh())
				added += 1
		var pp := PlayerProfile.ensure(App.profile)
		var cos: Dictionary = App.profile.get("cosmetics", {})
		var owned_ns: Array = cos.get("owned_name_styles", ["plain_white"])
		var eq_ns := String(pp.get("name_style", "plain_white"))
		for ns: Dictionary in PlayerProfile.NAME_STYLES:
			var nid := String(ns.id)
			if nid in owned_ns or int(ns.get("gems", 0)) <= 0:
				var eq := nid == eq_ns
				_add_card(pal, "✨ 이름 꾸미기 · %s" % String(ns.name), "드라이브 이름표 효과", Color("c9a2ff"),
					"장착 중" if eq else "장착", eq, func() -> void:
						PlayerProfile.buy_or_equip_name_style(App.profile, nid)
						App.save_meta()
						_status_lbl.text = "'%s' 이름 꾸미기를 장착했습니다!" % String(ns.name)
						meta_changed.emit()
						refresh())
				added += 1
		var owned_cards: Array = cos.get("owned_cards", ["card_default"])
		var eq_card := String(pp.get("profile_card", "card_default"))
		for pc: Dictionary in PlayerProfile.PROFILE_CARDS:
			var cid := String(pc.id)
			if cid in owned_cards or int(pc.get("gems", 0)) <= 0:
				var eq := cid == eq_card
				_add_card(pal, "🪪 프로필 카드 · %s" % String(pc.name), "프로필 배경 카드", Color("8fd8ff"),
					"장착 중" if eq else "장착", eq, func() -> void:
						PlayerProfile.buy_or_equip_card(App.profile, cid)
						App.save_meta()
						_status_lbl.text = "'%s' 프로필 카드를 장착했습니다!" % String(pc.name)
						meta_changed.emit()
						refresh())
				added += 1

	# --- 4. Unlocked Ships ---
	if _tab in [0, 4]:
		for sid: String in owned_ships:
			var ship := Ships.by_id(sid)
			var lv := MetaProgression.ship_level(App.profile, sid)
			var eq := sid == App.selected_ship
			var neon: Color = ship.style.get("neon", pal.accent2)
			_add_card(pal, "🚀 %s  (Lv.%d)" % [String(ship.name), lv], "%s · %s 속성" % [String(ship.role), String(ship.attr)], neon,
				"출격 장착 중" if eq else "출격 기체 장착", eq, func() -> void:
					App.remember_ship(sid)
					_status_lbl.text = "%s 기체를 대표 기체로 장착했습니다!" % String(ship.name)
					meta_changed.emit()
					refresh())
			added += 1

	if added == 0:
		var empty := Label.new()
		empty.text = "이 분류에 보유 중인 아이템이 없습니다."
		empty.add_theme_font_size_override("font_size", 15)
		empty.add_theme_color_override("font_color", Color(0.74, 0.78, 0.88))
		_grid.add_child(empty)

func _add_card(pal: Dictionary, title_txt: String, desc_txt: String, border_col: Color, btn_txt: String, disabled: bool, action: Callable) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92), Color(border_col, 0.72), 2, 10, 12, 8))
	_grid.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	var tl := Label.new()
	tl.text = title_txt
	tl.add_theme_font_override("font", Fonts.ui_bold())
	tl.add_theme_font_size_override("font_size", 14)
	tl.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(tl)
	var dl := Label.new()
	dl.text = desc_txt
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_font_size_override("font_size", 12)
	dl.add_theme_color_override("font_color", Color(0.78, 0.83, 0.94))
	v.add_child(dl)
	var btn := Button.new()
	btn.text = btn_txt
	btn.disabled = disabled
	btn.custom_minimum_size = Vector2(108, 34)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	LobbyTheme.style_button(btn, Color(border_col, 0.28 if not disabled else 0.10), border_col, Color.WHITE if not disabled else Color(0.62, 0.65, 0.74), 8, 12)
	btn.pressed.connect(action)
	row.add_child(btn)
