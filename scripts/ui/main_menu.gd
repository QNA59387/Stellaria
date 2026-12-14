extends Control
## P8-00/01 D6 Mobile-Game-Style Lobby shell; each launch creates an independent Run scene.
## Features: Top bar (Account Lv + 2 currencies: Coins & Minecraft Nether-Star Gems),
## Bottom 5-tab nav bar with LARGE elevated center Battle tab, Center neon hexagon portal
## with live floating selected ship, Difficulty & Coin Bonus cards, Neon scanline Launch CTA,
## Left/Right quick-icon rails, and full Base Upgrades / Skill Tree / Hangar / Shop / Chests / Achievements UI.

const Ranking = preload("res://scripts/ui/ranking.gd")
const ShipSelect = preload("res://scripts/ui/ship_select.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const DisplaySettings = preload("res://scripts/ui/display_settings.gd")
const Nebula = preload("res://scripts/ui/nebula_backdrop.gd")
const Heading = preload("res://scripts/ui/panel_heading.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")
const AimPoint = preload("res://scripts/ui/aim_point.gd")
const MusicDirector = preload("res://scripts/core/music_director.gd")
const VersusSetup = preload("res://scripts/ui/versus_setup.gd")
const CoopSetup = preload("res://scripts/ui/coop_setup.gd")
const LobbyTheme = preload("res://scripts/ui/lobby_theme.gd")
const TabBaseUpgrades = preload("res://scripts/ui/tab_base_upgrades.gd")
const TabSkillTree = preload("res://scripts/ui/tab_skill_tree.gd")
const TabHangar = preload("res://scripts/ui/tab_hangar.gd")
const TabShop = preload("res://scripts/ui/tab_shop.gd")
const ModalChests = preload("res://scripts/ui/modal_chests.gd")
const ModalAchievements = preload("res://scripts/ui/modal_achievements.gd")
const ModalSystemMenu = preload("res://scripts/ui/modal_system_menu.gd")
const ModalProfile = preload("res://scripts/ui/modal_profile.gd")
const ModalSeasonPass = preload("res://scripts/ui/modal_season_pass.gd")
const ModalCodex = preload("res://scripts/ui/modal_codex.gd")
const ModalSocial = preload("res://scripts/ui/modal_social.gd")
const ModalWorkshop = preload("res://scripts/ui/modal_workshop.gd")
const ModalRoomBrowser = preload("res://scripts/ui/modal_room_browser.gd")
const ModalBag = preload("res://scripts/ui/modal_bag.gd")
const ChatBox = preload("res://scripts/ui/chat_box.gd")
const ThemeAtmosphere = preload("res://scripts/ui/theme_atmosphere.gd")
const SeasonPass = preload("res://scripts/meta/season_pass.gd")
const PlayerProfile = preload("res://scripts/meta/player_profile.gd")
const Mailbox = preload("res://scripts/meta/mailbox.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const Economy = preload("res://scripts/meta/economy.gd")
const MetaProgression = preload("res://scripts/meta/meta_progression.gd")
const MetaProfile = preload("res://scripts/meta/meta_profile.gd")
const Chests = preload("res://scripts/meta/chests.gd")
const Achievements = preload("res://scripts/meta/achievements.gd")

const FONT_TITLE := preload("res://assets/fonts/BlackHanSans-Regular.ttf")

var open_button: Button
var entries: Control
var ranking: Control
var ship_select: Control
var display_panel: Control
var guide: Control
var versus_setup: Control
var coop_setup: Control
var chest_modal: Control
var ach_modal: Control
var sys_menu_modal: Control
var profile_modal: Control
var season_modal: Control
var codex_modal: Control
var social_modal: Control
var workshop_modal: Control
var room_modal: Control
var bag_modal: Control
var _bag_btn: Button
var _atmosphere: Control
var _chat_box: PanelContainer
var _season_btn: Button
var _codex_btn: Button
var _social_btn: Button
var _profile_btn: Button
var menu_music: AudioStreamPlayer
var _menu_music_key := ""
var pending_tutorial := false

# Lobby state & dynamic references
var active_tab := 2 # 0: 기본 강화, 1: 스킬 트리, 2: 전투 (center!), 3: 기체, 4: 상점
var _bg_rect: ColorRect
var _nebula: Control
var _top_bar: PanelContainer
var _bottom_bar: PanelContainer
var _tab_title_lbl: Label
var _acct_lv_lbl: Label
var _acct_xp_bar: ProgressBar
var _coin_pill: Control
var _gem_pill: Control
var _ticket_pill: Control
var _content_host: Control
var _battle_view: Control
var _tab_views: Dictionary = {}
var _nav_buttons: Array[Button] = []
var _portal: Control
var _ship_chip_btn: Button
var _coin_bonus_lbl: Label
var _diff_name_lbl: Label
var _diff_mult_lbl: Label
var _milestone_row: HBoxContainer
var _ach_btn: Button
var _daily_btn: Button
var _chest_btn: Button
var _versus_btn: Button
var _coop_btn: Button
var _workshop_btn: Button
var _ranking_btn: Button
var _mail_btn: Button
var _notes_btn: Button
var _menu_btn: Button

func _ready() -> void:
	MetaProfile.ensure(App.profile)
	App.custom_rules = {}
	LobbyTheme.preview_theme_id = ""
	theme = Fonts.make_theme(20)
	_start_menu_music()
	var pal := LobbyTheme.palette(App.profile)
	_bg_rect = ColorRect.new()
	_bg_rect.color = pal.bg
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)
	_nebula = Nebula.new()
	add_child(_nebula)
	_apply_nebula_tint(pal)
	_atmosphere = ThemeAtmosphere.new()
	_atmosphere.configure(pal)
	add_child(_atmosphere)

	entries = Control.new()
	entries.name = "LobbyEntries"
	entries.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(entries)

	var shell := Control.new()
	shell.name = "LobbyShell"
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entries.add_child(shell)

	_build_top_bar(shell, pal)
	_content_host = Control.new()
	_content_host.name = "TabContent"
	_content_host.position = Vector2(0, 56)
	_content_host.size = Vector2(1280, 578)
	shell.add_child(_content_host)

	_build_battle_view(pal)
	_build_bottom_nav(shell, pal)
	_wire_focus_chain()
	switch_tab(2)
	_refresh_lobby()
	open_button.grab_focus()

	# Menus and gameplay use the same high-contrast aiming pointer.
	var pointer_layer := CanvasLayer.new()
	pointer_layer.layer = 100
	pointer_layer.name = "PointerLayer"
	add_child(pointer_layer)
	var aim_point := AimPoint.new()
	aim_point.name = "AimPoint"
	pointer_layer.add_child(aim_point)
	if "--capture-phase1" in OS.get_cmdline_user_args():
		_capture()

func _build_top_bar(parent: Control, pal: Dictionary) -> void:
	_top_bar = PanelContainer.new()
	_top_bar.position = Vector2(0, 0)
	_top_bar.size = Vector2(1280, 56)
	_top_bar.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.94), Color(pal.accent, 0.45), 1, 0, 18, 6))
	parent.add_child(_top_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_top_bar.add_child(row)

	# Account Lv + Nickname clickable Profile Button + XP bar
	_profile_btn = Button.new()
	_profile_btn.name = "ProfileButton"
	_profile_btn.custom_minimum_size = Vector2(204, 42)
	_profile_btn.tooltip_text = "내 프로필 · 누적 통계 · 드라이브 이름/카드 꾸미기"
	_profile_btn.pressed.connect(open_profile)
	LobbyTheme.style_button(_profile_btn, Color(pal.bg, 0.85), Color(pal.accent2, 0.65), pal.accent2, 8, 13)
	row.add_child(_profile_btn)
	var acct_box := VBoxContainer.new()
	acct_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	acct_box.offset_left = 8; acct_box.offset_right = -8; acct_box.offset_top = 4; acct_box.offset_bottom = -4
	acct_box.alignment = BoxContainer.ALIGNMENT_CENTER
	acct_box.add_theme_constant_override("separation", 2)
	acct_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_profile_btn.add_child(acct_box)
	_acct_lv_lbl = Label.new()
	_acct_lv_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_acct_lv_lbl.add_theme_font_size_override("font_size", 13)
	_acct_lv_lbl.add_theme_color_override("font_color", pal.accent2)
	_acct_lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	acct_box.add_child(_acct_lv_lbl)
	_acct_xp_bar = ProgressBar.new()
	_acct_xp_bar.custom_minimum_size = Vector2(180, 6)
	_acct_xp_bar.show_percentage = false
	_acct_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	acct_box.add_child(_acct_xp_bar)

	_tab_title_lbl = Label.new()
	_tab_title_lbl.text = "전투"
	_tab_title_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_tab_title_lbl.add_theme_font_size_override("font_size", 20)
	_tab_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	row.add_child(_tab_title_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	# 2 Currencies: Coins + Minecraft Nether Star Gems (+ Tickets if > 0)
	_coin_pill = LobbyTheme.CurrencyPill.new()
	_coin_pill.set("kind", "coins")
	_coin_pill.set("bg", pal.bg)
	_coin_pill.set("accent", pal.accent)
	row.add_child(_coin_pill)

	_gem_pill = LobbyTheme.CurrencyPill.new()
	_gem_pill.set("kind", "gems")
	_gem_pill.set("bg", pal.bg)
	_gem_pill.set("accent", pal.accent)
	row.add_child(_gem_pill)

	_ticket_pill = LobbyTheme.CurrencyPill.new()
	_ticket_pill.set("kind", "tickets")
	_ticket_pill.set("bg", pal.bg)
	_ticket_pill.set("accent", pal.accent)
	_ticket_pill.custom_minimum_size = Vector2(88, 36)
	row.add_child(_ticket_pill)

	_bag_btn = Button.new()
	_bag_btn.name = "BagBtn"
	_bag_btn.text = "🎒 가방"
	_bag_btn.custom_minimum_size = Vector2(102, 36)
	_bag_btn.tooltip_text = "가방 (보유 소모품 · 상자 · 패스 · 꾸미기 · 기체 전체)"
	LobbyTheme.style_button(_bag_btn, Color(pal.panel, 0.92), pal.accent2, Color.WHITE, 10, 14)
	_bag_btn.pressed.connect(open_bag)
	row.add_child(_bag_btn)

	_menu_btn = ModalSystemMenu.HamburgerButton.new()
	_menu_btn.name = "SystemMenuBtn"
	_menu_btn.set("accent", pal.accent2)
	_menu_btn.tooltip_text = "메뉴 (우편함 · 업데이트 내역 · 설정 · 게임 안내 · 종료)"
	_menu_btn.pressed.connect(func() -> void: open_system_menu(0))
	row.add_child(_menu_btn)

func _build_battle_view(pal: Dictionary) -> void:
	_battle_view = Control.new()
	_battle_view.name = "BattleTab"
	_battle_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content_host.add_child(_battle_view)

	# --- LEFT QUICK-ICON RAIL ---
	var left_rail := VBoxContainer.new()
	left_rail.position = Vector2(36, 26)
	left_rail.size = Vector2(204, 490)
	left_rail.add_theme_constant_override("separation", 10)
	_battle_view.add_child(left_rail)

	_season_btn = _rail_button(left_rail, "🎖  시즌 패스", Color("ffdf6b"), open_season_pass)
	_ach_btn = _rail_button(left_rail, "🏆  업적", Color("ffdf7a"), open_achievements)
	_daily_btn = _rail_button(left_rail, "★  일일 보상", Color("8fd8ff"), func() -> void:
		switch_tab(4)
		if _tab_views.has(4): _tab_views[4].call("open_subtab", 2))
	_versus_btn = _rail_button(left_rail, "대결  ·  봇 상대", Color("ff6c90"), open_versus)
	_coop_btn = _rail_button(left_rail, "협동  ·  봇과 함께", Color("52f497"), open_coop)
	_workshop_btn = _rail_button(left_rail, "🛠  커스텀 (워크샵)", Color("c9a2ff"), open_workshop)

	# --- RIGHT QUICK-ICON RAIL ---
	var right_rail := VBoxContainer.new()
	right_rail.position = Vector2(1040, 26)
	right_rail.size = Vector2(204, 490)
	right_rail.add_theme_constant_override("separation", 10)
	_battle_view.add_child(right_rail)

	_chest_btn = _rail_button(right_rail, "🎁  상자함", Color("ffbe47"), open_chests)
	_codex_btn = _rail_button(right_rail, "📖  도감", Color("7ce8ff"), open_codex)
	_social_btn = _rail_button(right_rail, "👥  친구 · 파티", Color("52f497"), open_social)
	_ranking_btn = _rail_button(right_rail, "랭킹  /  R", pal.accent2, open_ranking)
	_mail_btn = _rail_button(right_rail, "📬  우편함", Color("ffdf7a"), func() -> void: open_system_menu(1))
	_notes_btn = _rail_button(right_rail, "📋  업데이트", Color("b59cff"), func() -> void: open_system_menu(2))

	# Global Lobby Chat widget (bottom-left of battle tab)
	_chat_box = ChatBox.new()
	_chat_box.name = "GlobalChatBox"
	_chat_box.setup("글로벌 채팅", false)
	_chat_box.position = Vector2(36, 526)
	_battle_view.add_child(_chat_box)

	# --- CENTER HERO COLUMN (matching The Tower mobile reference + floating ship!) ---
	var center := VBoxContainer.new()
	center.position = Vector2(430, 8)
	center.size = Vector2(420, 560)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 9)
	_battle_view.add_child(center)

	var brand := Label.new()
	brand.text = "STELLARIA"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_font_override("font", FONT_TITLE)
	brand.add_theme_font_size_override("font_size", 34)
	brand.add_theme_color_override("font_color", Color("d2d8ff"))
	brand.add_theme_color_override("font_outline_color", Color(pal.accent, 0.75))
	brand.add_theme_constant_override("outline_size", 6)
	center.add_child(brand)

	# Glowing Hexagon Portal with currently selected ship floating live!
	_portal = LobbyTheme.HexPortal.new()
	_portal.custom_minimum_size = Vector2(260, 198)
	_portal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(_portal)

	# Ship quick-chip button right under the hexagon
	_ship_chip_btn = Button.new()
	_ship_chip_btn.custom_minimum_size = Vector2(260, 34)
	_ship_chip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	LobbyTheme.style_button(_ship_chip_btn, Color(pal.panel, 0.92), pal.accent, Color.WHITE, 8, 15)
	_ship_chip_btn.pressed.connect(func() -> void: switch_tab(3))
	center.add_child(_ship_chip_btn)

	# Total Coin Bonus Strip (matching reference's '총 코인 보너스' card)
	var bonus_card := PanelContainer.new()
	bonus_card.custom_minimum_size = Vector2(360, 48)
	bonus_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bonus_card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.88), Color(pal.accent, 0.45), 1, 8, 14, 6))
	center.add_child(bonus_card)
	var bcol := VBoxContainer.new()
	bcol.alignment = BoxContainer.ALIGNMENT_CENTER
	bcol.add_theme_constant_override("separation", 1)
	bonus_card.add_child(bcol)
	var btitle := Label.new()
	btitle.text = "총 코인 보너스"
	btitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btitle.add_theme_font_size_override("font_size", 12)
	btitle.add_theme_color_override("font_color", Color(0.74, 0.78, 0.92))
	bcol.add_child(btitle)
	_coin_bonus_lbl = Label.new()
	_coin_bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coin_bonus_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_coin_bonus_lbl.add_theme_font_size_override("font_size", 16)
	_coin_bonus_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	bcol.add_child(_coin_bonus_lbl)

	# Difficulty Selector Card (< 보통 > + 3-Node Milestone Track: 중간 보스 — 최종 보스 — 100만점)
	var diff_card := PanelContainer.new()
	diff_card.custom_minimum_size = Vector2(390, 108)
	diff_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	diff_card.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.90), Color(pal.accent2, 0.45), 1, 8, 12, 6))
	center.add_child(diff_card)
	var dcol := VBoxContainer.new()
	dcol.alignment = BoxContainer.ALIGNMENT_CENTER
	dcol.add_theme_constant_override("separation", 2)
	diff_card.add_child(dcol)
	var dtitle := Label.new()
	dtitle.text = "난이도"
	dtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dtitle.add_theme_font_size_override("font_size", 12)
	dtitle.add_theme_color_override("font_color", Color(0.74, 0.78, 0.92))
	dcol.add_child(dtitle)
	var drow := HBoxContainer.new()
	drow.alignment = BoxContainer.ALIGNMENT_CENTER
	drow.add_theme_constant_override("separation", 18)
	dcol.add_child(drow)
	var d_prev := Button.new()
	d_prev.text = "◀"
	d_prev.custom_minimum_size = Vector2(38, 28)
	LobbyTheme.style_button(d_prev, Color(pal.bg, 0.85), Color(pal.accent2, 0.5), Color.WHITE, 6, 14)
	d_prev.pressed.connect(_cycle_difficulty.bind(-1))
	drow.add_child(d_prev)
	_diff_name_lbl = Label.new()
	_diff_name_lbl.custom_minimum_size = Vector2(130, 0)
	_diff_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_name_lbl.add_theme_font_override("font", Fonts.ui_bold())
	_diff_name_lbl.add_theme_font_size_override("font_size", 18)
	_diff_name_lbl.add_theme_color_override("font_color", Color.WHITE)
	drow.add_child(_diff_name_lbl)
	var d_next := Button.new()
	d_next.text = "▶"
	d_next.custom_minimum_size = Vector2(38, 28)
	LobbyTheme.style_button(d_next, Color(pal.bg, 0.85), Color(pal.accent2, 0.5), Color.WHITE, 6, 14)
	d_next.pressed.connect(_cycle_difficulty.bind(1))
	drow.add_child(d_next)
	_diff_mult_lbl = Label.new()
	_diff_mult_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_mult_lbl.add_theme_font_size_override("font_size", 12)
	_diff_mult_lbl.add_theme_color_override("font_color", Color("ffdf7a"))
	dcol.add_child(_diff_mult_lbl)
	_milestone_row = HBoxContainer.new()
	_milestone_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_milestone_row.add_theme_constant_override("separation", 4)
	dcol.add_child(_milestone_row)

	# Neon-Purple Scanline CTA Button (open_button)
	open_button = LobbyTheme.ScanlineButton.new()
	open_button.name = "StartButton"
	open_button.text = "게임 시작  /  ENTER"
	open_button.custom_minimum_size = Vector2(360, 56)
	open_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	open_button.set("neon", pal.accent)
	open_button.set("fill_col", Color(pal.panel, 0.96))
	open_button.pressed.connect(start_game)
	center.add_child(open_button)

