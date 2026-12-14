extends Control
## Lobby Codex Modal rebuilt on the exact in-game CodexBook layout (left list + search/filter + right detail page):
## - Tab 0: 운석 도감 (CodexBook Info.METEORS — rotating previews, all-time discovered records)
## - Tab 1: 카드 · 특전 도감 (CodexBook Info.CARDS — rarity bars, attributes, stages, perks, filters)
## - Tab 2: 버프 도감 (CodexBook Info.BUFFS — orb previews & drop rules)
## - Tab 3: 기체 업그레이드 도감 (matching left ship list + right Start Upgrades 5 + Level Traits 12 page)

const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Info = preload("res://scripts/ui/info_panel.gd")
const PanelView = preload("res://scripts/ui/panel_view.gd")
const CodexBook = preload("res://scripts/ui/codex_book.gd")
const State = preload("res://scripts/core/run_state.gd")
const Ships = preload("res://scripts/core/ships.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const ShipTraits = preload("res://scripts/meta/ship_traits.gd")

signal closed

var _subtab := 0 # 0=운석, 1=카드·특전, 2=버프, 3=기체 업그레이드
var _selected_ship_idx := 0
var _tab_btns: Array[Button] = []
var _body_host: Control
var _panel_view: RefCounted
var _dummy_state: RefCounted

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dummy_state = State.new()
	_dummy_state.setup(App.source_catalog, 1)
	_dummy_state.apply_ship(App.selected_ship)
	_panel_view = PanelView.new()
	_panel_view.setup(_dummy_state, App.source_catalog, App.discovered, true)
	_build()
	refresh()

func _build() -> void:
	var pal := LobbyTheme.palette(App.profile)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.01, 0.04, 0.82)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.offset_left = -520
	frame.offset_right = 520
	frame.offset_top = -315
	frame.offset_bottom = 315
	frame.add_theme_stylebox_override("panel", LobbyTheme.box(Color(0.03, 0.05, 0.11, 0.98), Color(0.28, 0.85, 1.0, 0.72), 2, 14, 18, 14))
	add_child(frame)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "📖  스텔라리아 도감"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0))
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "닫기  /  ESC"
	close_btn.custom_minimum_size = Vector2(118, 36)
	LobbyTheme.style_button(close_btn, Color(pal.panel, 0.95), Color(0.35, 0.82, 1.0), Color.WHITE, 8, 13)
	close_btn.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	head.add_child(close_btn)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	var lbls := ["☄  운석 도감", "🃏  카드 · 특전 도감", "✨  버프 도감", "⚡  기체 업그레이드 도감"]
	for i in lbls.size():
		var b := Button.new()
		b.text = lbls[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		var idx := i
		b.pressed.connect(func() -> void:
			_subtab = idx
			refresh())
		tabs.add_child(b)
		_tab_btns.append(b)

	_body_host = VBoxContainer.new()
	_body_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_body_host)

func select_tab(idx: int) -> void:
	_subtab = clampi(idx, 0, 3)
	refresh()

func refresh() -> void:
	for i in _tab_btns.size():
		var sel := (i == _subtab)
		LobbyTheme.style_button(_tab_btns[i], Color(0.08, 0.25, 0.38, 0.95) if sel else Color(0.04, 0.08, 0.16, 0.90),
			Color(0.38, 0.90, 1.0) if sel else Color(0.28, 0.55, 0.72, 0.45), Color.WHITE, 8, 14)
	for c: Node in _body_host.get_children():
		_body_host.remove_child(c)
		c.queue_free()

	if _subtab == 0:
		var book := CodexBook.new()
		book.size_flags_vertical = Control.SIZE_EXPAND_FILL
		book.setup(_panel_view, Info.METEORS, "LobbyCodexMeteors", false)
		_body_host.add_child(book)
	elif _subtab == 1:
		var book := CodexBook.new()
		book.size_flags_vertical = Control.SIZE_EXPAND_FILL
		book.setup(_panel_view, Info.CARDS, "LobbyCodexCards", false)
		_body_host.add_child(book)
	elif _subtab == 2:
		var book := CodexBook.new()
		book.size_flags_vertical = Control.SIZE_EXPAND_FILL
		book.setup(_panel_view, Info.BUFFS, "LobbyCodexBuffs", false)
		_body_host.add_child(book)
	else:
		_build_ship_upgrades_book()

