extends Control
## Local ranking screen (source main.py state 'ranking'): four sort tabs, a detail view
## per record. The in-game admin mode (Shift+E, a PIN, rename or delete) was removed 2026-12-11 (user): a PIN in the client let anyone
## who opened the game delete records; moderation is done on the server.
## Look (user request 2026-10-18): the console backdrop, a display-font title, tab chips, a framed list of hand-drawn rows (place numerals,
## podium colours, grade medals) and a detail page with tiles and medal rows. The words of every row stay in the buttons' `text`.
signal closed

const Store = preload("res://scripts/meta/score_store.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Report = preload("res://scripts/meta/report.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Nebula = preload("res://scripts/ui/nebula_backdrop.gd")
const Heading = preload("res://scripts/ui/panel_heading.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")
const RankRow = preload("res://scripts/ui/rank_row.gd")
const Medal = preload("res://scripts/ui/medal.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const FONT_NUM := preload("res://assets/fonts/Orbitron-Bold.ttf")
const ACCENT := Color(0.28, 0.85, 1.0)
const MUTED := Color(0.55, 0.65, 0.76)
const TEXT := Color(0.86, 0.92, 0.98)

var store: RefCounted
var shared
var show_shared := true
var local_row_ids: Dictionary = {}
var catalog: Dictionary
var rows: Array = []
var tab := 0
## P0-03: the list shows one difficulty at a time; it opens on the difficulty last chosen for a sortie.
var difficulty := "normal"
var detail_row: Variant = null
var detail_tab := 0
var message := ""
var column: VBoxContainer
var row_buttons: Array[Button] = []

## Only the shared (전체) list is shown when a server is set up (user decision 2026-10-24: no 이 PC 기록 button); without one, this PC's records.
func setup(score_path: String, source_catalog: Dictionary, shared_client: Node = null) -> void:
	store = Store.new(score_path)
	shared = shared_client
	catalog = source_catalog
	var tree := Engine.get_main_loop() as SceneTree
	var app: Node = tree.root.get_node_or_null("App") if tree != null else null
	if app != null and app.get("difficulty") is String: difficulty = Difficulty.safe_id(app.get("difficulty"))
	_reload_rows()
	show_shared = true # the ranking always opens on the shared (전체) list (2026-10-24)
	if shared != null:
		shared.watching = true # fresh rows every few seconds while this screen is open
		shared.call_deferred("refresh")
		if not shared.is_connected("rows_changed", _on_shared_rows_changed): shared.connect("rows_changed", _on_shared_rows_changed)
		if not shared.is_connected("status_changed", _on_shared_status_changed): shared.connect("status_changed", _on_shared_status_changed)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Fonts.make_theme(22)
	var background := ColorRect.new()
	background.color = Color("040a14")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	add_child(Nebula.new())
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 170)
	for side: String in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 26)
	add_child(margin)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	render()

func _reload_rows() -> void:
	var local: Array = store.load_rows()
	local_row_ids.clear()
	for row: Dictionary in local:
		if String(row.get("id", "")) != "": local_row_ids[String(row.id)] = true
	rows = shared.merged_rows(local) if show_shared and shared != null and shared.is_enabled() else local

func _on_shared_rows_changed() -> void:
	var before_rows := rows.duplicate(true)
	var before_detail: Variant = detail_row.duplicate(true) if detail_row != null else null
	_reload_rows()
	if detail_row != null:
		var detail_id := String(detail_row.get("id", ""))
		detail_row = null
		for row: Dictionary in rows:
			if String(row.get("id", "")) == detail_id:
				detail_row = row
				break
	# The server is polled every few seconds; nothing changed means nothing is rebuilt (2026-10-30 user: the 상세 통계 page jumped back
	# to the top every poll).
	if rows == before_rows and detail_row == before_detail: return
	if is_inside_tree(): render()

func _on_shared_status_changed(_text: String) -> void:
	if detail_row != null: return # a record's page shows no connection status
	if is_inside_tree(): render()