func _rail_button(parent: Node, label_text: String, col: Color, callback: Callable) -> Button:
	var pal := LobbyTheme.palette(App.profile)
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(194, 58)
	LobbyTheme.style_button(btn, Color(pal.panel, 0.90), Color(col, 0.72), Color.WHITE, 10, 15)
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn

func _build_bottom_nav(parent: Control, pal: Dictionary) -> void:
	_bottom_bar = PanelContainer.new()
	_bottom_bar.position = Vector2(0, 642)
	_bottom_bar.size = Vector2(1280, 78)
	_bottom_bar.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.96), Color(pal.accent, 0.55), 2, 0, 16, 4))
	parent.add_child(_bottom_bar)

	# 5 Tabs with LARGE elevated center Battle tab: [기본 강화] [스킬 트리] [⚔ 전투] [기체] [상점]
	var specs := [
		{"idx": 0, "text": "기본 강화", "x": 36.0, "w": 222.0, "y": 650.0, "h": 62.0, "fs": 17},
		{"idx": 1, "text": "스킬 트리", "x": 274.0, "w": 222.0, "y": 650.0, "h": 62.0, "fs": 17},
		{"idx": 2, "text": "⚔  전투", "x": 512.0, "w": 256.0, "y": 632.0, "h": 80.0, "fs": 22}, # LARGE elevated center tab!
		{"idx": 3, "text": "기체", "x": 784.0, "w": 222.0, "y": 650.0, "h": 62.0, "fs": 17},
		{"idx": 4, "text": "상점", "x": 1022.0, "w": 222.0, "y": 650.0, "h": 62.0, "fs": 17},
	]
	_nav_buttons.clear()
	for sp: Dictionary in specs:
		var btn := Button.new()
		btn.name = "NavTab_%d" % int(sp.idx)
		btn.text = String(sp.text)
		btn.position = Vector2(float(sp.x), float(sp.y))
		btn.size = Vector2(float(sp.w), float(sp.h))
		var idx := int(sp.idx)
		btn.pressed.connect(func() -> void: switch_tab(idx))
		parent.add_child(btn)
		_nav_buttons.append(btn)

