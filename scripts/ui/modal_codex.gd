extends Control
## Lobby Codex Modal: browse all-time discovered Meteors, Card Catalog (basic + special),
## and Ship Start Upgrades right from the Lobby!

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
const Ships = preload("res://scripts/core/ships.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const CardRules = preload("res://scripts/core/card_rules.gd")

signal closed

var _subtab := 0 # 0=운석, 1=카드, 2=시작 업그레이드
var _tab_btns: Array[Button] = []
var _list: VBoxContainer
var _count_lbl: Label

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
	frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.bg, 0.98), pal.accent2, 2, 14, 18, 14))
	add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "📖  스텔라리아 도감 (누적 발견 기록)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", pal.accent2)
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(96, 36)
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), pal.accent, Color.WHITE, 8, 14)
	close_btn.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	head.add_child(close_btn)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	for i in 3:
		var lbls := ["☄ 발견한 운석", "🃏 카드 도감 (일반 · 스페셜)", "⚡ 기체 업그레이드 도감"]
		var b := Button.new()
		b.text = lbls[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		b.pressed.connect(func() -> void:
			_subtab = i
			refresh())
		tabs.add_child(b)
		_tab_btns.append(b)

	_count_lbl = Label.new()
	_count_lbl.add_theme_font_size_override("font_size", 13)
	_count_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	col.add_child(_count_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

func refresh() -> void:
	var pal := LobbyTheme.palette(App.profile)
	for i in _tab_btns.size():
		var sel := (i == _subtab)
		LobbyTheme.style_button(_tab_btns[i], Color(pal.accent, 0.45 if sel else 0.14), pal.accent2 if sel else Color(pal.accent, 0.4), Color.WHITE, 8, 14)
	for c: Node in _list.get_children(): c.queue_free()

	if _subtab == 0:
		var lines: Array = Info.tab_lines(Info.METEORS, null, App.source_catalog, App.discovered)
		_count_lbl.text = "지금까지 조우한 운석 누적 기록 (%d종 발견)" % App.discovered.size()
		for line: Variant in lines:
			_add_row(pal, String(line), "", Color("eaf8ff"))
	elif _subtab == 1:
		var stages: Dictionary = CardRules.SPECIAL_STAGES
		_count_lbl.text = "스페셜 카드 %d종 + 전체 속성·능력 카드 목록" % stages.size()
		for sid_k: Variant in stages:
			var arr: Array = stages[sid_k]
			var joined := " / ".join(arr.map(func(x: Variant) -> String: return String(x).replace("\n", " · ")))
			_add_row(pal, "★ [스페셜] %s (최대 %d단계)" % [String(sid_k), arr.size()], joined, Color("ffdf7a"))
		var card_lines: Array = Info.tab_lines(Info.CARDS, null, App.source_catalog, App.discovered)
		for line: Variant in card_lines:
			_add_row(pal, String(line), "", Color("d2dcff"))
	else:
		var total_ups := 0
		for sid: String in Ships.ids():
			var ship := Ships.by_id(sid)
			var ups: Array = StartUpgrades.of(sid)
			total_ups += ups.size()
			var parts: Array[String] = []
			for u: Dictionary in ups:
				parts.append("• %s: %s" % [String(u.get("name", "")), String(u.get("desc", ""))])
			var body := "\n".join(parts) if not parts.is_empty() else "• 전용 시작 업그레이드 준비 중"
			_add_row(pal, "[%s] %s (%s)" % [String(ship.name), String(ship.role), String(ship.ultimate.name)], body, ship.color)
		_count_lbl.text = "전체 %d종 기체 · 시작 업그레이드 %d종 수록" % [Ships.ids().size(), total_ups]

func _add_row(pal: Dictionary, title_txt: String, desc_txt: String, accent: Color) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.88), Color(accent, 0.45), 1, 8, 12, 8))
	_list.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)
	var l1 := Label.new()
	l1.text = title_txt
	l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l1.add_theme_font_override("font", Fonts.ui_bold())
	l1.add_theme_font_size_override("font_size", 14)
	l1.add_theme_color_override("font_color", accent)
	v.add_child(l1)
	if desc_txt != "":
		var l2 := Label.new()
		l2.text = desc_txt
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.add_theme_font_size_override("font_size", 12)
		l2.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		v.add_child(l2)
