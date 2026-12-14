extends Control
## Season Pass Modal: Unified 50-Tier Free + Pro Pass (2,000★ or ₩14,900 · +10 Tiers · +50% XP)
## + Dedicated Quests Tab (Daily 4 Standard + 2 Pro / Weekly 6 Standard + 4 Pro).

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const SeasonPass = preload("res://scripts/meta/season_pass.gd")

signal closed
signal meta_changed

var _active_tab := 0 # 0 = Rewards (50 tiers), 1 = Quests (Daily & Weekly)
var _tab_rewards_btn: Button
var _tab_quests_btn: Button
var _tier_lbl: Label
var _xp_bar: ProgressBar
var _pro_gem_btn: Button
var _pro_cash_btn: Button
var _claim_all_btn: Button
var _col_head: HBoxContainer
var _list: VBoxContainer
var _status_lbl: Label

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
	frame.offset_left = -520
	frame.offset_right = 520
	frame.offset_top = -305
	frame.offset_bottom = 305
	frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), Color("d68bff"), 2, 14, 18, 14))
	add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	frame.add_child(col)

	# Header
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var title := Label.new()
	title.text = "👑  시즌 %d · 프로 패스 (50티어 · ⏳ %d일 후 초기화)" % [SeasonPass.current_cycle(), SeasonPass.days_remaining()]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("ffdf6b"))
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(92, 36)
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 14)
	close_btn.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	head.add_child(close_btn)

	# Progress bar + Pro Pass Purchase (2,000★ / ₩14,900) + Claim All
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 8)
	col.add_child(bar_row)

	var pcol := VBoxContainer.new()
	pcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(pcol)
	_tier_lbl = Label.new()
	_tier_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_tier_lbl.add_theme_font_size_override("font_size", 14)
	_tier_lbl.add_theme_color_override("font_color", Color.WHITE)
	pcol.add_child(_tier_lbl)
	_xp_bar = ProgressBar.new()
	_xp_bar.max_value = float(SeasonPass.XP_PER_TIER)
	_xp_bar.custom_minimum_size = Vector2(0, 12)
	_xp_bar.show_percentage = false
	pcol.add_child(_xp_bar)

	_pro_gem_btn = Button.new()
	_pro_gem_btn.custom_minimum_size = Vector2(188, 42)
	_pro_gem_btn.pressed.connect(func() -> void: _on_buy_pro(true))
	bar_row.add_child(_pro_gem_btn)

	_pro_cash_btn = Button.new()
	_pro_cash_btn.custom_minimum_size = Vector2(170, 42)
	_pro_cash_btn.pressed.connect(func() -> void: _on_buy_pro(false))
	bar_row.add_child(_pro_cash_btn)

	_claim_all_btn = Button.new()
	_claim_all_btn.custom_minimum_size = Vector2(138, 42)
	_claim_all_btn.pressed.connect(_on_claim_all)
	bar_row.add_child(_claim_all_btn)

	# Mode switcher: Rewards (50 Tiers) vs Quests (Daily 4+2 / Weekly 6+4)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	_tab_rewards_btn = Button.new()
	_tab_rewards_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_rewards_btn.custom_minimum_size = Vector2(0, 36)
	_tab_rewards_btn.pressed.connect(func() -> void: open_tab(0))
	tabs.add_child(_tab_rewards_btn)
	_tab_quests_btn = Button.new()
	_tab_quests_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_quests_btn.custom_minimum_size = Vector2(0, 36)
	_tab_quests_btn.pressed.connect(func() -> void: open_tab(1))
	tabs.add_child(_tab_quests_btn)

	# Column header bar (shown on Rewards tab)
	_col_head = HBoxContainer.new()
	_col_head.add_theme_constant_override("separation", 10)
	col.add_child(_col_head)
	var h_tier := Label.new()
	h_tier.text = "티어"
	h_tier.custom_minimum_size = Vector2(72, 0)
	h_tier.add_theme_font_override("font", Fonts.ui_bold())
	h_tier.add_theme_font_size_override("font_size", 13)
	h_tier.add_theme_color_override("font_color", Color("a8b8d8"))
	_col_head.add_child(h_tier)
	for pair: Array in [["무료 패스 (50티어)", Color("40dfe8")], ["👑 프로 패스 (+10티어 · 패스 XP +50% · 보석 1,000★ 환급 · 프로 퀘스트)", Color("d68bff")]]:
		var hl := Label.new()
		hl.text = String(pair[0])
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.add_theme_font_override("font", Fonts.ui_bold())
		hl.add_theme_font_size_override("font_size", 13)
		hl.add_theme_color_override("font_color", pair[1])
		_col_head.add_child(hl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color("7dffb0"))
	col.add_child(_status_lbl)