## Ensures deterministic keyboard traversal (ui_input_gate_test.gd expects open_button -> 대결 -> 협동 -> 랭킹).
func _wire_focus_chain() -> void:
	var chain: Array[Button] = [open_button, _versus_btn, _coop_btn, _ranking_btn, _mail_btn, _notes_btn]
	for i in chain.size():
		var cur := chain[i]
		var prev := chain[(i - 1 + chain.size()) % chain.size()]
		var next := chain[(i + 1) % chain.size()]
		cur.focus_neighbor_bottom = cur.get_path_to(next)
		cur.focus_neighbor_top = cur.get_path_to(prev)

func switch_tab(idx: int) -> void:
	active_tab = clampi(idx, 0, 4)
	if active_tab != 4 and LobbyTheme.preview_theme_id != "":
		LobbyTheme.preview_theme_id = ""
		if _tab_views.has(4): _tab_views[4].call("clear_preview")
		_apply_theme_colors()
	var titles := ["기본 강화", "스킬 트리", "전투", "기체 격납고", "상점"]
	_tab_title_lbl.text = titles[active_tab]
	_battle_view.visible = (active_tab == 2)
	for k: Variant in _tab_views:
		var view: Control = _tab_views[k]
		view.visible = (int(k) == active_tab)
	if active_tab != 2 and not _tab_views.has(active_tab):
		var view: Control = null
		match active_tab:
			0:
				view = TabBaseUpgrades.new()
				view.meta_changed.connect(_refresh_lobby)
			1:
				view = TabSkillTree.new()
				view.meta_changed.connect(_refresh_lobby)
			3:
				view = TabHangar.new()
				view.meta_changed.connect(_refresh_lobby)
				view.ship_equipped.connect(func(_id: String) -> void: _refresh_lobby())
			4:
				view = TabShop.new()
				view.meta_changed.connect(_refresh_lobby)
				view.palette_changed.connect(_apply_theme_colors)
		if view != null:
			_content_host.add_child(view)
			_tab_views[active_tab] = view
	elif _tab_views.has(active_tab):
		_tab_views[active_tab].call("refresh")
	_refresh_nav_styles()
	if active_tab == 2 and open_button != null and entries.visible:
		open_button.grab_focus()

