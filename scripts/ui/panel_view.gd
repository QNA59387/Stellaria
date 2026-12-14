extends RefCounted
## Builds the tabbed pause panel (source panels.draw) into a column of the host screen.
## The run screen and the main menu both host it; content comes from info_panel.gd.
## Look (user request 2026-10-18): a lattice backdrop, a display-font title with a rule, tab chips that glow when selected, run tiles and a key
## legend on the first tab, striped rows on the others (cards coloured by rarity) and glowing action buttons.

const Info = preload("res://scripts/ui/info_panel.gd")
const Backdrop = preload("res://scripts/ui/panel_backdrop.gd")
const Heading = preload("res://scripts/ui/panel_heading.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const Book = preload("res://scripts/ui/codex_book.gd")
const OddsBar = preload("res://scripts/ui/odds_bar.gd")
const Rich = preload("res://scripts/ui/rich.gd")
const AttrIcons = preload("res://scripts/ui/attr_icons.gd")
const DisplaySettings = preload("res://scripts/ui/display_settings.gd")
const VolumeBar = preload("res://scripts/ui/volume_bar.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")
const DamageReport = preload("res://scripts/ui/damage_report.gd")
const FONT_NUM := preload("res://assets/fonts/Orbitron-Bold.ttf")
# Modal names of the host; the older single-purpose screens keep their names.
const KINDS := {Info.PAUSE: "pause", Info.METEORS: "codex", Info.ODDS: "probability", Info.OWNED: "card_catalog", Info.CARDS: "card_catalog"}
const SCROLL_NAMES := {Info.METEORS: "MeteorCodexScroll", Info.OWNED: "CardCatalogScroll", Info.CARDS: "CardCatalogScroll", Info.BUFFS: "BuffCodexScroll", Info.SHIPS: "ShipCodexScroll"}
const SCROLL_SIZE := Vector2(840, 400)
const ACCENT := Color(0.28, 0.85, 1.0)
const TEXT := Color(0.86, 0.92, 0.98)
const MUTED := Color(0.55, 0.65, 0.76)

signal tab_selected(tab: int)
signal resume_requested
signal give_up_requested
signal pause_requested

var state: RefCounted
var catalog: Dictionary = {}
var discovered: Dictionary = {}
var in_run := true
var tab := Info.PAUSE
var tab_buttons: Array[Button] = []
var close_button: Button
var give_up_button: Button
var book: Control
## Empty in a normal ESC panel.  Tutorial embeds the same book with only the
## two learnable catalog tabs, not a second static imitation of it.
var visible_tabs: Array[int] = []

func setup(run_state: RefCounted, source_catalog: Dictionary, found: Dictionary, from_run: bool) -> void:
	state = run_state
	catalog = source_catalog
	discovered = found
	in_run = from_run

func set_visible_tabs(tabs: Array) -> void:
	visible_tabs.clear()
	for tab_id in tabs: visible_tabs.append(int(tab_id))

static func kind(index: int) -> String:
	return String(KINDS.get(index, "panel"))

static func is_panel(modal_kind: String) -> bool:
	return modal_kind == "panel" or modal_kind in KINDS.values()

func next_tab(step: int) -> int:
	if visible_tabs.is_empty(): return posmod(tab + step, Info.TABS.size())
	var at := visible_tabs.find(tab)
	return visible_tabs[posmod(at + step, visible_tabs.size())]

## Shows or hides the lattice behind the column (the host screen is the column's grandparent: screen > centre > column).
static func set_backdrop(column: Control, shown: bool) -> void:
	var host := column.get_parent().get_parent() if column.get_parent() != null else null
	if host == null: return
	var found := host.get_node_or_null("PanelBackdrop")
	if found == null and shown:
		found = Backdrop.new()
		host.add_child(found)
		host.move_child(found, 0)
	if found != null: found.visible = shown

func fill(column: VBoxContainer, index: int) -> void:
	tab = index if index in visible_tabs else clampi(index, 0, Info.TABS.size() - 1)
	tab_buttons.clear()
	give_up_button = null
	book = null
	set_backdrop(column, true)
	var heading := Heading.new()
	heading.text = Info.title(tab, in_run)
	column.add_child(heading)
	var tabs := HFlowContainer.new()
	tabs.name = "PanelTabs"
	tabs.alignment = FlowContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	column.add_child(tabs)
	var tabs_to_show: Array = visible_tabs.duplicate()
	if tabs_to_show.is_empty():
		for i in Info.TABS.size(): tabs_to_show.append(i)
	for i: int in tabs_to_show:
		var button := Button.new()
		button.text = Info.title(i, in_run)
		button.toggle_mode = true
		button.button_pressed = i == tab
		button.add_theme_font_size_override("font_size", 16)
		button.custom_minimum_size = Vector2(0, 38)
		_style_tab(button)
		button.pressed.connect(func() -> void: tab_selected.emit(i))
		tabs.add_child(button)
		tab_buttons.append(button)
	if tab == Info.PAUSE:
		column.add_child(_pause_summary())
	elif tab in [Info.METEORS, Info.OWNED, Info.CARDS, Info.BUFFS, Info.SHIPS]:
		book = Book.new()
		book.setup(self, tab, String(SCROLL_NAMES[tab]), false)
		column.add_child(book)
	elif tab == Info.SETTINGS:
		column.add_child(_settings())
	elif tab == Info.SOUND:
		column.add_child(_sound())
	elif tab == Info.CONTROLS:
		column.add_child(load("res://scripts/ui/controls_settings.gd").new(state, SCROLL_SIZE))
	else:
		var scroll := ScrollContainer.new()
		scroll.name = "PanelScroll"
		scroll.custom_minimum_size = SCROLL_SIZE
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.add_theme_stylebox_override("panel", _box(Color(0.02, 0.05, 0.09, 0.82), Color(ACCENT, 0.4), 1, 6, 10))
		_style_scrollbar(scroll)
		column.add_child(scroll)
		# One entry per line so that long text wraps inside the list and rows can carry their own look.
		var entries := VBoxContainer.new()
		entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entries.add_theme_constant_override("separation", 4)
		scroll.add_child(entries)
		if tab == Info.ODDS: _odds(entries)
		else: _rows(entries, Info.tab_lines(tab, state, catalog, discovered))
	var actions := HBoxContainer.new()
	actions.name = "PanelActions"
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	column.add_child(actions)
	close_button = _action(actions, "계속하기 / ESC" if in_run else "닫기 / ESC", ACCENT, func() -> void: resume_requested.emit())
	if in_run:
		if tab == Info.PAUSE:
			# 2026-10-29 (user): the ESC panel also offers a plain pause -- the field stays dimmed and still until P or the button.
			_action(actions, "일시 정지 / P", Color(1.0, 0.85, 0.4), func() -> void: pause_requested.emit())
		give_up_button = _action(actions, "출격 포기 / Q", Color(1.0, 0.4, 0.45), func() -> void: give_up_requested.emit())
	close_button.grab_focus()

# --- First tab: the run so far and the keys.
func _pause_summary() -> Control:
	var box := VBoxContainer.new()
	box.name = "PauseSummary"
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(0, SCROLL_SIZE.y)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var outer := box
	if in_run:
		# The damage record on the left (user request 2026-10-21), the run tiles beside it.
		var sides := HBoxContainer.new()
		sides.add_theme_constant_override("separation", 14)
		sides.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(sides)
		sides.add_child(DamageReport.new(state))
		var tiles_box := VBoxContainer.new()
		tiles_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tiles_box.alignment = BoxContainer.ALIGNMENT_CENTER
		sides.add_child(tiles_box)
		box = tiles_box
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(grid)
		var minutes := int(state.elapsed) / 60
		var tiles := [
			["생존 시간", "%02d:%02d" % [minutes, int(state.elapsed) % 60], ACCENT],
			["레벨", "Lv.%d" % state.level, Color(1.0, 0.78, 0.3)],
			["점수", _commas(int(state.score)), Color(0.6, 1.0, 0.7)],
			["격파", _commas(int(state.kills)), Color(1.0, 0.5, 0.5)],
			["콤보", "%d" % state.combo, Color(0.8, 0.6, 1.0)],
			["기체 체력", "%d / %d" % [int(ceilf(state.hp)), int(state.max_hp)], Color(0.45, 0.95, 0.95)]]
		for tile: Array in tiles: grid.add_child(_tile(String(tile[0]), String(tile[1]), tile[2]))
	return outer

func _tile(caption: String, value: String, colour: Color) -> Control:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.custom_minimum_size = Vector2(236, 92) # equal columns beside the damage record
	var style := _box(Color(0.03, 0.07, 0.12, 0.88), Color(colour, 0.55), 1, 8, 12)
	style.border_width_left = 4
	tile.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	tile.add_child(column)
	var name_label := Label.new()
	name_label.text = caption
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.add_theme_color_override("font_color", MUTED)
	column.add_child(name_label)
	var number := Label.new()
	number.text = value
	number.add_theme_font_override("font", FONT_NUM)
	number.add_theme_font_size_override("font_size", 28)
	number.add_theme_color_override("font_color", colour.lightened(0.25))
	number.add_theme_color_override("font_outline_color", Color(colour, 0.3))
	number.add_theme_constant_override("outline_size", 4)
	column.add_child(number)
	return tile

func _key_chip(key: String, meaning: String) -> Control:
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 8)
	var cap := Label.new()
	cap.text = key
	cap.custom_minimum_size = Vector2(52, 34)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.add_theme_font_override("font", FONT_NUM)
	cap.add_theme_font_size_override("font_size", 15)
	cap.add_theme_color_override("font_color", Color(0.9, 0.98, 1.0))
	var style := _box(Color(0.08, 0.16, 0.26, 0.95), Color(ACCENT, 0.85), 1, 5, 6)
	style.border_width_bottom = 3
	cap.add_theme_stylebox_override("normal", style)
	chip.add_child(cap)
	var words := Label.new()
	words.text = meaning
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 17)
	words.add_theme_color_override("font_color", TEXT)
	chip.add_child(words)
	return chip