func toggle_source() -> void:
	show_shared = not show_shared
	_reload_rows()
	render()

func refresh_shared() -> void:
	if shared != null: shared.refresh()

## One entry per player (2026-10-30 user): the same nickname is one person, whose newest record stands in the list
## (a new record overwrites the old one there); the older ones stay in the profile (지난 기록). P0-03: per difficulty --
## a player's newest 보통 record stands in the 보통 list even after a newer 쉬움 run.
func ranked() -> Array:
	return Report.event_ranking_rows(latest_rows(Report.rows_of_difficulty(rows, difficulty)), tab)

static func participant_key(row: Dictionary) -> String:
	return String(row.get("name", "")).strip_edges()

static func _newer(a: Dictionary, b: Dictionary) -> bool:
	return String(a.get("date", "")) > String(b.get("date", ""))

## The newest record of each player, in the order they first appear.
static func latest_rows(all: Array) -> Array:
	var newest := {}
	for row: Dictionary in all:
		var key := participant_key(row)
		if not newest.has(key) or _newer(row, newest[key]): newest[key] = row
	return newest.values()

## Every record of a player (all difficulties), newest first.
func history_of(row: Dictionary) -> Array:
	var key := participant_key(row)
	var mine: Array = rows.filter(func(other: Dictionary) -> bool: return participant_key(other) == key)
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _newer(a, b))
	return mine

func set_tab(index: int) -> void:
	tab = clampi(index, 0, Report.EVENT_RANK_TABS.size() - 1)
	render()

func set_difficulty(id: String) -> void:
	difficulty = Difficulty.safe_id(id)
	render()

func open_detail(row: Dictionary) -> void:
	detail_row = row
	detail_tab = 0
	render()

func set_detail_tab(index: int) -> void:
	detail_tab = index
	render()

func close_detail() -> void:
	detail_row = null
	render()

func close() -> void:
	if shared != null: shared.watching = false
	closed.emit()

func _exit_tree() -> void:
	if shared != null: shared.watching = false

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.is_echo(): return
	var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if detail_row != null:
		if key in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]: close_detail()
		elif key in [KEY_TAB, KEY_RIGHT]: set_detail_tab((detail_tab + 1) % 3)
		elif key == KEY_LEFT: set_detail_tab((detail_tab + 2) % 3)
		else: return
	elif key in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]: close()
	elif key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]: set_tab([KEY_1, KEY_2, KEY_3, KEY_4, KEY_5].find(key))
	elif key == KEY_D: set_difficulty(Difficulty.IDS[(Difficulty.IDS.find(difficulty) + 1) % Difficulty.IDS.size()])
	else: return
	get_viewport().set_input_as_handled()

func _label(text: String, font_size: int = 20, parent: Node = null) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT)
	(parent if parent != null else column).add_child(label)
	return label

func _button(text: String, action: Callable, parent: Node = null, width: float = 250.0) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 46)
	button.centred = true
	button.pressed.connect(action)
	(parent if parent != null else column).add_child(button)
	return button

