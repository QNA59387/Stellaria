extends Control
## Tab 3: Hangar / Ships screen — 14-ship roster with coin/gem/achievement unlocks,
## live floating ship preview, Lv.1..30 XP bar, passive level bonuses, and all 5 Start Upgrade
## slots showing real Lv.10 & Lv.20 unlock status.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Ships = preload("res://scripts/core/ships.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const Achievements = preload("res://scripts/meta/achievements.gd")
const ShipTraits = preload("res://scripts/meta/ship_traits.gd")
const Badges = preload("res://scripts/meta/badges.gd")

signal meta_changed
signal ship_equipped(ship_id: String)

var _selected := "orion"
var _right_mode := 0 # 0: 시작 업그레이드 5종, 1: 레벨 특성 6종 (Lv.5~30)
var _right_tab_row: HBoxContainer
var _roster_grid: GridContainer
var _portal: Control
var _name_lbl: Label
var _role_lbl: Label
var _lv_lbl: Label
var _xp_bar: ProgressBar
var _passive_lbl: Label
var _action_row: HBoxContainer
var _status_lbl: Label
var _su_box: VBoxContainer
var _ult_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_selected = App.selected_ship
	_build()
	refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var root_row := HBoxContainer.new()
	root_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_row.offset_left = 22
	root_row.offset_right = -22
	root_row.offset_top = 10
	root_row.offset_bottom = -10
	root_row.add_theme_constant_override("separation", 14)
	add_child(root_row)

	# Left: 14-ship 2-column grid
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(310, 0)
	left_panel.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), Color(pal.accent, 0.5), 2, 12, 10, 10))
	root_row.add_child(left_panel)

	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 6)
	left_panel.add_child(lcol)
	var lhead := Label.new()
	lhead.text = "기체 목록 (%d종)" % Ships.SHIPS.size()
	lhead.add_theme_font_override("font", Fonts.ui_bold())
	lhead.add_theme_font_size_override("font_size", 17)
	lhead.add_theme_color_override("font_color", pal.accent2)
	lcol.add_child(lhead)

	var roster_scroll := ScrollContainer.new()
	roster_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lcol.add_child(roster_scroll)

	_roster_grid = GridContainer.new()
	_roster_grid.columns = 2
	_roster_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_grid.add_theme_constant_override("h_separation", 6)
	_roster_grid.add_theme_constant_override("v_separation", 6)
	roster_scroll.add_child(_roster_grid)

	# Center: Ship Hero Showcase + Level + Unlock/Equip CTA
	var mid_panel := PanelContainer.new()
	mid_panel.custom_minimum_size = Vector2(350, 0)
	mid_panel.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.88), Color(pal.accent2, 0.55), 2, 12, 14, 12))
	root_row.add_child(mid_panel)

	var mcol := VBoxContainer.new()
	mcol.add_theme_constant_override("separation", 8)
	mid_panel.add_child(mcol)

	_portal = LobbyTheme.HexPortal.new()
	_portal.custom_minimum_size = Vector2(260, 210)
	_portal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mcol.add_child(_portal)

	_name_lbl = Label.new()
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_name_lbl.add_theme_font_size_override("font_size", 24)
	_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	mcol.add_child(_name_lbl)

	_role_lbl = Label.new()
	_role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_role_lbl.add_theme_font_size_override("font_size", 14)
	_role_lbl.add_theme_color_override("font_color", pal.accent2)
	mcol.add_child(_role_lbl)

	_lv_lbl = Label.new()
	_lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lv_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_lv_lbl.add_theme_font_size_override("font_size", 15)
	_lv_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	mcol.add_child(_lv_lbl)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 12)
	_xp_bar.show_percentage = false
	mcol.add_child(_xp_bar)

	_passive_lbl = Label.new()
	_passive_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_passive_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_passive_lbl.add_theme_font_size_override("font_size", 13)
	_passive_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	mcol.add_child(_passive_lbl)

	_action_row = HBoxContainer.new()
	_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_row.add_theme_constant_override("separation", 8)
	mcol.add_child(_action_row)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	mcol.add_child(_status_lbl)

	# Right: 5 Start Upgrade Slots (Lv.10 / Lv.20) + Ultimate info
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), Color(pal.accent, 0.55), 2, 12, 14, 12))
	root_row.add_child(right_panel)

	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 8)
	right_panel.add_child(rcol)

	_right_tab_row = HBoxContainer.new()
	_right_tab_row.add_theme_constant_override("separation", 8)
	rcol.add_child(_right_tab_row)

	_su_box = VBoxContainer.new()
	_su_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_su_box.add_theme_constant_override("separation", 6)
	rcol.add_child(_su_box)

	_ult_lbl = Label.new()
	_ult_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ult_lbl.add_theme_font_size_override("font_size", 13)
	_ult_lbl.add_theme_color_override("font_color", Color("ffdca8"))
	rcol.add_child(_ult_lbl)

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	for c: Node in _roster_grid.get_children(): c.queue_free()
	for ship: Dictionary in Ships.SHIPS:
		var sid := String(ship.id)
		var owned := App.is_ship_unlocked(sid)
		var lv := MetaProgression.ship_level(App.profile, sid)
		var neon: Color = ship.style.get("neon", pal.accent2)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tag := ("Lv.%d" % lv) if owned else _lock_tag(sid)
		var equipped_mark := " ★" if sid == App.selected_ship else ""
		btn.text = "%s%s\n%s" % [String(ship.name), equipped_mark, tag]
		var sel := sid == _selected
		var bg := Color(neon, 0.28) if sel else (Color(pal.bg, 0.85) if owned else Color(0.08, 0.08, 0.14, 0.7))
		var bd := neon if sel else (Color(neon, 0.5) if owned else Color(0.45, 0.45, 0.55, 0.4))
		LobbyTheme.style_button(btn, bg, bd, Color.WHITE if owned else Color(0.7, 0.72, 0.82), 8, 13)
		btn.pressed.connect(func() -> void:
			_selected = sid
			_status_lbl.text = ""
			refresh())
		_roster_grid.add_child(btn)

	var ship := Ships.by_id(_selected)
	var owned := App.is_ship_unlocked(_selected)
	var lv := MetaProgression.ship_level(App.profile, _selected)
	var xp := MetaProgression.ship_xp(App.profile, _selected)
	var need := MetaProgression.ship_xp_need(lv)
	_portal.set("accent", ship.style.get("neon", pal.accent2))
	_portal.set("accent2", pal.accent)
	_portal.call("set_ship", _selected)
	_name_lbl.text = String(ship.name)
	_role_lbl.text = "%s  ·  %s 속성" % [String(ship.role), String(ship.attr)]
	_lv_lbl.text = "기체 Lv.%d / 30  (%s)" % [lv, "MAX" if need <= 0 else "%d / %d XP" % [xp, need]]
	_xp_bar.max_value = float(maxi(1, need))
	_xp_bar.value = float(need if need <= 0 else xp)
	var mods := MetaProgression.ship_level_mods(lv, _selected)
	if lv < MetaProgression.SHIP_MAX_LEVEL:
		var nxt := lv + 1
		var step_info := MetaProgression.level_stat_step(_selected, nxt)
		var rew := MetaProgression.level_up_reward(nxt, App.pc_mode)
		var sp_tr := ShipTraits.at_level(_selected, nxt)
		var tkt_txt := " · 뽑기권 +%d장" % int(rew.tickets) if int(rew.tickets) > 0 else ""
		var sp_txt := "\n★ 특수 해금: %s" % String(sp_tr.name) if not sp_tr.is_empty() else ""
		_passive_lbl.text = "다음 Lv.%d: %s · SP +1\n보상: 코인 +%d · 보석 +%d★%s%s" % [
			nxt, String(step_info.get("label", "")), int(rew.coins), int(rew.gems), tkt_txt, sp_txt]
	else:
		_passive_lbl.text = "MAX 레벨 달성! (공용 SP 30점 기여 · 단일 스탯 %d종 누적)" % mods.size()

	for c: Node in _action_row.get_children(): c.queue_free()
	if owned:
		var eq := Button.new()
		eq.custom_minimum_size = Vector2(240, 44)
		var is_cur := _selected == App.selected_ship
		eq.text = "현재 출격 기체" if is_cur else "대표 기체로 장착"
		eq.disabled = is_cur
		LobbyTheme.style_button(eq, Color(pal.accent, 0.45), pal.accent2, Color.WHITE, 9, 16)
		eq.pressed.connect(func() -> void:
			App.remember_ship(_selected)
			_status_lbl.text = "%s 기체를 대표 기체로 장착했습니다!" % String(ship.name)
			refresh()
			ship_equipped.emit(_selected))
		_action_row.add_child(eq)
	else:
		var info := Economy.unlock_info(_selected)
		var kind := String(info.kind)
		if kind == "coin":
			var vouchers := int(App.profile.get("ship_vouchers", 0))
			if vouchers > 0 and Economy.is_voucher_eligible(_selected):
				var bv := Button.new()
				bv.custom_minimum_size = Vector2(180, 44)
				bv.text = "무료 획득권 사용 (%d장)" % vouchers
				LobbyTheme.style_button(bv, Color("1c4a32"), Color("52f497"), Color.WHITE, 8, 14)
				bv.pressed.connect(func() -> void:
					var vr := Economy.use_ship_voucher(App.profile, _selected)
					if bool(vr.ok):
						App.remember_ship(_selected)
						App.save_meta()
						_status_lbl.text = "무료 획득권으로 기체 해금 완료!"
						refresh()
						meta_changed.emit()
						ship_equipped.emit(_selected))
				_action_row.add_child(bv)
			var bc := Button.new()
			bc.custom_minimum_size = Vector2(130, 44)
			bc.text = "코인 %s" % Badges.with_commas(int(info.coins))
			bc.disabled = int(App.profile.get("coins", 0)) < int(info.coins)
			LobbyTheme.style_button(bc, Color("3c2f10"), Color("f6c343"), Color("ffeaa0"), 8, 14)
			bc.pressed.connect(_buy_selected.bind("coins"))
			_action_row.add_child(bc)
			var bg := Button.new()
			bg.custom_minimum_size = Vector2(120, 44)
			bg.text = "보석 %d★" % int(info.gems)
			bg.disabled = int(App.profile.get("gems", 0)) < int(info.gems)
			LobbyTheme.style_button(bg, Color("1d244a"), Color("8fd8ff"), Color("d8f4ff"), 8, 14)
			bg.pressed.connect(_buy_selected.bind("gems"))
			_action_row.add_child(bg)
		elif kind == "gem":
			var bg := Button.new()
			bg.custom_minimum_size = Vector2(220, 44)
			bg.text = "보석 %d★ 해금" % int(info.gems)
			bg.disabled = int(App.profile.get("gems", 0)) < int(info.gems)
			LobbyTheme.style_button(bg, Color("1d244a"), Color("8fd8ff"), Color("d8f4ff"), 8, 16)
			bg.pressed.connect(_buy_selected.bind("gems"))
			_action_row.add_child(bg)
		elif kind == "grid":
			var glbl := Label.new()
			glbl.text = "★ 5×5 기본 강화 #3번 칸 전용 해금 · 전용 레벨업 기체"
			glbl.add_theme_font_override("font", Fonts.ui_bold())
			glbl.add_theme_font_size_override("font_size", 14)
			glbl.add_theme_color_override("font_color", Color("ffdf6b"))
			_action_row.add_child(glbl)
		else:
			var ach := Achievements.by_id(String(info.ach))
			var albl := Label.new()
			albl.text = "업적 해금: %s" % String(ach.get("desc", "특수 업적 달성"))
			albl.add_theme_font_size_override("font_size", 14)
			albl.add_theme_color_override("font_color", Color("ff9e5e"))
			_action_row.add_child(albl)

	# Right panel mode switcher: [시작 업그레이드 5종] vs [레벨 특성 6종]
	for c: Node in _right_tab_row.get_children(): c.queue_free()
	var mode_labels := ["시작 업그레이드 (5종)", "레벨 성장표 (Lv.1~30 전체)"]
	for mi in 2:
		var mb := Button.new()
		mb.text = mode_labels[mi]
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 34)
		var m_sel := mi == _right_mode
		LobbyTheme.style_button(mb, Color(pal.accent, 0.42 if m_sel else 0.14), Color(pal.accent2) if m_sel else Color(pal.accent, 0.4), Color.WHITE, 8, 14)
		mb.pressed.connect(func() -> void:
			_right_mode = mi
			refresh())
		_right_tab_row.add_child(mb)

	for c: Node in _su_box.get_children(): c.queue_free()
	if _right_mode == 0:
		var ups := StartUpgrades.of(_selected)
		if ups.is_empty():
			var pending_lbl := Label.new()
			pending_lbl.text = "이 신규 기체의 전용 시작 업그레이드 및 특전은 추후 업데이트로 추가될 예정입니다.\n현재 바로 출격하여 기본 무기·특성·궁극기를 체험할 수 있습니다!"
			pending_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pending_lbl.add_theme_font_size_override("font_size", 14)
			pending_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
			_su_box.add_child(pending_lbl)
		for i in ups.size():
			var u: Dictionary = ups[i]
			var req_lv := StartUpgrades.unlock_level_of(u, i)
			var u_open := StartUpgrades.unlocked(_selected, String(u.id), lv, App.unlock_all_ships)
			var card := PanelContainer.new()
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var bd: Color = Color("ffdf7a") if req_lv >= 20 else (Color(pal.accent2) if req_lv >= 10 else Color(pal.accent, 0.45))
			if not u_open: bd = Color(0.45, 0.45, 0.55, 0.45)
			card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.85 if u_open else 0.55), bd, 2 if req_lv >= 10 else 1, 8, 10, 6))
			_su_box.add_child(card)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			card.add_child(v)
			var h := HBoxContainer.new()
			v.add_child(h)
			var t := Label.new()
			t.text = "%d. %s" % [i + 1, String(u.name)]
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.add_theme_font_override("font", Fonts.ui_bold())
			t.add_theme_font_size_override("font_size", 15)
			t.add_theme_color_override("font_color", Color.WHITE if u_open else Color(0.65, 0.68, 0.78))
			h.add_child(t)
			var badge := Label.new()
			badge.text = ("해금됨" if u_open else "잠김 · Lv.%d" % req_lv) if req_lv > 1 else "기본"
			badge.add_theme_font_size_override("font_size", 12)
			badge.add_theme_color_override("font_color", Color("7dffb0") if u_open else Color("ff8090"))
			h.add_child(badge)
			var d := Label.new()
			d.text = String(u.desc)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.add_theme_font_size_override("font_size", 12)
			d.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96) if u_open else Color(0.58, 0.6, 0.7))
			v.add_child(d)
	else:
		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_su_box.add_child(scroll)
		var list_box := VBoxContainer.new()
		list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list_box.add_theme_constant_override("separation", 5)
		scroll.add_child(list_box)
		for step_lv in range(1, MetaProgression.SHIP_MAX_LEVEL + 1):
			var t_open := lv >= step_lv
			var is_next := step_lv == lv + 1
			var st := MetaProgression.level_stat_step(_selected, step_lv)
			var rew := MetaProgression.level_up_reward(step_lv, App.pc_mode)
			var sp := ShipTraits.at_level(_selected, step_lv)
			var has_sp := not sp.is_empty()
			var is_major := step_lv % 5 == 0
			var card := PanelContainer.new()
			var bd: Color = Color("ffdf7a") if is_next else ((Color("52f497") if is_major else (Color("7ce8ff") if has_sp else Color(pal.accent, 0.55))) if t_open else Color(0.42, 0.44, 0.54, 0.42))
			card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.90 if t_open or is_next else 0.50), bd, 2 if (t_open or is_next or has_sp) else 1, 8, 10, 5))
			list_box.add_child(card)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			card.add_child(v)
			var h := HBoxContainer.new()
			v.add_child(h)
			var title_txt := "Lv.%d  %s" % [step_lv, String(st.get("label", ""))]
			if has_sp: title_txt += "  ★ %s" % String(sp.name)
			if step_lv == MetaProgression.SU4_UNLOCK_LEVEL: title_txt += "  [시작 강화 4 해금]"
			elif step_lv == MetaProgression.SU5_UNLOCK_LEVEL: title_txt += "  [시작 강화 5 해금]"
			var t := Label.new()
			t.text = title_txt
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.add_theme_font_override("font", Fonts.ui_bold())
			t.add_theme_font_size_override("font_size", 13)
			t.add_theme_color_override("font_color", Color("ffdf7a") if has_sp and t_open else (Color.WHITE if t_open or is_next else Color(0.68, 0.70, 0.80)))
			h.add_child(t)
			var badge := Label.new()
			badge.text = "달성" if t_open else ("다음" if is_next else "Lv.%d" % step_lv)
			badge.add_theme_font_size_override("font_size", 12)
			badge.add_theme_color_override("font_color", Color("52f497") if t_open else (Color("ffdf7a") if is_next else Color("ff8090")))
			h.add_child(badge)
			var tkt_s := " · 뽑기권 +%d장" % int(rew.tickets) if int(rew.tickets) > 0 else ""
			var desc_parts: Array[String] = []
			if has_sp: desc_parts.append(String(sp.desc))
			desc_parts.append("보상: SP +1 · 코인 +%d · 보석 +%d★%s" % [int(rew.coins), int(rew.gems), tkt_s])
			var d := Label.new()
			d.text = "\n".join(desc_parts)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.add_theme_font_size_override("font_size", 12)
			d.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98) if t_open or is_next else Color(0.58, 0.60, 0.70))
			v.add_child(d)

	_ult_lbl.text = "궁극기 · " + Ships.ultimate_text(_selected)

func _lock_tag(sid: String) -> String:
	var info := Economy.unlock_info(sid)
	var k := String(info.kind)
	if k == "coin": return "🔒 %sC" % Badges.with_commas(int(info.coins))
	if k == "gem": return "🔒 %d★" % int(info.gems)
	return "🔒 업적"

func _buy_selected(currency: String) -> void:
	var res := Economy.buy_ship(App.profile, _selected, currency)
	if bool(res.ok):
		App.remember_ship(_selected)
		_status_lbl.text = "기체 해금 및 장착 완료! (공용 SP +1)"
		refresh()
		meta_changed.emit()
		ship_equipped.emit(_selected)
	else:
		_status_lbl.text = String(res.reason)