## Matches the exact in-game CodexBook two-pane layout (left ship list + right rich detail page).
func _build_ship_upgrades_book() -> void:
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	_body_host.add_child(split)

	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(260, 0)
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(left_scroll)
	var left_list := VBoxContainer.new()
	left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_list.add_theme_constant_override("separation", 5)
	left_scroll.add_child(left_list)

	var ids := Ships.ids()
	_selected_ship_idx = clampi(_selected_ship_idx, 0, maxi(0, ids.size() - 1))
	for i in ids.size():
		var sid := ids[i]
		var ship := Ships.by_id(sid)
		var neon: Color = ship.style.get("neon", Color("40dfe8"))
		var sel := (i == _selected_ship_idx)
		var b := Button.new()
		b.text = "%s  ·  %s" % [String(ship.name), String(ship.attr)]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(246, 36)
		LobbyTheme.style_button(b, Color(neon, 0.28) if sel else Color(0.04, 0.08, 0.16, 0.90),
			neon if sel else Color(neon, 0.40), Color.WHITE if sel else Color(0.82, 0.88, 0.96), 7, 13)
		var idx := i
		b.pressed.connect(func() -> void:
			_selected_ship_idx = idx
			refresh())
		left_list.add_child(b)

	# Right detail page (styled identically to CodexBook's right page!)
	var page := PanelContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cur_id := ids[_selected_ship_idx]
	var cur_ship := Ships.by_id(cur_id)
	var cur_neon: Color = cur_ship.style.get("neon", Color("40dfe8"))
	page.add_theme_stylebox_override("panel", LobbyTheme.box(Color(0.04, 0.07, 0.14, 0.96), Color(cur_neon, 0.60), 2, 10, 16, 12))
	split.add_child(page)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(rscroll)
	var rcol := VBoxContainer.new()
	rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rcol.add_theme_constant_override("separation", 8)
	rscroll.add_child(rcol)

	var h1 := Label.new()
	h1.text = "%s  (%s · %s)" % [String(cur_ship.name), String(cur_ship.role), String(cur_ship.attr)]
	h1.add_theme_font_override("font", Fonts.ui_bold())
	h1.add_theme_font_size_override("font_size", 21)
	h1.add_theme_color_override("font_color", cur_neon)
	rcol.add_child(h1)

	var u_info: Dictionary = cur_ship.ultimate
	var ulbl := Label.new()
	ulbl.text = "궁극기 [%s]: %s" % [String(u_info.get("name", "")), String(u_info.get("desc", ""))]
	ulbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ulbl.add_theme_font_size_override("font_size", 13)
	ulbl.add_theme_color_override("font_color", Color("ffdf7a"))
	rcol.add_child(ulbl)

	var s_head := Label.new()
	s_head.text = "── 시작 업그레이드 (5종) ──"
	s_head.add_theme_font_override("font", Fonts.ui_bold())
	s_head.add_theme_font_size_override("font_size", 15)
	s_head.add_theme_color_override("font_color", Color("7ce8ff"))
	rcol.add_child(s_head)

	var ups: Array = StartUpgrades.of(cur_id)
	for ui in ups.size():
		var u: Dictionary = ups[ui]
		var ulv := StartUpgrades.unlock_level_of(u, ui)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(0.06, 0.10, 0.20, 0.90), Color(cur_neon, 0.35), 1, 8, 10, 7))
		rcol.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)
		var t1 := Label.new()
		t1.text = "%d. %s  %s" % [ui + 1, String(u.get("name", "")), "(Lv.%d 해금)" % ulv if ulv > 0 else "(기본 해금)"]
		t1.add_theme_font_override("font", Fonts.ui_bold())
		t1.add_theme_font_size_override("font_size", 14)
		t1.add_theme_color_override("font_color", Color.WHITE)
		cv.add_child(t1)
		var t2 := Label.new()
		t2.text = String(u.get("desc", "")) + (("\n※ " + String(u.note)) if String(u.get("note", "")) != "" else "")
		t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t2.add_theme_font_size_override("font_size", 12)
		t2.add_theme_color_override("font_color", Color(0.84, 0.89, 0.97))
		cv.add_child(t2)

	var tr_head := Label.new()
	tr_head.text = "── 레벨 특수 강화 (Lv.3~30 · 12종) ──"
	tr_head.add_theme_font_override("font", Fonts.ui_bold())
	tr_head.add_theme_font_size_override("font_size", 15)
	tr_head.add_theme_color_override("font_color", Color("c9a2ff"))
	rcol.add_child(tr_head)

	for tr: Dictionary in ShipTraits.of(cur_id):
		var tl := Label.new()
		tl.text = "• Lv.%d [%s] — %s" % [int(tr.lv), String(tr.name), String(tr.desc)]
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.add_theme_font_size_override("font_size", 12)
		tl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
		rcol.add_child(tl)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("pause_codex") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
		queue_free()