static func _box(fill: Color, border: Color, border_width: int, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style

static func _frame(scroll: ScrollContainer) -> void:
	scroll.add_theme_stylebox_override("panel", _box(Color(0.02, 0.05, 0.09, 0.82), Color(ACCENT, 0.4), 1, 6, 8))
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(10, 0)
	bar.add_theme_stylebox_override("scroll", _box(Color(0.02, 0.05, 0.09, 0.9), Color(0, 0, 0, 0), 0, 5, 0))
	bar.add_theme_stylebox_override("grabber", _box(Color(ACCENT, 0.55), Color(0, 0, 0, 0), 0, 5, 0))
	bar.add_theme_stylebox_override("grabber_highlight", _box(Color(ACCENT, 0.85), Color(0, 0, 0, 0), 0, 5, 0))
	bar.add_theme_stylebox_override("grabber_pressed", _box(Color(ACCENT, 0.85), Color(0, 0, 0, 0), 0, 5, 0))

static func _style_tab(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_font_override("font", Fonts.ui_bold())
	button.add_theme_color_override("font_color", MUTED.lightened(0.2))
	for key in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: button.add_theme_color_override(key, Color.WHITE)
	var normal := _box(Color(0.04, 0.09, 0.15, 0.9), Color(ACCENT, 0.28), 1, 5, 10)
	var hover := _box(Color(0.07, 0.16, 0.26, 0.95), Color(ACCENT, 0.7), 1, 5, 10)
	var chosen := _box(Color(0.1, 0.34, 0.5, 0.98), ACCENT.lightened(0.2), 2, 5, 10)
	chosen.shadow_color = Color(ACCENT, 0.5)
	chosen.shadow_size = 8
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", chosen)
	button.add_theme_stylebox_override("hover_pressed", chosen)
	button.add_theme_stylebox_override("focus", hover)

## The parts of a row of the list: place, name, record, grade and, for a gold grade, the order it was earned in.
func row_parts(index: int, row: Dictionary) -> Dictionary:
	var badge: Dictionary = Badges.EVENT_BADGES[tab]
	var tier := int(Badges.event_row_badges(row).get(badge.id, 0))
	var orders: Variant = row.get("badge_orders")
	var order: Variant = orders.get(badge.id) if orders is Dictionary else null
	return {"place": index + 1, "name": String(row.get("name", "플레이어")), "value": Badges.event_value(badge, Badges.event_row_metrics(row)),
		"tier": tier, "order": int(order) if tier >= Badges.GOLD and order != null else -1,
		"extra": "" if tab == 0 else "%s점" % Badges.with_commas(int(row.get("score", 0)))}

func row_text(index: int, row: Dictionary) -> String:
	# The tab's own number, its grade, and for gold the order in which it was earned.
	var parts := row_parts(index, row)
	var text := "%d위   %s   %s   [%s]%s" % [parts.place, parts.name, parts.value, Badges.EVENT_TIER_NAMES[int(parts.tier)], " #%d" % int(parts.order) if int(parts.order) >= 0 else ""]
	return text if tab == 0 else text + "   ·   %s" % parts.extra

func _tier_colour(tier: int) -> Color:
	var colours: Array = catalog.get("badge_tier_colors_rgb", [])
	if tier < colours.size():
		var rgb: Array = colours[tier]
		return Color8(int(rgb[0]), int(rgb[1]), int(rgb[2]))
	return Color(0.4, 0.45, 0.5)

func _rank_row(index: int, row: Dictionary) -> Button:
	var parts := row_parts(index, row)
	var button: Button = RankRow.new()
	button.text = row_text(index, row)
	button.place = int(parts.place)
	var full: String = parts.name
	if full.length() > 6 and full.substr(0, 5).is_valid_int() and full[5] == " ":
		button.entry_id = full.substr(0, 5)
		button.player = full.substr(6)
	else:
		button.player = full
	button.value_text = parts.value
	button.extra_text = parts.extra
	button.tier = int(parts.tier)
	button.tier_name = Badges.EVENT_TIER_NAMES[button.tier]
	button.tier_colour = _tier_colour(button.tier)
	button.order = int(parts.order)
	return button

func _title(text: String, size: int = 40, tag: String = "") -> Label:
	var label := Heading.new()
	label.tag = tag
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	column.add_child(label)
	return label

## The scroll of the list or the record page, kept across a rebuild of the same view.
func _scroll_now() -> ScrollContainer:
	if column == null: return null
	return column.find_child("DetailScroll" if detail_row != null else "RankingScroll", true, false) as ScrollContainer

func render() -> void:
	var view_key := "%s:%d:%d:%s" % [String(detail_row.get("id", "")) if detail_row != null else "", detail_tab, tab, difficulty]
	var old_scroll := _scroll_now()
	var keep_y := old_scroll.scroll_vertical if old_scroll != null and view_key == _last_view_key else 0
	_last_view_key = view_key
	_render_body()
	if keep_y > 0:
		var fresh := _scroll_now()
		if fresh != null: (func() -> void: if is_instance_valid(fresh): fresh.scroll_vertical = keep_y).call_deferred()

var _last_view_key := ""

func _render_body() -> void:
	for child: Node in column.get_children():
		column.remove_child(child)
		child.queue_free()
	row_buttons.clear()
	if detail_row != null:
		_render_detail()
		return
	_title("랭킹", 40, "LEADERBOARD")
	if shared != null:
		var sync_note := _label(String(shared.status), 15)
		sync_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if shared.is_enabled():
			sync_note.tooltip_text = "서버: %s\n랭킹 묶음: %s\n미전송 기록은 서버 확인 후 전체 랭킹에 표시됩니다." % [shared.state.url, shared.state.event_id]
		sync_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sync_note.add_theme_color_override("font_color", Color(0.52, 0.83, 0.92))
	if store.warning != "":
		var warning := _label(store.warning, 17)
		warning.add_theme_color_override("font_color", Color(1.0, 0.7, 0.45))
		warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var levels := HFlowContainer.new()
	levels.name = "DifficultyTabs"
	levels.alignment = FlowContainer.ALIGNMENT_CENTER
	levels.add_theme_constant_override("h_separation", 8)
	column.add_child(levels)
	for id: String in Difficulty.IDS:
		var level_chip := Button.new()
		level_chip.text = String(Difficulty.NAMES[id])
		level_chip.toggle_mode = true
		level_chip.button_pressed = id == difficulty
		level_chip.custom_minimum_size = Vector2(120, 38)
		level_chip.tooltip_text = "D 키로 난이도를 바꿉니다"
		_style_tab(level_chip)
		level_chip.pressed.connect(set_difficulty.bind(id))
		levels.add_child(level_chip)
	var tabs := HFlowContainer.new()
	tabs.alignment = FlowContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("h_separation", 8)
	column.add_child(tabs)
	for i in Report.EVENT_RANK_TABS.size():
		var chip := Button.new()
		chip.text = "%d  %s" % [i + 1, Report.EVENT_RANK_TABS[i]]
		chip.toggle_mode = true
		chip.button_pressed = i == tab
		chip.custom_minimum_size = Vector2(150, 42)
		_style_tab(chip)
		chip.pressed.connect(set_tab.bind(i))
		tabs.add_child(chip)
	if message != "":
		var note := _label(message, 17)
		note.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55))
	var scroll := ScrollContainer.new()
	scroll.name = "RankingScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_frame(scroll)
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var listed := ranked()
	if listed.is_empty():
		var empty := _label("%s 난이도에 저장된 기록이 없습니다." % String(Difficulty.NAMES[difficulty]), 22, list)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size = Vector2(0, 120)
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", MUTED)
	for i in listed.size():
		var row: Dictionary = listed[i]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		list.add_child(line)
		var button := _rank_row(i, row)
		button.pressed.connect(open_detail.bind(row))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(button)
		row_buttons.append(button)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 14)
	column.add_child(footer)
	if shared != null and shared.is_enabled():
		_button("새로고침", refresh_shared, footer, 150.0)
	_button("메인 메뉴 / ESC", close, footer, 270.0)