func _refresh_nav_styles() -> void:
	var pal := LobbyTheme.palette(App.profile)
	for i in _nav_buttons.size():
		var btn := _nav_buttons[i]
		var sel := i == active_tab
		var is_center := i == 2
		var bg: Color = Color(pal.accent, 0.52 if is_center else 0.38) if sel else (Color(pal.panel, 0.98) if is_center else Color(pal.bg, 0.90))
		var bd: Color = Color(pal.accent2) if sel else (Color(pal.accent) if is_center else Color(pal.accent, 0.40))
		LobbyTheme.style_button(btn, bg, bd, Color.WHITE if sel else Color(0.82, 0.85, 0.96), 12 if is_center else 9, 22 if is_center else 17)

func _apply_nebula_tint(pal: Dictionary) -> void:
	if _nebula == null: return
	var tid := String(pal.get("id", "cyber_violet"))
	if tid == "cyber_violet":
		_nebula.modulate = Color(1.0, 1.0, 1.0, 0.88)
	else:
		var tint: Color = (pal.bg as Color).lerp(pal.accent as Color, 0.42).lightened(0.28)
		var alpha := 0.24 if String(pal.get("atmosphere", "")) != "" else 0.36
		_nebula.modulate = Color(tint.r, tint.g, tint.b, alpha)