# --- The other tabs.
func _rows(parent: Control, lines: Array[String]) -> void:
	var stripe := false
	var first := true
	for line: String in lines:
		if line.strip_edges() == "":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 6)
			parent.add_child(gap)
			continue
		if tab == Info.STATS and not line.begins_with("—") and line.contains("  ") and not line.begins_with(" "):
			parent.add_child(_stat_row(line, stripe))
			stripe = not stripe
			continue
		var label := _text(line, true)
		var heading := first and tab != Info.STATS or line.begins_with("—")
		first = false
		if heading:
			label.add_theme_color_override("font_color", ACCENT.lightened(0.3))
			label.add_theme_stylebox_override("normal", _bar(Color(ACCENT, 0.12), ACCENT))
		elif line.begins_with("    "):
			label.text = line.strip_edges()
			label.add_theme_color_override("font_color", TEXT if line.contains("●") else MUTED.lightened(0.25))
			label.add_theme_stylebox_override("normal", _bar(Color(0.04, 0.08, 0.13, 0.55), Color(ACCENT, 0.25), 28))
		else:
			label.add_theme_stylebox_override("normal", _bar(Color(0.05, 0.1, 0.17, 0.7 if stripe else 0.4), Color(ACCENT, 0.5)))
			stripe = not stripe
		if not heading and tab in [Info.OWNED, Info.CARDS, Info.BUFFS]:
			# The card texts here read like the cards (2026-10-29 user): numbers gold, key words coloured, terms underlined with
			# the card's hover box -- the same row look kept.
			var rich: RichTextLabel = Rich.label(label.text, 18)
			rich.add_theme_stylebox_override("normal", label.get_theme_stylebox("normal"))
			rich.add_theme_color_override("default_color", label.get_theme_color("font_color"))
			label.free()
			parent.add_child(rich)
			continue
		parent.add_child(label)