func open_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, 1)
	refresh()

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var d := SeasonPass.ensure(App.profile)
	var cur := SeasonPass.current_tier(App.profile)
	var xp := SeasonPass.tier_progress_xp(App.profile)
	var pro := bool(d.get("pro", false))
	var xp_tag := "  ·  👑 XP +50% 적용 중" if pro else ""
	_tier_lbl.text = "현재 티어: %d / %d  (다음 티어 XP: %d / %d%s)" % [cur, SeasonPass.MAX_TIER, xp, SeasonPass.XP_PER_TIER, xp_tag]
	_xp_bar.value = float(xp)

	if pro:
		_pro_gem_btn.text = "👑 프로 패스 활성화됨"
		_pro_gem_btn.disabled = true
		_pro_cash_btn.visible = false
	else:
		_pro_gem_btn.text = "👑 프로 패스 (%d★)" % SeasonPass.PRO_GEM_COST
		_pro_gem_btn.disabled = int(App.profile.get("gems", 0)) < SeasonPass.PRO_GEM_COST
		_pro_cash_btn.visible = true
		_pro_cash_btn.text = "💳 프로 패스 (₩%d)" % SeasonPass.PRO_KRW_PRICE
		_pro_cash_btn.disabled = false
	var pro_tip := "프로 패스 혜택:\n• 즉시 +10티어 지급\n• 모든 패스 경험치 +50% 추가\n• 50티어 완주 시 보석 총 1,000★ 획득\n• 고가성비 프로 전용 퀘스트 (일간 2 + 주간 4) 해금"
	_pro_gem_btn.tooltip_text = pro_tip
	_pro_cash_btn.tooltip_text = pro_tip
	LobbyTheme.style_button(_pro_gem_btn, Color("361452") if not pro else Color("173026"), Color("d68bff") if not pro else Color("52f497"), Color.WHITE, 9, 13)
	LobbyTheme.style_button(_pro_cash_btn, Color("442010"), Color("ffdf6b"), Color.WHITE, 9, 13)

	var unc_rw := SeasonPass.unclaimed_reward_count(App.profile)
	var unc_q := SeasonPass.unclaimed_quest_count(App.profile)
	_tab_rewards_btn.text = "🎁 보상 트랙 50티어 (%d)" % unc_rw if unc_rw > 0 else "🎁 보상 트랙 (50티어)"
	_tab_quests_btn.text = "📋 패스 퀘스트 · 수령 가능 (%d)" % unc_q if unc_q > 0 else "📋 패스 퀘스트 (일간 4+2 / 주간 6+4)"
	LobbyTheme.style_button(_tab_rewards_btn, Color("241c4a") if _active_tab == 0 else Color(pal.panel, 0.8), Color("ffdf6b") if _active_tab == 0 else Color(pal.accent, 0.4), Color.WHITE, 8, 14)
	LobbyTheme.style_button(_tab_quests_btn, Color("241c4a") if _active_tab == 1 else Color(pal.panel, 0.8), Color("d68bff") if _active_tab == 1 else Color(pal.accent, 0.4), Color.WHITE, 8, 14)

	var active_unc := unc_rw if _active_tab == 0 else unc_q
	_claim_all_btn.text = ("모두 수령 (%d)" % active_unc) if active_unc > 0 else "수령 없음"
	_claim_all_btn.disabled = active_unc <= 0
	LobbyTheme.style_button(_claim_all_btn, Color("173a2c"), Color("52f497"), Color.WHITE, 9, 13)

	_col_head.visible = (_active_tab == 0)
	for c: Node in _list.get_children(): c.queue_free()
	if _active_tab == 0:
		_build_rewards_list(pal, d, cur, pro)
	else:
		_build_quests_list(pal, pro)

func _build_rewards_list(pal: Dictionary, d: Dictionary, cur: int, pro: bool) -> void:
	var cf: Array = d.claimed_free
	var cpro: Array = d.claimed_pro
	for entry: Dictionary in SeasonPass.TIERS:
		var t := int(entry.tier)
		var reached := cur >= t
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92 if reached else 0.55), Color("d68bff") if reached else Color(pal.accent, 0.28), 1, 8, 10, 6))
		_list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)

		var tlbl := Label.new()
		tlbl.text = "TIER %02d" % t
		tlbl.custom_minimum_size = Vector2(68, 0)
		tlbl.add_theme_font_override("font", Fonts.ui_bold())
		tlbl.add_theme_font_size_override("font_size", 14)
		tlbl.add_theme_color_override("font_color", Color("ffdf6b") if reached else Color(0.55, 0.60, 0.70))
		h.add_child(tlbl)

		var f_done := t in cf
		var fbtn := Button.new()
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.custom_minimum_size = Vector2(0, 34)
		fbtn.text = "[무료] %s %s" % [String(entry.free.label), "✓" if f_done else ("· 수령" if reached else "· 잠김")]
		fbtn.disabled = f_done or not reached
		LobbyTheme.style_button(fbtn, Color("1b3347") if (reached and not f_done) else Color(pal.bg, 0.8), Color("40dfe8") if not f_done else Color("52f497"), Color.WHITE, 7, 13)
		fbtn.pressed.connect(func() -> void: _on_claim_reward(t, "free"))
		h.add_child(fbtn)

		var p_done := t in cpro
		var pbtn := Button.new()
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.custom_minimum_size = Vector2(0, 34)
		pbtn.text = "[👑프로] %s %s" % [String(entry.pro.label), "✓" if p_done else ("· 수령" if (reached and pro) else ("· 프로 패스 필요" if not pro else "· 잠김"))]
		pbtn.disabled = p_done or not reached or not pro
		LobbyTheme.style_button(pbtn, Color("361452") if (reached and pro and not p_done) else Color(pal.bg, 0.8), Color("d68bff") if not p_done else Color("52f497"), Color.WHITE, 7, 13)
		pbtn.pressed.connect(func() -> void: _on_claim_reward(t, "pro"))
		h.add_child(pbtn)