func _apply_theme_colors() -> void:
	var pal := LobbyTheme.palette(App.profile)
	_bg_rect.color = pal.bg
	_apply_nebula_tint(pal)
	_top_bar.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.94), Color(pal.accent, 0.45), 1, 0, 18, 6))
	_bottom_bar.add_theme_stylebox_override("panel", LobbyTheme.box(Color(pal.panel, 0.96), Color(pal.accent, 0.55), 2, 0, 16, 4))
	if _profile_btn != null:
		LobbyTheme.style_button(_profile_btn, Color(pal.bg, 0.85), Color(pal.accent2, 0.65), pal.accent2, 8, 13)
	if _acct_lv_lbl != null:
		_acct_lv_lbl.add_theme_color_override("font_color", pal.accent2)
	open_button.set("neon", pal.accent)
	open_button.set("fill_col", Color(pal.panel, 0.96))
	_coin_pill.set("bg", pal.bg)
	_coin_pill.set("accent", pal.accent)
	_coin_pill.queue_redraw()
	_gem_pill.set("bg", pal.bg)
	_gem_pill.set("accent", pal.accent)
	_gem_pill.queue_redraw()
	_ticket_pill.set("bg", pal.bg)
	_ticket_pill.set("accent", pal.accent)
	_ticket_pill.queue_redraw()
	_refresh_nav_styles()
	_refresh_lobby()