func detail_lines() -> Array[String]:
	# Text of the detail view: badge list (tab 0) or the four statistic groups (tab 1).
	var lines: Array[String] = []
	if detail_row == null: return lines
	if detail_tab == 0:
		var tiers: Dictionary = Badges.event_row_badges(detail_row)
		var metrics: Dictionary = Badges.event_row_metrics(detail_row)
		var orders: Variant = detail_row.get("badge_orders")
		for badge: Dictionary in Badges.EVENT_BADGES:
			var tier := int(tiers.get(badge.id, 0))
			var order: Variant = orders.get(badge.id) if orders is Dictionary else null
			lines.append("[%s] %s   %s%s" % [Badges.EVENT_TIER_NAMES[tier], String(badge.name),
				Badges.event_value(badge, metrics), "   #%d" % int(order) if tier >= Badges.GOLD and order != null else ""])
	elif detail_tab == 2:
		for record: Dictionary in history_of(detail_row): lines.append(history_text(record))
	else:
		for group: Array in Report.ranking_detail_groups(detail_row):
			lines.append("■ " + String(group[0]))
			for pair: Array in group[1]: lines.append("    %s   %s" % [pair[0], pair[1]])
	return lines

func _tile(parent: Node, caption: String, value: String, colour: Color) -> void:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := _box(Color(0.03, 0.07, 0.12, 0.88), Color(colour, 0.55), 1, 8, 10)
	style.border_width_left = 4
	tile.add_theme_stylebox_override("panel", style)
	parent.add_child(tile)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	tile.add_child(box)
	var name_label := _label(caption, 15, box)
	name_label.add_theme_color_override("font_color", MUTED)
	var number := _label(value, 24, box)
	number.add_theme_font_override("font", FONT_NUM if value.unicode_at(0) < 128 else Fonts.ui_bold())
	number.add_theme_color_override("font_color", colour.lightened(0.3))