func _stat_row(line: String, stripe: bool) -> Control:
	var at := line.find("  ")
	var row := PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := _bar(Color(0.05, 0.1, 0.17, 0.7 if stripe else 0.4), Color(ACCENT, 0.5))
	row.add_theme_stylebox_override("panel", style)
	var inner := HBoxContainer.new()
	row.add_child(inner)
	# The stat's name in its colour (2026-10-24), the same colours as the cards' words.
	var stat_name := line.substr(0, at)
	var name_label := _text(stat_name, false)
	var tints: Array = load("res://scripts/ui/card_text.gd").colours(stat_name.strip_edges().split(" ", false))
	for tint: Variant in tints:
		if tint != null:
			name_label.add_theme_color_override("font_color", (tint as Color).lightened(0.15))
			style.border_color = tint
			break
	inner.add_child(name_label)
	var value := _text(line.substr(at).strip_edges(), false)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_override("font", FONT_NUM)
	value.add_theme_font_size_override("font_size", 17)
	value.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	inner.add_child(value)
	return row

## The settings tab: the window size and full screen (changes apply at once and are saved).
func _settings() -> Control:
	var body := HBoxContainer.new()
	body.name = "SettingsBody"
	body.custom_minimum_size = SCROLL_SIZE
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	body.add_child(column)
	DisplaySettings.resolution_buttons(column, func() -> void: tab_selected.emit(Info.SETTINGS), 520.0)
	return body

