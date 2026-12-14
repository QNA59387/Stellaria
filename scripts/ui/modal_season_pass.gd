extends Control
## Season Pass Modal: 20-Tier Free + Gem-Unlockable Premium Reward Track.

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const SeasonPass = preload("res://scripts/meta/season_pass.gd")

signal closed
signal meta_changed

var _tier_lbl: Label
var _xp_bar: ProgressBar
var _prem_btn: Button
var _claim_all_btn: Button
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
	dim.color = Color(0.01, 0.01, 0.04, 0.78)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -460
	frame.offset_right = 460
	frame.offset_top = -295
	frame.offset_bottom = 295
	frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), Color("ffdf6b"), 2, 14, 18, 14))
	add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "🎖  %s" % SeasonPass.SEASON_NAME
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("ffdf6b"))
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(96, 36)
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 14)
	close_btn.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	head.add_child(close_btn)

	# Progress bar + Premium Unlock + Claim All
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 10)
	col.add_child(bar_row)

	var pcol := VBoxContainer.new()
	pcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(pcol)
	_tier_lbl = Label.new()
	_tier_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_tier_lbl.add_theme_font_size_override("font_size", 15)
	_tier_lbl.add_theme_color_override("font_color", Color.WHITE)
	pcol.add_child(_tier_lbl)
	_xp_bar = ProgressBar.new()
	_xp_bar.max_value = float(SeasonPass.XP_PER_TIER)
	_xp_bar.custom_minimum_size = Vector2(0, 12)
	_xp_bar.show_percentage = false
	pcol.add_child(_xp_bar)

	_prem_btn = Button.new()
	_prem_btn.custom_minimum_size = Vector2(210, 42)
	_prem_btn.pressed.connect(_on_buy_premium)
	bar_row.add_child(_prem_btn)

	_claim_all_btn = Button.new()
	_claim_all_btn.custom_minimum_size = Vector2(140, 42)
	_claim_all_btn.pressed.connect(_on_claim_all)
	bar_row.add_child(_claim_all_btn)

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

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var d := SeasonPass.ensure(App.profile)
	var cur := SeasonPass.current_tier(App.profile)
	var xp := SeasonPass.tier_progress_xp(App.profile)
	var prem := bool(d.get("premium", false))
	_tier_lbl.text = "현재 시즌 티어: %d / %d  (다음 티어 XP: %d / %d)" % [cur, SeasonPass.MAX_TIER, xp, SeasonPass.XP_PER_TIER]
	_xp_bar.value = float(xp)

	_prem_btn.text = "✦ 프리미엄 활성화됨" if prem else "✦ 프리미엄 해금 (%d★)" % SeasonPass.PREMIUM_GEM_COST
	_prem_btn.disabled = prem or int(App.profile.get("gems", 0)) < SeasonPass.PREMIUM_GEM_COST
	LobbyTheme.style_button(_prem_btn, Color("3c2808") if not prem else Color("173026"), Color("ffdf6b") if not prem else Color("52f497"), Color.WHITE, 9, 14)

	var unc := SeasonPass.unclaimed_count(App.profile)
	_claim_all_btn.text = "모두 수령 (%d)" % unc if unc > 0 else "수령할 보상 없음"
	_claim_all_btn.disabled = unc <= 0
	LobbyTheme.style_button(_claim_all_btn, Color("173a2c"), Color("52f497"), Color.WHITE, 9, 14)

	for c: Node in _list.get_children(): c.queue_free()
	var cf: Array = d.claimed_free
	var cp: Array = d.claimed_prem
	for entry: Dictionary in SeasonPass.TIERS:
		var t := int(entry.tier)
		var reached := cur >= t
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.92 if reached else 0.55), Color("ffdf6b") if reached else Color(pal.accent, 0.3), 1, 8, 12, 8))
		_list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(h)

		var tlbl := Label.new()
		tlbl.text = "TIER %02d" % t
		tlbl.custom_minimum_size = Vector2(74, 0)
		tlbl.add_theme_font_override("font", Fonts.ui_bold())
		tlbl.add_theme_font_size_override("font_size", 15)
		tlbl.add_theme_color_override("font_color", Color("ffdf6b") if reached else Color(0.55, 0.60, 0.70))
		h.add_child(tlbl)

		# Free Track
		var f_done := t in cf
		var fbtn := Button.new()
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.custom_minimum_size = Vector2(0, 36)
		fbtn.text = "[무료] %s %s" % [String(entry.free.label), "✓" if f_done else ("· 수령" if reached else "· 잠김")]
		fbtn.disabled = f_done or not reached
		LobbyTheme.style_button(fbtn, Color("1b3347") if (reached and not f_done) else Color(pal.bg, 0.8), Color("40dfe8") if not f_done else Color("52f497"), Color.WHITE, 7, 13)
		fbtn.pressed.connect(func() -> void: _on_claim(t, false))
		h.add_child(fbtn)

		# Premium Track
		var p_done := t in cp
		var pbtn := Button.new()
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.custom_minimum_size = Vector2(0, 36)
		pbtn.text = "[✦프리미엄] %s %s" % [String(entry.prem.label), "✓" if p_done else ("· 수령" if (reached and prem) else ("· 패스 필요" if not prem else "· 잠김"))]
		pbtn.disabled = p_done or not reached or not prem
		LobbyTheme.style_button(pbtn, Color("3c280a") if (reached and prem and not p_done) else Color(pal.bg, 0.8), Color("ffdf6b") if not p_done else Color("52f497"), Color.WHITE, 7, 13)
		pbtn.pressed.connect(func() -> void: _on_claim(t, true))
		h.add_child(pbtn)

func _on_buy_premium() -> void:
	var res := SeasonPass.unlock_premium(App.profile)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "✦ 프리미엄 시즌 패스가 해금되었습니다!"
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_claim(tier: int, is_prem: bool) -> void:
	var res := SeasonPass.claim_tier(App.profile, tier, is_prem)
	if bool(res.ok):
		App.save_meta()
		_status_lbl.text = "티어 %d 보상 수령: %s" % [tier, String(res.label)]
		refresh()
		meta_changed.emit()
	else:
		_status_lbl.text = String(res.reason)

func _on_claim_all() -> void:
	var n := SeasonPass.claim_all(App.profile)
	if n > 0:
		App.save_meta()
		_status_lbl.text = "총 %d개의 시즌 패스 보상을 모두 수령했습니다!" % n
		refresh()
		meta_changed.emit()