func _render_detail() -> void:
	_title(String(detail_row.get("name", "플레이어")), 38)
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 10)
	column.add_child(tiles)
	_tile(tiles, "점수", Badges.with_commas(int(detail_row.get("score", 0))), Color(0.6, 1.0, 0.7))
	_tile(tiles, "생존 시간", "%.1f초" % float(detail_row.get("time", 0)), ACCENT)
	_tile(tiles, "레벨", "LV.%d" % int(detail_row.get("level", 0)), Color(1.0, 0.78, 0.3))
	_tile(tiles, "기체", String(Ships.by_id(detail_row.get("ship", "orion")).name), Color(0.8, 0.6, 1.0))
	var scroll := ScrollContainer.new()
	scroll.name = "DetailScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_frame(scroll)
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	if detail_tab == 0: _badge_rows(body)
	elif detail_tab == 1: _stat_rows(body)
	else: _history_rows(body)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 14)
	column.add_child(footer)
	var first := _button("배지", set_detail_tab.bind(0), footer, 200.0)
	first.toggle_mode = true
	first.button_pressed = detail_tab == 0
	var second := _button("상세 통계", set_detail_tab.bind(1), footer, 200.0)
	second.toggle_mode = true
	second.button_pressed = detail_tab == 1
	var third := _button("지난 기록 %d" % history_of(detail_row).size(), set_detail_tab.bind(2), footer, 200.0)
	third.toggle_mode = true
	third.button_pressed = detail_tab == 2
	_button("닫기 / ESC", close_detail, footer, 250.0)

## The badges of a record: a medal, the badge, its value and, for gold, the order it was earned in.
func _badge_rows(body: Control) -> void:
	var tiers: Dictionary = Badges.event_row_badges(detail_row)
	var metrics: Dictionary = Badges.event_row_metrics(detail_row)
	var orders: Variant = detail_row.get("badge_orders")
	for badge: Dictionary in Badges.EVENT_BADGES:
		var tier := int(tiers.get(badge.id, 0))
		var order: Variant = orders.get(badge.id) if orders is Dictionary else null
		var plate := PanelContainer.new()
		var colour := _tier_colour(tier)
		var style := _box(Color(0.04, 0.09, 0.15, 0.85), Color(colour, 0.5 if tier > 0 else 0.25), 1, 6, 8)
		style.border_width_left = 5
		plate.add_theme_stylebox_override("panel", style)
		body.add_child(plate)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		plate.add_child(line)
		var medal := Medal.new()
		medal.tier = tier
		medal.tier_name = Badges.EVENT_TIER_NAMES[tier]
		medal.colour = colour
		line.add_child(medal)
		var name_label := _label(String(badge.name), 22, line)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_override("font", Fonts.ui_bold())
		if tier == 0: name_label.add_theme_color_override("font_color", MUTED)
		var value_text: String = Badges.event_value(badge, metrics)
		var value := _label(value_text, 22, line)
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.add_theme_font_override("font", FONT_NUM if value_text.unicode_at(0) < 128 else Fonts.ui_bold())
		value.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55) if tier > 0 else MUTED)
		if tier >= Badges.GOLD and order != null:
			var tag := _label("#%d" % int(order), 17, line)
			tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tag.add_theme_font_override("font", FONT_NUM)
			tag.add_theme_color_override("font_color", Color(1.0, 0.78, 0.3))