func _refresh_lobby() -> void:
	MetaProfile.ensure(App.profile)
	var pal := LobbyTheme.palette(App.profile)
	var acct_lv := int(App.profile.get("account_level", 1))
	var acct_xp := int(App.profile.get("account_xp", 0))
	var acct_need := MetaProgression.account_xp_need(acct_lv)
	var nick := String(PlayerProfile.ensure(App.profile).get("nickname", "조종사"))
	_acct_lv_lbl.text = "LV.%d  %s" % [acct_lv, nick]
	_acct_xp_bar.max_value = float(maxi(1, acct_need))
	_acct_xp_bar.value = float(acct_need if acct_need <= 0 else acct_xp)
	if _atmosphere != null: _atmosphere.configure(pal)
	_sync_menu_music()
	_coin_pill.call("set_value", int(App.profile.get("coins", 0)))
	_gem_pill.call("set_value", int(App.profile.get("gems", 0)))
	var tickets := int(App.profile.get("tickets", 0))
	_ticket_pill.visible = tickets > 0
	_ticket_pill.call("set_value", tickets)
	if _bag_btn != null:
		var bag_n := ModalBag.bag_badge_count(App.profile)
		_bag_btn.text = "🎒 가방 (%d)" % bag_n if bag_n > 0 else "🎒 가방"

	# Center portal & ship chip
	var ship := Ships.by_id(App.selected_ship)
	var slv := App.ship_level(App.selected_ship)
	_portal.set("accent", ship.style.get("neon", pal.accent2))
	_portal.set("accent2", pal.accent)
	_portal.call("set_ship", App.selected_ship)
	_ship_chip_btn.text = "%s  ·  Lv.%d  ·  %s" % [String(ship.name), slv, String(ship.role)]

	# Difficulty & total coin bonus
	var diff_id := Difficulty.safe_id(App.difficulty)
	var d_mult := Economy.difficulty_coin_mult(diff_id)
	var meta_coin_pct := MetaProfile.total_coin_bonus_pct(App.profile, App.selected_ship)
	var pass_mult := 2.0 if Economy.has_pass(App.profile, "double_coins") else 1.0
	var total_mult := d_mult * (1.0 + meta_coin_pct) * pass_mult
	var pass_tag := " · 2배 패스" if pass_mult > 1.0 else ""
	_coin_bonus_lbl.text = "코인 배율  ×%.2f  (강화 +%.0f%%%s)" % [total_mult, meta_coin_pct * 100.0, pass_tag]
	var d_stars := Economy.difficulty_stars(App.profile, diff_id)
	var star_str := "★".repeat(d_stars) + "☆".repeat(3 - d_stars)
	_diff_name_lbl.text = "%s  %s" % [String(Difficulty.NAMES.get(diff_id, "보통")), star_str]
	_diff_name_lbl.tooltip_text = String(Difficulty.SUMMARY.get(diff_id, ""))
	_diff_mult_lbl.text = "코인 ×%.1f · 총 별 ★%d/%d · 해금 %d/%d" % [d_mult, Economy.total_stars(App.profile), Difficulty.IDS.size() * 3, App.unlocked_difficulties.size(), Difficulty.IDS.size()]
	_diff_mult_lbl.tooltip_text = String(Difficulty.SUMMARY.get(diff_id, ""))
	if _milestone_row != null:
		for c: Node in _milestone_row.get_children(): c.queue_free()
		var ms := Economy.milestones_for(App.profile, diff_id)
		for mi in ms.size():
			var m: Dictionary = ms[mi]
			var done := bool(m.done)
			var chip := Label.new()
			chip.text = ("%s %s" % ["★" if done else "☆", String(m.label).replace("★1 ", "").replace("★2 ", "").replace("★3 ", "")])
			chip.tooltip_text = "%s\n보상: %s (%s)" % [String(m.label), String(m.reward_text), "달성 완료" if done else "미달성"]
			chip.mouse_filter = Control.MOUSE_FILTER_STOP
			chip.add_theme_font_override("font", Fonts.ui_bold())
			chip.add_theme_font_size_override("font_size", 12)
			chip.add_theme_color_override("font_color", Color("ffdf6b") if done else Color("c8d4f0"))
			_milestone_row.add_child(chip)
			if mi < ms.size() - 1:
				var line := Label.new()
				line.text = "━━"
				line.add_theme_font_size_override("font_size", 11)
				line.add_theme_color_override("font_color", Color("52f497") if done else Color(0.45, 0.50, 0.65))
				_milestone_row.add_child(line)

	# Notification badges on quick rails
	var unclaimed := Achievements.unclaimed_count(App.profile)
	_ach_btn.text = "🏆  업적  (%d)" % unclaimed if unclaimed > 0 else "🏆  업적"
	var dr := Economy.sync_daily_rewards(App.profile)
	var daily_ready := (not bool(dr.get("gems_claimed", false))) or (int(dr.get("xp_charges", 0)) > 0 and not bool(dr.get("xp_active", false)))
	_daily_btn.text = "★  일일 보상  ●" if daily_ready else "★  일일 보상"
	var n_chests := Chests.pending(App.profile).size()
	_chest_btn.text = "🎁  상자함  (%d)" % n_chests if n_chests > 0 else "🎁  상자함"
	var unread_mail := Mailbox.unclaimed_count(App.profile)
	_mail_btn.text = "📬  우편함  (%d)" % unread_mail if unread_mail > 0 else "📬  우편함"
	var sp_unc := SeasonPass.unclaimed_count(App.profile)
	if _season_btn != null:
		_season_btn.text = "🎖  시즌 패스  (%d)" % sp_unc if sp_unc > 0 else "🎖  시즌 패스  T%d" % SeasonPass.current_tier(App.profile)
	if _menu_btn != null:
		_menu_btn.set("badge_count", unread_mail)
		_menu_btn.set("accent", pal.accent2)
		_menu_btn.queue_redraw()

func _cycle_difficulty(step: int) -> void:
	var list: Array = App.unlocked_difficulties
	if list.is_empty(): return
	var cur := list.find(App.difficulty)
	if cur < 0: cur = 0
	var next_id := String(list[(cur + step + list.size()) % list.size()])
	App.remember_difficulty(next_id)
	_refresh_lobby()

func _start_menu_music() -> void:
	_sync_menu_music()

func _sync_menu_music() -> void:
	if DisplayServer.get_name() == "headless": return
	var cur_pal := LobbyTheme.palette(App.profile)
	var wanted := "christmas" if String(cur_pal.get("id", "")) == "christmas_eve" else MusicDirector.key_for_lobby(App.profile)
	if wanted == _menu_music_key and menu_music != null and menu_music.playing: return
	var path := MusicDirector.stream_path(wanted)
	if not ResourceLoader.exists(path): path = MusicDirector.stream_path("pause")
	if not ResourceLoader.exists(path): return
	_menu_music_key = wanted
	if menu_music == null:
		menu_music = AudioStreamPlayer.new()
		menu_music.name = "MenuMusic"
		menu_music.bus = "Music"
		add_child(menu_music)
	var source: AudioStream = load(path)
	if source is AudioStreamWAV:
		var wav := source.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		source = wav
	menu_music.stream = source
	menu_music.volume_db = linear_to_db(MusicDirector.VOLUME * 0.78)
	menu_music.play()

func _title(parent: Node, text: String, size: int = 38) -> Label:
	var label := Heading.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label

func _button(parent: Node, text: String, callback: Callable) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(520, 50)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _has_overlay() -> bool:
	return ranking != null or ship_select != null or guide != null or display_panel != null or versus_setup != null or coop_setup != null or chest_modal != null or ach_modal != null or sys_menu_modal != null or profile_modal != null or season_modal != null or codex_modal != null or social_modal != null or workshop_modal != null or room_modal != null or bag_modal != null

func open_bag() -> void:
	if _has_overlay(): return
	bag_modal = ModalBag.new()
	bag_modal.name = "BagModal"
	add_child(bag_modal)
	bag_modal.meta_changed.connect(_refresh_lobby)
	bag_modal.navigate_tab.connect(func(tab_idx: int) -> void:
		if bag_modal != null:
			bag_modal.queue_free()
			bag_modal = null
		switch_tab(tab_idx), CONNECT_DEFERRED)
	bag_modal.closed.connect(func() -> void:
		if bag_modal != null:
			bag_modal.queue_free()
			bag_modal = null
		_refresh_lobby(), CONNECT_DEFERRED)