## The sound tab: seven kinds of sound, each with a bar and - / + buttons, a switch to mute it, its loudness in percent. Changes apply at once and
## are saved; a short sample on that kind's bus answers a change.
func _sound() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "SoundBody"
	scroll.custom_minimum_size = SCROLL_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	var game := DisplaySettings.app()
	var rows := [
		["master", "전체 소리", "모든 소리의 기준"],
		["music", "음악", "출격 중 흐르는 전투 음악"],
		["shot", "사격음", "내 기체가 쏘는 소리"],
		["hit", "타격 · 처치", "맞히는 소리, 격파, 경험치"],
		["enemy", "적 공격음", "적의 사격, 저격, 레이저"],
		["shield", "방어막", "방어막이 생기고 깨지는 소리"],
		["ambient", "환경음", "배경에 깔리는 낮은 소리"]]
	for entry: Array in rows:
		var key: String = entry[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		body.add_child(row)
		var names := VBoxContainer.new()
		names.custom_minimum_size = Vector2(210, 0)
		names.add_theme_constant_override("separation", 3)
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(names)
		var title := _text(String(entry[1]), false)
		title.add_theme_font_override("font", Fonts.ui_bold())
		title.add_theme_font_size_override("font_size", 19)
		names.add_child(title)
		var mute: Button = PlateButton.new()
		mute.name = "Mute_%s" % key
		mute.custom_minimum_size = Vector2(86, 44)
		mute.centred = true
		mute.toggle_mode = true
		mute.button_pressed = not game.is_muted(key)
		mute.text = "켜짐" if mute.button_pressed else "꺼짐"
		mute.focus_mode = Control.FOCUS_NONE # with focus it stayed lit after turning off (user report 2026-10-22)
		row.add_child(mute)
		var minus := _step_button("-", func() -> void: pass) # ASCII: the display font has no U+2212, so the button looked empty
		minus.name = "Less_%s" % key
		row.add_child(minus)
		var bar := VolumeBar.new()
		bar.set_value(game.volume(key))
		bar.name = "Volume_%s" % key
		bar.custom_minimum_size = Vector2(0, 44)
		row.add_child(bar)
		var plus := _step_button("+", func() -> void: pass)
		plus.name = "More_%s" % key
		row.add_child(plus)
		# The number: click it and type a value in steps of 1 (user request 2026-10-22).
		var number := LineEdit.new()
		number.name = "Number_%s" % key
		number.text = "%d%%" % roundi(game.volume(key) * 100.0)
		number.custom_minimum_size = Vector2(76, 0)
		number.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.flat = true
		number.select_all_on_focus = true
		number.add_theme_font_override("font", FONT_NUM)
		number.add_theme_font_size_override("font_size", 18)
		number.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
		row.add_child(number)
		# Off shows 0% and a dim bar; on brings the kept value back.
		var show := func() -> void:
			var on: bool = not game.is_muted(key)
			bar.set_value(game.volume(key) if on else 0.0)
			bar.modulate = Color.WHITE if on else Color(0.45, 0.45, 0.5)
			number.text = "%d%%" % (roundi(game.volume(key) * 100.0) if on else 0)
			mute.set_pressed_no_signal(on)
			mute.text = "켜짐" if on else "꺼짐"
		var apply := func(value: float) -> void:
			value = clampf(snappedf(value, 0.01), 0.0, 1.0)
			game.set_volume(key, value)
			if game.is_muted(key) and value > 0.0: game.set_muted(key, false)
			show.call()
			_feedback_sound(String(game.SOUND_BUSES[key]))
		show.call()
		var typed := func() -> void:
			var digits := number.text.replace("%", "").strip_edges()
			if digits.is_valid_float(): apply.call(clampf(float(digits), 0.0, 100.0) / 100.0)
			else: show.call()
			number.release_focus()
		number.text_submitted.connect(func(_t: String) -> void: typed.call())
		number.focus_exited.connect(func() -> void: typed.call())
		for connection in minus.pressed.get_connections(): minus.pressed.disconnect(connection.callable)
		for connection in plus.pressed.get_connections(): plus.pressed.disconnect(connection.callable)
		minus.pressed.connect(func() -> void: apply.call(snappedf(game.volume(key) - 0.01, 0.01)))
		plus.pressed.connect(func() -> void: apply.call(snappedf(game.volume(key) + 0.01, 0.01)))
		bar.changed.connect(func(value: float) -> void: apply.call(value))
		mute.toggled.connect(func(on: bool) -> void:
			game.set_muted(key, not on)
			show.call()
			if on: _feedback_sound(String(game.SOUND_BUSES[key])))
	return scroll

## A section heading: a plain label with a bar at its left (no rich text, so its height is known at once).
func _head(text: String, size: int, width: float) -> Label:
	var label := _text(text, false)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_stylebox_override("normal", _bar(Color(ACCENT, 0.12), ACCENT))
	label.custom_minimum_size = Vector2(width, 0)
	label.clip_text = true
	return label

func _step_button(text: String, action: Callable) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(54, 44)
	button.centred = true
	button.pressed.connect(action)
	return button

## A short sound on the given bus so a change of its loudness can be heard.
func _feedback_sound(bus: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var sound := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("StellariaAudio")
	if sound != null: sound.preview(bus)

## The odds tab: the share of every rarity (left) and of every attribute (right) as a coloured bar with its percentage.
func _odds(parent: Control) -> void:
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 22)
	sides.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(sides)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	sides.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	sides.add_child(right)
	# 2026-10-24: a header with the level and luck on the right, one strip showing the whole 100%, then a row per rarity with a whole
	# percent (decimals only under 1%; the rounding is settled on the rarest row of 1% or more so the column adds up to 100).
	left.add_child(_odds_head("카드 등급", "Lv.%d  ·  행운 ×%s" % [state.level, _short(state.luck_multiplier())]))
	var probabilities: Array[float] = state.tier_probabilities()
	var shares: Array[float] = []
	var colours: Array[Color] = []
	for i in probabilities.size():
		shares.append(probabilities[i] * 100.0)
		colours.append(Book.RARITY[mini(i, Book.RARITY.size() - 1)])
	left.add_child(_odds_strip(shares, colours))
	var shown := tidy_percents(shares)
	for i in probabilities.size():
		_odds_row(left, String(catalog.rarities[i]), colours[i], shown[i], shares[i] / 100.0, false)
	right.add_child(_odds_head("속성", "선택: " + state.attribute))
	var odds: Dictionary = state.attribute_odds()
	var group_shares: Array[float] = []
	var group_colours: Array[Color] = []
	for group: String in state.CardLines.GROUPS:
		group_shares.append(float(odds[group]))
		group_colours.append(AttrIcons.colour_of(group) if AttrIcons.has_icon(group) else Color(0.7, 0.76, 0.86))
	right.add_child(_odds_strip(group_shares, group_colours))
	var group_shown := tidy_percents(group_shares)
	var k := 0
	for group: String in state.CardLines.GROUPS:
		_odds_row(right, group, group_colours[k], group_shown[k], group_shares[k] / 100.0, group == state.attribute)
		k += 1

## Percent texts that add up to 100: whole numbers, one or two decimals only under 1%; the rounding goes to the last row of 1% or more.
static func tidy_percents(values: Array[float]) -> Array[String]:
	var out: Array[String] = []
	var numbers: Array[float] = []
	var total := 0.0
	for v in values:
		var n: float = (snappedf(v, 0.01) if v < 0.1 else snappedf(v, 0.1)) if v < 1.0 else roundf(v)
		numbers.append(n)
		total += n
	var last := -1
	for i in values.size():
		if numbers[i] >= 1.0: last = i
	if last >= 0: numbers[last] = snappedf(numbers[last] + (100.0 - total), 0.01)
	for n in numbers:
		out.append(("%d%%" % roundi(n)) if is_equal_approx(n, roundf(n)) else (_short(n) + "%"))
	return out

static func _short(n: float) -> String:
	var text := "%.2f" % n
	while text.ends_with("0"): text = text.left(text.length() - 1)
	if text.ends_with("."): text = text.left(text.length() - 1)
	return text

func _odds_head(caption: String, detail: String) -> Control:
	var row := HBoxContainer.new()
	var title := _text(caption, false)
	title.add_theme_font_override("font", Fonts.ui_bold())
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", ACCENT.lightened(0.3))
	row.add_child(title)
	var right_text := _text(detail, false)
	right_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_text.add_theme_font_size_override("font_size", 15)
	right_text.add_theme_color_override("font_color", MUTED.lightened(0.2))
	row.add_child(right_text)
	return row

## One bar for the whole 100%, each part in its colour.
func _odds_strip(shares: Array[float], colours: Array[Color]) -> Control:
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(0, 14)
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.draw.connect(func() -> void:
		var x := 0.0
		strip.draw_rect(Rect2(Vector2.ZERO, strip.size), Color(0, 0, 0, 0.45))
		for i in shares.size():
			var w: float = strip.size.x * shares[i] / 100.0
			strip.draw_rect(Rect2(x, 0, w, strip.size.y), colours[i])
			x += w
		strip.draw_rect(Rect2(Vector2.ZERO, strip.size), Color(1, 1, 1, 0.25), false, 1.0))
	return strip

func _odds_row(parent: Control, caption: String, colour: Color, percent: String, share: float, chosen: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var name_label := _text(caption + (" ◀" if chosen else ""), false)
	name_label.size_flags_horizontal = Control.SIZE_FILL
	name_label.custom_minimum_size = Vector2(74, 0)
	name_label.add_theme_font_override("font", Fonts.ui_bold())
	name_label.add_theme_color_override("font_color", colour.lightened(0.35))
	row.add_child(name_label)
	var bar := OddsBar.new()
	bar.share = share
	bar.colour = colour
	row.add_child(bar)
	var number := _text(percent, false)
	number.size_flags_horizontal = Control.SIZE_FILL
	number.custom_minimum_size = Vector2(84, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.add_theme_font_override("font", FONT_NUM)
	number.add_theme_font_size_override("font_size", 17)
	number.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	row.add_child(number)

func _text(value: String, wrapped: bool) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if wrapped: label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _action(parent: Node, text: String, colour: Color, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	style_action(button, colour)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

## The glowing action button look (also used by the give-up confirmation of the run screen).
static func style_action(button: Button, colour: Color) -> void:
	button.custom_minimum_size = Vector2(250, 48)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", colour.lightened(0.55))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal := _box(Color(colour, 0.14), Color(colour, 0.85), 2, 8, 10)
	var lit := _box(Color(colour, 0.34), colour.lightened(0.3), 2, 8, 10)
	lit.shadow_color = Color(colour, 0.45)
	lit.shadow_size = 10
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", lit)
	button.add_theme_stylebox_override("focus", lit)
	button.add_theme_stylebox_override("pressed", lit)
	button.add_theme_stylebox_override("disabled", normal)

func _style_tab(button: Button) -> void:
	button.add_theme_color_override("font_color", MUTED.lightened(0.2))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	var normal := _box(Color(0.04, 0.09, 0.15, 0.9), Color(ACCENT, 0.28), 1, 5, 9)
	var hover := _box(Color(0.07, 0.16, 0.26, 0.95), Color(ACCENT, 0.7), 1, 5, 9)
	var chosen := _box(Color(0.1, 0.34, 0.5, 0.98), ACCENT.lightened(0.2), 2, 5, 9)
	chosen.shadow_color = Color(ACCENT, 0.5)
	chosen.shadow_size = 8
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", chosen)
	button.add_theme_stylebox_override("hover_pressed", chosen)
	button.add_theme_stylebox_override("focus", hover)

func _style_scrollbar(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(10, 0)
	bar.add_theme_stylebox_override("scroll", _box(Color(0.02, 0.05, 0.09, 0.9), Color(0, 0, 0, 0), 0, 5, 0))
	var grab := _box(Color(ACCENT, 0.55), Color(0, 0, 0, 0), 0, 5, 0)
	var grab_lit := _box(Color(ACCENT, 0.85), Color(0, 0, 0, 0), 0, 5, 0)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_lit)
	bar.add_theme_stylebox_override("grabber_pressed", grab_lit)

static func _box(fill: Color, border: Color, border_width: int, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style

## A row background with a coloured bar on its left edge; `indent` pushes the text away from the bar.
static func _bar(fill: Color, bar: Color, left: int = 14, radius: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = bar
	style.border_width_left = 4
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = left
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style

static func _commas(value: int) -> String:
	var text := str(absi(value))
	var out := ""
	for i in text.length():
		if i > 0 and (text.length() - i) % 3 == 0: out += ","
		out += text[i]
	return ("-" if value < 0 else "") + out