## When a record was made, in this PC's local time (the server stamps UTC with a Z).
static func record_when(row: Dictionary) -> String:
	var text := String(row.get("date", ""))
	if text.length() < 16: return "-"
	if text.ends_with("Z"):
		var unix := Time.get_unix_time_from_datetime_string(text.left(19)) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
		text = Time.get_datetime_string_from_unix_time(unix)
	return text.substr(5, 11).replace("T", " ").replace("-", "/")

func history_text(record: Dictionary) -> String:
	return "%s   %s점   %s초   %s · %s" % [record_when(record), Badges.with_commas(int(record.get("score", 0))),
		Badges.fixed1(float(record.get("time", 0))), String(Ships.by_id(record.get("ship", "orion")).name),
		String(Difficulty.NAMES[Report.row_difficulty(record)])]

## Every record of this player, newest first (2026-10-30 user); the one on show is lit, a click opens another.
func _history_rows(body: Control) -> void:
	var shown := String(detail_row.get("id", ""))
	for record: Dictionary in history_of(detail_row):
		var current := String(record.get("id", "")) == shown
		var button := Button.new()
		button.text = history_text(record)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, 46)
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55) if current else TEXT)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		var fill := Color(0.08, 0.2, 0.3, 0.95) if current else Color(0.04, 0.09, 0.15, 0.85)
		var edge := Color(ACCENT, 0.8 if current else 0.3)
		button.add_theme_stylebox_override("normal", _box(fill, edge, 1, 6, 12))
		button.add_theme_stylebox_override("hover", _box(Color(0.07, 0.16, 0.26, 0.95), Color(ACCENT, 0.7), 1, 6, 12))
		button.add_theme_stylebox_override("pressed", _box(fill, edge, 1, 6, 12))
		button.pressed.connect(open_detail.bind(record))
		body.add_child(button)

## The statistic groups: a heading with a bar and two-column rows under it.
func _stat_rows(body: Control) -> void:
	if not detail_row.has("report_groups"):
		var legacy := _label("이전 기록: 저장 당시 없던 상세 항목은 복원할 수 없습니다.", 16, body)
		legacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for group: Array in Report.ranking_detail_groups(detail_row):
		var heading := _label(String(group[0]), 20, body)
		heading.add_theme_font_override("font", Fonts.ui_bold())
		heading.add_theme_color_override("font_color", ACCENT.lightened(0.3))
		heading.add_theme_stylebox_override("normal", _bar(Color(ACCENT, 0.12), ACCENT, 14))
		var stripe := false
		for pair: Array in group[1]:
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _bar(Color(0.05, 0.1, 0.17, 0.7 if stripe else 0.4), Color(ACCENT, 0.4), 28))
			stripe = not stripe
			body.add_child(row)
			var line := HBoxContainer.new()
			row.add_child(line)
			var name_label := _label(String(pair[0]), 19, line)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_label.size_flags_stretch_ratio = 1.0
			var value := _label(String(pair[1]), 19, line)
			value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			value.size_flags_stretch_ratio = 1.5
			value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var text := String(pair[1])
			value.add_theme_font_override("font", FONT_NUM if text != "" and text.unicode_at(0) < 128 else Fonts.ui_bold())
			value.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))

static func _bar(fill: Color, bar: Color, left: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = bar
	style.border_width_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = left
	style.content_margin_right = 14
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style