func open_profile() -> void:
	if _has_overlay(): return
	profile_modal = ModalProfile.new()
	profile_modal.name = "ProfileModal"
	add_child(profile_modal)
	profile_modal.meta_changed.connect(_refresh_lobby)
	profile_modal.closed.connect(func() -> void:
		profile_modal = null
		_refresh_lobby(), CONNECT_DEFERRED)

func open_season_pass() -> void:
	if _has_overlay(): return
	season_modal = ModalSeasonPass.new()
	season_modal.name = "SeasonPassModal"
	add_child(season_modal)
	season_modal.meta_changed.connect(_refresh_lobby)
	season_modal.closed.connect(func() -> void:
		season_modal = null
		_refresh_lobby(), CONNECT_DEFERRED)

func open_codex() -> void:
	if _has_overlay(): return
	codex_modal = ModalCodex.new()
	codex_modal.name = "CodexModal"
	add_child(codex_modal)
	codex_modal.closed.connect(func() -> void:
		codex_modal = null
		_refresh_lobby(), CONNECT_DEFERRED)

func open_social() -> void:
	if _has_overlay(): return
	social_modal = ModalSocial.new()
	social_modal.name = "SocialModal"
	add_child(social_modal)
	social_modal.meta_changed.connect(_refresh_lobby)
	social_modal.closed.connect(func() -> void:
		social_modal = null
		_refresh_lobby(), CONNECT_DEFERRED)

func open_workshop() -> void:
	if _has_overlay(): return
	workshop_modal = ModalWorkshop.new()
	workshop_modal.name = "WorkshopModal"
	add_child(workshop_modal)
	workshop_modal.closed.connect(func() -> void:
		workshop_modal = null
		_refresh_lobby(), CONNECT_DEFERRED)
	workshop_modal.open_rooms_requested.connect(func(mode_filter: String) -> void:
		if workshop_modal != null:
			workshop_modal.queue_free()
			workshop_modal = null
		open_room_browser(mode_filter), CONNECT_DEFERRED)
	workshop_modal.launch_custom.connect(func(preset: Dictionary) -> void:
		if workshop_modal != null:
			workshop_modal.queue_free()
			workshop_modal = null
		_launch_custom_preset(preset), CONNECT_DEFERRED)

func open_room_browser(mode_filter: String = "all") -> void:
	if _has_overlay(): return
	room_modal = ModalRoomBrowser.new()
	room_modal.name = "RoomBrowserModal"
	room_modal.setup(mode_filter)
	add_child(room_modal)
	room_modal.closed.connect(func() -> void:
		room_modal = null
		_refresh_lobby(), CONNECT_DEFERRED)
	room_modal.join_local_mode.connect(func(mode: String) -> void:
		if room_modal != null:
			room_modal.queue_free()
			room_modal = null
		if mode == "coop": open_coop()
		elif mode == "versus": open_versus()
		elif mode == "custom": open_workshop()
		else: start_game(), CONNECT_DEFERRED)

func _launch_custom_preset(preset: Dictionary) -> void:
	App.custom_rules = preset.duplicate(true)
	var bm := String(preset.get("base_mode", "solo"))
	var bl := String(preset.get("bot_level", "normal"))
	if bm == "coop":
		App.versus = {}
		App.coop = {"pilots": int(preset.get("coop_pilots", 2)), "bot_level": bl}
	elif bm == "versus":
		App.coop = {}
		App.versus = {"mode": String(preset.get("versus_mode", "1v1")), "bot_level": bl}
	else:
		App.versus = {}
		App.coop = {}
	_open_ship_select(false)

func _unhandled_input(event: InputEvent) -> void:
	if display_panel != null:
		if event.is_action_pressed("pause_codex") and not event.is_echo():
			close_display()
			get_viewport().set_input_as_handled()
		return
	if _has_overlay() or event.is_echo(): return
	if event.is_action_pressed("leaderboard"): open_ranking()
	elif event.is_action_pressed("tutorial"): open_guide()
	elif event.is_action_pressed("confirm_action"):
		if get_viewport().gui_get_focus_owner() is Button: return
		get_viewport().set_input_as_handled()
		start_game()
		return
	else: return
	get_viewport().set_input_as_handled()

func open_system_menu(view_idx: int = 0) -> void:
	if _has_overlay(): return
	sys_menu_modal = ModalSystemMenu.new()
	sys_menu_modal.name = "SystemMenuModal"
	sys_menu_modal.open_view(view_idx)
	add_child(sys_menu_modal)
	sys_menu_modal.meta_changed.connect(_refresh_lobby)
	sys_menu_modal.closed.connect(_close_system_menu, CONNECT_DEFERRED)
	sys_menu_modal.open_settings_requested.connect(func() -> void:
		_close_system_menu()
		open_display(), CONNECT_DEFERRED)
	sys_menu_modal.open_guide_requested.connect(func() -> void:
		_close_system_menu()
		open_guide(), CONNECT_DEFERRED)
	sys_menu_modal.quit_requested.connect(func() -> void: get_tree().quit())

func _close_system_menu() -> void:
	if sys_menu_modal != null:
		sys_menu_modal.queue_free()
		sys_menu_modal = null
	_refresh_lobby()
	if active_tab == 2 and open_button != null and entries.visible:
		open_button.grab_focus()

func open_chests() -> void:
	if _has_overlay(): return
	entries.hide()
	chest_modal = ModalChests.new()
	chest_modal.name = "ChestModal"
	add_child(chest_modal)
	chest_modal.meta_changed.connect(_refresh_lobby)
	chest_modal.closed.connect(func() -> void:
		if chest_modal != null: chest_modal.queue_free()
		chest_modal = null
		entries.show()
		_refresh_lobby()
		open_button.grab_focus(), CONNECT_DEFERRED)