func _build_quests_list(pal: Dictionary, pro: bool) -> void:
	_add_quest_section(pal, "☀  일간 패스 퀘스트  (일반 4개 · 👑 프로 전용 2개 · 매일 초기화)", SeasonPass.DAILY_QUESTS, pro)
	_add_quest_section(pal, "📅  주간 패스 퀘스트  (일반 6개 · 👑 프로 전용 4개 · 매주 초기화)", SeasonPass.WEEKLY_QUESTS, pro)

func _add_quest_section(pal: Dictionary, heading: String, quests: Array, pro: bool) -> void:
	var hl := Label.new()
	hl.text = heading
	hl.add_theme_font_override("font", Fonts.ui_bold())
	hl.add_theme_font_size_override("font_size", 15)
	hl.add_theme_color_override("font_color", Color("ffdf6b"))
	_list.add_child(hl)
	for q: Dictionary in quests:
		var qid := String(q.id)
		var is_pro_q := bool(q.pro)
		var prog := SeasonPass.quest_progress(App.profile, q)
		var target := int(q.target)
		var done := SeasonPass.quest_claimed(App.profile, q)
		var ready := SeasonPass.quest_ready(App.profile, q)
		var xp_show := int(round(float(q.xp) * (SeasonPass.PRO_XP_MULT if pro else 1.0)))

		var card := PanelContainer.new()
		var border := Color("d68bff") if is_pro_q else Color("40dfe8")
		if ready: border = Color("52f497")
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.94 if not done else 0.50), border, 2 if is_pro_q else 1, 8, 12, 8))
		_list.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		h.add_child(info)
		var nl := Label.new()
		nl.text = "%s   (%d / %d)   ·   +%d 패스 XP%s" % [String(q.name), prog, target, xp_show, " (프로 +50%)" if pro else ""]
		nl.add_theme_font_override("font", Fonts.ui_bold())
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", Color("e8b8ff") if is_pro_q else Color.WHITE)
		info.add_child(nl)
		var dl := Label.new()
		dl.text = String(q.desc)
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", Color("a8b8d8"))
		info.add_child(dl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(148, 36)
		if done:
			btn.text = "✓ 수령 완료"
			btn.disabled = true
		elif is_pro_q and not pro:
			btn.text = "👑 프로 패스 필요"
			btn.disabled = true
		elif ready:
			btn.text = "보상 수령 (+%d XP)" % xp_show
			btn.disabled = false
		else:
			btn.text = "진행 중 (%d%%)" % int(float(prog) / maxf(1.0, float(target)) * 100.0)
			btn.disabled = true
		LobbyTheme.style_button(btn, Color("173a2c") if ready else (Color("361452") if (is_pro_q and not pro) else Color(pal.bg, 0.8)), Color("52f497") if ready else border, Color.WHITE, 7, 12)
		btn.pressed.connect(func() -> void: _on_claim_quest(qid))
		h.add_child(btn)

func _on_buy_pro(use_gems: bool) -> void:
	var res := SeasonPass.unlock_pro(App.profile, use_gems)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "👑 프로 패스 활성화! 즉시 +%d티어 · 패스 XP +50% · 프로 퀘스트 해금!" % int(res.tiered_up)
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_claim_reward(tier: int, track: String) -> void:
	var res := SeasonPass.claim_track(App.profile, tier, track)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "티어 %d 보상 수령: %s" % [tier, String(res.label)]
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_claim_quest(qid: String) -> void:
	var res := SeasonPass.claim_quest(App.profile, qid)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "퀘스트 완료! [%s] +%d 패스 XP 획득!" % [String(res.name), int(res.xp_gained)]
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_claim_all() -> void:
	if _active_tab == 0:
		var n := SeasonPass.claim_all(App.profile)
		if n > 0:
			App.save_meta()
			_status_lbl.text = "총 %d개의 패스 보상을 모두 수령했습니다!" % n
			refresh()
			meta_changed.emit()
	else:
		var qr := SeasonPass.claim_all_quests(App.profile)
		if int(qr.count) > 0:
			App.save_meta()
			_status_lbl.text = "퀘스트 %d개 일괄 수령! 총 +%d 패스 XP 획득!" % [int(qr.count), int(qr.xp_gained)]
			refresh()
			meta_changed.emit()