func open_achievements() -> void:
	if _has_overlay(): return
	entries.hide()
	ach_modal = ModalAchievements.new()
	ach_modal.name = "AchievementsModal"
	add_child(ach_modal)
	ach_modal.meta_changed.connect(_refresh_lobby)
	ach_modal.closed.connect(func() -> void:
		if ach_modal != null: ach_modal.queue_free()
		ach_modal = null
		entries.show()
		_refresh_lobby()
		open_button.grab_focus(), CONNECT_DEFERRED)

func open_display() -> void:
	if _has_overlay(): return
	entries.hide()
	display_panel = CenterContainer.new()
	display_panel.name = "DisplaySettings"
	display_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(display_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	display_panel.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	row.add_child(column)
	_title(column, "화면 설정", 36)
	DisplaySettings.resolution_buttons(column, func() -> void:
		close_display()
		open_display())
	var back := _button(column, "돌아가기  /  ESC", close_display)
	back.custom_minimum_size = Vector2(380, 48)
	back.name = "Back"
	back.grab_focus()

func close_display() -> void:
	if display_panel == null: return
	display_panel.queue_free()
	display_panel = null
	entries.show()
	_refresh_lobby()
	open_button.grab_focus()

func open_ranking() -> void:
	if _has_overlay(): return
	entries.hide()
	ranking = Ranking.new()
	ranking.name = "Ranking"
	add_child(ranking)
	ranking.setup(App.score_store_path, App.source_catalog, App.shared_leaderboard)
	ranking.closed.connect(close_ranking)

func close_ranking() -> void:
	if ranking == null: return
	ranking.queue_free()
	ranking = null
	entries.show()
	_refresh_lobby()
	open_button.grab_focus()

func start_game(as_tutorial: bool = false) -> void:
	if _has_overlay(): return
	App.versus = {}
	App.coop = {}
	App.custom_rules = {}
	if not as_tutorial and not App.guide_seen:
		_show_guide(func() -> void: _open_ship_select())
		return
	_open_ship_select(as_tutorial)

func open_guide() -> void:
	if _has_overlay(): return
	_show_guide(func() -> void:
		entries.show()
		_refresh_lobby()
		open_button.grab_focus(), "메뉴로  ▶")

func _show_guide(after: Callable, last_label: String = "") -> void:
	guide = load("res://scripts/ui/tutorial_slides.gd").new()
	guide.name = "GameGuide"
	if last_label != "": guide.set("last_label", last_label)
	entries.hide()
	add_child(guide)
	guide.finished.connect(func() -> void:
		guide = null
		App.remember_guide_seen()
		after.call(), CONNECT_DEFERRED)

func _open_ship_select(as_tutorial: bool = false) -> void:
	if ship_select != null or ranking != null: return
	pending_tutorial = as_tutorial
	entries.hide()
	ship_select = ShipSelect.new()
	ship_select.name = "ShipSelect"
	add_child(ship_select)
	ship_select.setup(App.source_catalog, App.selected_ship, as_tutorial)
	ship_select.launched.connect(launch_run)
	ship_select.closed.connect(close_ship_select)

func start_tutorial() -> void:
	start_game(true)

func close_ship_select() -> void:
	if ship_select == null: return
	ship_select.queue_free()
	ship_select = null
	pending_tutorial = false
	App.versus = {}
	App.coop = {}
	App.custom_rules = {}
	entries.show()
	_refresh_lobby()
	open_button.grab_focus()

func open_versus() -> void:
	if _has_overlay(): return
	App.coop = {}
	entries.hide()
	versus_setup = VersusSetup.new()
	versus_setup.name = "VersusSetup"
	add_child(versus_setup)
	versus_setup.closed.connect(func() -> void:
		versus_setup.queue_free()
		versus_setup = null
		App.versus = {}
		entries.show()
		_refresh_lobby()
		open_button.grab_focus(), CONNECT_DEFERRED)
	versus_setup.confirmed.connect(func(mode: String, bot_level: String) -> void:
		versus_setup.queue_free()
		versus_setup = null
		App.custom_rules = {}
		App.versus = {"mode": mode, "bot_level": bot_level}
		_open_ship_select(), CONNECT_DEFERRED)
	versus_setup.browse_rooms_requested.connect(func() -> void:
		versus_setup.queue_free()
		versus_setup = null
		entries.show()
		open_room_browser("versus"), CONNECT_DEFERRED)

func open_coop() -> void:
	if _has_overlay(): return
	App.versus = {}
	entries.hide()
	coop_setup = CoopSetup.new()
	coop_setup.name = "CoopSetup"
	add_child(coop_setup)
	coop_setup.closed.connect(func() -> void:
		coop_setup.queue_free()
		coop_setup = null
		App.coop = {}
		entries.show()
		_refresh_lobby()
		open_button.grab_focus(), CONNECT_DEFERRED)
	coop_setup.confirmed.connect(func(pilot_count: int, bot_level: String) -> void:
		coop_setup.queue_free()
		coop_setup = null
		App.custom_rules = {}
		App.coop = {"pilots": pilot_count, "bot_level": bot_level}
		_open_ship_select(), CONNECT_DEFERRED)
	coop_setup.browse_rooms_requested.connect(func() -> void:
		coop_setup.queue_free()
		coop_setup = null
		entries.show()
		open_room_browser("coop"), CONNECT_DEFERRED)

func launch_run(ship_id: String) -> void:
	App.remember_ship(ship_id)
	App.tutorial_mode = pending_tutorial
	get_tree().change_scene_to_file("res://scenes/run.tscn")

func _capture() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://validation/main-menu.png")
	get_tree().quit()
