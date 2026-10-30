extends HBoxContainer
## The list-and-page layout of the codex tabs (user request 2026-10-18): names only on the left, the page of the chosen entry on the right.
##   meteors  the name ("???" until the meteor is killed once); the page has a slowly turning picture, the real numbers and the skills
##   cards    a bar in the rarity colour and the name; the page has the rarity, the attribute, the stages and the effect
##   buffs    the name in the buff's colour; the page has the orb, the effect and how it drops
## Selecting follows the mouse and the keyboard focus, so UP / DOWN walk through the list.
## Above the list (user request 2026-10-21) a search box (name or attribute) and a grade filter: meteors by kind
## (일반 / 특수 / 보스), cards by rarity and by sort (스페셜, 능력 카드, 특전). The buff tab has neither.

const Info = preload("res://scripts/ui/info_panel.gd")
const Rich = preload("res://scripts/ui/rich.gd")
const CodexData = preload("res://scripts/ui/codex_data.gd")
const State = preload("res://scripts/core/run_state.gd")
const MeteorPreview = preload("res://scripts/ui/meteor_preview.gd")
const BuffPreview = preload("res://scripts/ui/buff_preview.gd")
const AttrIcons = preload("res://scripts/ui/attr_icons.gd")
const Icons = preload("res://scripts/ui/icons.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const AttrBadge = preload("res://scripts/ui/attr_badge.gd")
const Fonts = preload("res://scripts/ui/fonts.gd")
const FONT_TITLE := preload("res://assets/fonts/BlackHanSans-Regular.ttf")
const FONT_NUM := preload("res://assets/fonts/Orbitron-Bold.ttf")
const ACCENT := Color(0.28, 0.85, 1.0)
const MUTED := Color(0.55, 0.65, 0.76)
const RARITY := [Color(0.62, 0.66, 0.72), Color(0.4, 0.88, 0.5), Color(0.36, 0.64, 1.0), Color(0.72, 0.5, 1.0), Color(1.0, 0.78, 0.3), Color(1.0, 0.4, 0.45), Color(0.6, 1.0, 0.95), Color(1.0, 0.3, 0.62)]
const LIST_WIDTH := 290.0
const PERK_COLOUR := Color(1.0, 0.72, 0.30)
const BODY_HEIGHT := 400.0

var view: RefCounted
var tab := Info.METEORS
var entries: Array[Dictionary] = []
## Everything the tab lists; `entries` is the part the search and the filter let through.
var all_entries: Array[Dictionary] = []
var buttons: Array[Button] = []
var search: LineEdit
var list: VBoxContainer
var filter_button: Button
var filter_panel: PanelContainer
## The filter's check boxes by name.
var grade_checks: Dictionary = {}
var attr_checks: Dictionary = {}
var selected := 0
var list_scroll: ScrollContainer
var page: PanelContainer
var page_scroll: ScrollContainer
var page_box: VBoxContainer
var preview: Control
var infected_view := false
var tutorial_mode := false

func setup(panel_view: RefCounted, tab_index: int, list_name: String, is_tutorial: bool = false) -> void:
	view = panel_view
	tab = tab_index
	tutorial_mode = is_tutorial
	name = "CodexBook"
	custom_minimum_size = Vector2(0, BODY_HEIGHT)
	add_theme_constant_override("separation", 14)
	_collect()
	var left := VBoxContainer.new()
	left.name = "CodexLeft"
	left.add_theme_constant_override("separation", 6)
	add_child(left)
	var searchable := tab in [Info.METEORS, Info.OWNED, Info.CARDS]
	if searchable:
		search = LineEdit.new()
		search.name = "CodexSearch"
		search.placeholder_text = "검색  (이름)"
		search.clear_button_enabled = true
		search.custom_minimum_size = Vector2(LIST_WIDTH, 36)
		search.add_theme_font_size_override("font_size", 16)
		search.add_theme_stylebox_override("normal", _box(Color(0.03, 0.07, 0.12, 0.95), Color(ACCENT, 0.45), 1, 5, 8))
		search.add_theme_stylebox_override("focus", _box(Color(0.05, 0.11, 0.18, 0.98), ACCENT, 2, 5, 8))
		search.text_changed.connect(func(_text: String) -> void: _apply_filter())
		left.add_child(search)
		# The filter folds out like the attribute and perk windows (user request 2026-10-22): grades, then attributes, each a coloured
		# check box; nothing ticked in a group means all of it.
		filter_button = Button.new()
		filter_button.name = "CodexFilter"
		filter_button.focus_mode = Control.FOCUS_NONE
		filter_button.toggle_mode = true
		filter_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		filter_button.custom_minimum_size = Vector2(LIST_WIDTH, 34)
		filter_button.add_theme_font_override("font", Fonts.button())
		filter_button.add_theme_font_size_override("font_size", 15)
		for key in ["normal", "hover", "pressed", "hover_pressed"]:
			filter_button.add_theme_stylebox_override(key, _box(Color(0.03, 0.07, 0.12, 0.95) if key == "normal" else Color(0.06, 0.13, 0.21, 0.98), Color(ACCENT, 0.45 if key == "normal" else 0.85), 1, 5, 8))
		filter_button.toggled.connect(func(on: bool) -> void:
			filter_panel.visible = on
			_label_filter())
		left.add_child(filter_button)
		filter_panel = PanelContainer.new()
		filter_panel.name = "CodexFilterPanel"
		filter_panel.visible = false
		filter_panel.add_theme_stylebox_override("panel", _box(Color(0.02, 0.05, 0.10, 0.97), Color(ACCENT, 0.6), 1, 6, 8))
		left.add_child(filter_panel)
		var groups := VBoxContainer.new()
		groups.add_theme_constant_override("separation", 4)
		filter_panel.add_child(groups)
		_fill_filter(groups)
		_label_filter()
	list_scroll = ScrollContainer.new()
	list_scroll.name = list_name
	list_scroll.custom_minimum_size = Vector2(LIST_WIDTH, BODY_HEIGHT - (82.0 if searchable else 0.0))
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.add_theme_stylebox_override("panel", _box(Color(0.02, 0.05, 0.09, 0.82), Color(ACCENT, 0.4), 1, 6, 6))
	_style_scrollbar(list_scroll)
	left.add_child(list_scroll)
	# The rows stop short of the scroll bar (2026-10-23: a hovered row and its rarity tag poked out beside it).
	var list_room := MarginContainer.new()
	list_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_room.add_theme_constant_override("margin_right", 16)
	list_room.clip_contents = true
	list_scroll.add_child(list_room)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	list_room.add_child(list)
	entries = all_entries.duplicate()
	_build_buttons()
	page = PanelContainer.new()
	page.name = "CodexPage"
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_stylebox_override("panel", _box(Color(0.03, 0.06, 0.11, 0.9), Color(ACCENT, 0.4), 1, 6, 14))
	add_child(page)
	page_scroll = ScrollContainer.new()
	page_scroll.name = "CodexPageScroll"
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_scrollbar(page_scroll)
	page.add_child(page_scroll)
	page_box = VBoxContainer.new()
	page_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_box.add_theme_constant_override("separation", 12)
	page_scroll.add_child(page_box)
	select(0)

func _build_buttons() -> void:
	for button: Button in buttons:
		list.remove_child(button)
		button.queue_free()
	buttons.clear()
	for child in list.get_children():
		if child.name.begins_with("Unusable"): list.remove_child(child); child.queue_free()
	for i in entries.size():
		if entries[i].get("unusable", false) and (i == 0 or not entries[i - 1].get("unusable", false)): list.add_child(_unusable_divider())
		var button := _entry_button(i)
		list.add_child(button)
		buttons.append(button)

## The filter's groups for this tab: meteors by kind; cards by grade (the seven rarities, 스페셜, 능력 카드, 특전) and by attribute.
func _fill_filter(holder: VBoxContainer) -> void:
	grade_checks.clear(); attr_checks.clear()
	var grades: Array = []
	if tab == Info.METEORS:
		grades = [["일반 운석", Color(0.75, 0.80, 0.90)], ["특수 운석", Color(0.75, 0.55, 1.0)], ["보스", Color(1.0, 0.40, 0.50)]]
	else:
		var rarities: Array = view.catalog.rarities
		for i in mini(7, rarities.size()): grades.append([String(rarities[i]), RARITY[i]])
		grades.append(["스페셜", RARITY[7]]); grades.append(["특전", PERK_COLOUR])
	_filter_group(holder, "등급" if tab != Info.METEORS else "종류", grades, grade_checks)
	# 카드 도감의 분류는 등급만 사용한다. 속성은 카드 상세 페이지에만 남긴다.

func _filter_group(holder: VBoxContainer, title: String, items: Array, into: Dictionary) -> void:
	var head := Label.new()
	head.text = title
	head.add_theme_font_override("font", Fonts.button())
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", ACCENT.lightened(0.3))
	holder.add_child(head)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 2)
	holder.add_child(flow)
	for item: Array in items:
		var box := CheckBox.new()
		box.text = String(item[0])
		box.focus_mode = Control.FOCUS_NONE
		var colour: Color = item[1]
		box.add_theme_font_size_override("font_size", 13)
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: box.add_theme_color_override(key, colour.lightened(0.25) if key != "font_color" else colour)
		box.add_theme_stylebox_override("normal", _box(Color(colour, 0.08), Color(colour, 0.35), 1, 4, 3))
		box.add_theme_stylebox_override("hover", _box(Color(colour, 0.16), Color(colour, 0.7), 1, 4, 3))
		box.add_theme_stylebox_override("pressed", _box(Color(colour, 0.28), colour, 1, 4, 3))
		box.add_theme_stylebox_override("hover_pressed", _box(Color(colour, 0.32), colour.lightened(0.2), 1, 4, 3))
		box.toggled.connect(func(_on: bool) -> void:
			_label_filter()
			_apply_filter())
		flow.add_child(box)
		into[String(item[0])] = box

## Ticks the given grades and attributes (the rest off) and applies them; used by the tests and the code that opens a tab pre-filtered.
func set_filter(grades: Array, attrs: Array = []) -> void:
	for key: String in grade_checks: (grade_checks[key] as CheckBox).set_pressed_no_signal(grades.has(key))
	for key: String in attr_checks: (attr_checks[key] as CheckBox).set_pressed_no_signal(attrs.has(key))
	_label_filter()
	_apply_filter()

func _ticked(checks: Dictionary) -> Array:
	var out: Array = []
	for key: String in checks:
		if (checks[key] as CheckBox).button_pressed: out.append(key)
	return out

func _label_filter() -> void:
	if filter_button == null: return
	var count := _ticked(grade_checks).size() + _ticked(attr_checks).size()
	filter_button.text = ("필터  %s" % ("▴" if filter_button.button_pressed else "▾")) + ("   %d개 선택" % count if count > 0 else "   전체")

## The grade an entry belongs to, by the filter's names.
func _grade_of(entry: Dictionary) -> String:
	if tab == Info.METEORS:
		var id := int(entry.id)
		return "일반 운석" if id in [0, 1, 2] else ("보스" if id in [13, 14] else "특수 운석")
	if bool(entry.get("special", false)): return "스페셜"
	if entry.has("line"): return String(view.catalog.rarities[clampi(int(entry.tier), 0, view.catalog.rarities.size() - 1)])
	if entry.has("perk"): return "특전"
	var rarities: Array = view.catalog.rarities
	return String(rarities[clampi(int(entry.tier), 0, rarities.size() - 1)])

func _attr_of(entry: Dictionary) -> String:
	if entry.has("card"): return String(view.state.CardLines.group_of(entry.card))
	if entry.has("line"): return String(entry.line.attr)
	return ""

## The words an entry is found by: its name and its attribute.
func _words(entry: Dictionary) -> String:
	var words := String(entry.name)
	if entry.has("card"): words += " " + String(view.state.CardLines.group_of(entry.card))
	elif entry.has("line"): words += " " + String(entry.line.attr)
	elif entry.has("perk"): words += " 특전"
	return words.to_lower()

## Keeps the entries that match the search words and the chosen filter, then rebuilds the list.
func _apply_filter() -> void:
	var query := search.text.strip_edges().to_lower() if search != null else ""
	var grades := _ticked(grade_checks)
	var attrs := _ticked(attr_checks)
	entries.clear()
	for entry: Dictionary in all_entries:
		if query != "" and not _words(entry).contains(query): continue
		if not grades.is_empty() and not grades.has(_grade_of(entry)) and not (_grade_of(entry) == "*" and grades.any(func(g: String) -> bool: return g in view.catalog.rarities)): continue
		if not attrs.is_empty() and not attrs.has(_attr_of(entry)): continue
		entries.append(entry)
	_build_buttons()
	select(0)

# --- What the list holds.
func _collect() -> void:
	var s: RefCounted = view.state
	match tab:
		Info.METEORS:
			var meteors: Array = view.catalog.meteors
			for id in CodexData.order(meteors):
				var meteor: Dictionary = meteors[id]
				var known: bool = view.discovered.has(id)
				all_entries.append({"name": String(meteor.name) if known else "???", "colour": CodexData.colour_of(meteor) if known else Color(0.5, 0.56, 0.66), "id": id, "known": known, "tier": -1})
		Info.OWNED, Info.CARDS:
			for card: Dictionary in Info.sorted_cards(s):
				var count := int(s.owned.get(card.id, 0))
				if tab == Info.OWNED and count == 0: continue
				var tier := int(card.tier)
				all_entries.append({"name": String(card.name), "colour": RARITY[mini(tier, RARITY.size() - 1)], "card": card, "count": count, "tier": tier, "dim": count == 0})
			# User request 2026-10-20: the attribute card lines, the special grade and the perks belong in
			# the codex too. Each keeps its own mechanic (shown on its page); none is an ordinary rarity.
			for line: Dictionary in s.CardLines.LINES:
				# A line is represented by each card that can actually be drawn, not by
				# an attribute bucket.  This makes every row obey the normal rarity
				# system and lets the rarity filter select it exactly.
				for index in line.values.size():
					var tier: int = int(index) if String(line.kind) == "rarity" else mini(3, int(index))
					if String(line.id) == "double_tap": tier = 4
					var picks := int(s.line_picks.get(s.CardLines.tier_key(String(line.id), index), 0))
					if tab == Info.OWNED and picks == 0: continue
					all_entries.append({"name": String(line.name), "colour": RARITY[mini(tier, RARITY.size() - 1)], "line": line, "line_index": index, "count": picks, "tier": tier, "dim": picks == 0})
			var specials: Array = s.special_pool.duplicate()
			specials.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.name) < String(b.name))
			for card: Dictionary in specials:
				var count := int(s.owned.get(card.id, 0))
				if tab == Info.OWNED and count == 0: continue
				all_entries.append({"name": String(card.name), "colour": RARITY[7], "card": card, "count": count, "tier": 7, "dim": count == 0, "special": true})
			var perk_keys: Array = s.Synergy.PERK_PAIRS.keys()
			perk_keys.sort()
			for stage in perk_keys.size():
				var level: int = int(perk_keys[stage])
				for perk: Dictionary in s.Synergy.PERK_PAIRS[level]:
					var taken := int(s.owned.get(perk.id, 0))
					if tab == Info.OWNED and taken == 0: continue
					all_entries.append({"name": String(perk.name), "colour": PERK_COLOUR, "perk": perk, "pair_key": level, "stage": stage + 1, "count": taken, "tier": -1, "dim": taken == 0})
			# Cards this ship is never offered go last, in grey, under 사용 불가능 (user request 2026-10-23).
			var ship: String = String(s.ship_id) if String(s.ship_id) != "" else String(Engine.get_main_loop().root.get_node("App").selected_ship) if Engine.get_main_loop().root.has_node("App") else "orion"
			var usable: Array[Dictionary] = []
			var unusable: Array[Dictionary] = []
			for entry: Dictionary in all_entries:
				if entry.has("card") and load("res://scripts/core/ship_kits.gd").excluded(ship, entry.card):
					entry.unusable = true
					entry.colour = Color(0.5, 0.53, 0.58)
					unusable.append(entry)
				else: usable.append(entry)
			var by_grade := func(a: Dictionary, b: Dictionary) -> bool:
				var at := 8 if a.has("perk") else int(a.tier)
				var bt := 8 if b.has("perk") else int(b.tier)
				if at != bt: return at < bt
				return String(a.name) < String(b.name)
			usable.sort_custom(by_grade)
			unusable.sort_custom(by_grade)
			all_entries = usable + unusable
		Info.BUFFS:
			for kind: String in Effects.BUFF_NAMES:
				all_entries.append({"name": String(Effects.BUFF_NAMES[kind]), "colour": Icons.BUFF_COLORS.get(kind, Color.WHITE), "kind": kind, "tier": -1})

## The line that opens the 사용 불가능 part of the list: a rule, the words, a rule.
func _unusable_divider() -> Control:
	var row := HBoxContainer.new()
	row.name = "UnusableDivider"
	row.custom_minimum_size = Vector2(0, 40)
	row.add_theme_constant_override("separation", 10)
	for k in 3:
		if k == 1:
			var words := Label.new()
			words.text = "사용 불가능"
			words.add_theme_font_size_override("font_size", 16)
			words.add_theme_color_override("font_color", Color(0.62, 0.66, 0.72))
			row.add_child(words)
		else:
			var rule := ColorRect.new()
			rule.color = Color(0.5, 0.53, 0.58, 0.7)
			rule.custom_minimum_size = Vector2(0, 2)
			rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(rule)
	return row

func _entry_button(i: int) -> Button:
	var entry: Dictionary = entries[i]
	var colour: Color = entry.colour
	var tier: int = entry.tier
	var dim: bool = bool(entry.get("dim", false)) or (tab == Info.METEORS and not bool(entry.known))
	var button := Button.new()
	button.toggle_mode = true
	button.text = String(entry.name)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.custom_minimum_size = Vector2(0, 38)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 18)
	var text_colour := colour.lightened(0.45) if tier >= 1 or tab != Info.CARDS else Color(0.86, 0.92, 0.98)
	if dim: text_colour = text_colour.darkened(0.45)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, text_colour if key == "font_color" else text_colour.lightened(0.35))
	var bar := colour.darkened(0.5) if dim else colour
	# A common card is just a bar; every rarity above it adds a wider bar, a glow and its name on the right.
	var thick := 4 + maxi(0, tier)
	button.add_theme_stylebox_override("normal", _row(Color(0.04, 0.08, 0.13, 0.7), bar, thick))
	button.add_theme_stylebox_override("hover", _row(Color(0.07, 0.14, 0.22, 0.95), bar.lightened(0.2), thick))
	# Chosen: a dark tinted row and a brighter bar, the name in white (2026-10-23: a pale fill washed the name out).
	var chosen := _row(Color(0.05, 0.10, 0.17, 0.98).lerp(colour, 0.14), bar.lightened(0.3), thick + 2)
	button.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	button.add_theme_color_override("font_hover_pressed_color", Color(1, 1, 1))
	button.add_theme_color_override("font_focus_color", Color(1, 1, 1))
	button.add_theme_stylebox_override("pressed", chosen)
	button.add_theme_stylebox_override("hover_pressed", chosen)
	button.add_theme_stylebox_override("focus", chosen)
	if tab == Info.CARDS or tab == Info.OWNED:
		var side := Label.new()
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		side.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Keep the owned count clear of the vertical scrollbar and its grabber.
		side.offset_right = -26
		side.add_theme_font_size_override("font_size", 13)
		side.add_theme_font_override("font", FONT_NUM)
		var count := int(entry.count)
		var rarity: String = String(view.catalog.rarities[tier]) if tier >= 0 else ""
		if entry.has("perk"): rarity = "특전"
		side.text = ("%s  ×%d" % [rarity, count]).strip_edges() if count > 0 else rarity
		side.add_theme_color_override("font_color", colour.lightened(0.2) if not dim else colour.darkened(0.3))
		button.add_child(side)
		button.add_theme_constant_override("h_separation", 0)
	button.pressed.connect(select.bind(i))
	button.focus_entered.connect(select.bind(i))
	button.mouse_entered.connect(func() -> void: if not button.button_pressed: select(i)) # the page opens under the mouse, no click needed
	return button

## Admin mode (2026-10-30 user): no input box -- the digits typed while the codex is open are watched, and 1128 turns admin mode on or
## off. Digits that went into the search box are taken back out.
var typed_digits := ""
const ADMIN_CODE := "1128"

func _input(event: InputEvent) -> void:
	if tutorial_mode: return # 1128 must never enable the real run's admin tool here.
	if not is_visible_in_tree() or not (event is InputEventKey) or not event.pressed or event.echo: return
	var key := event as InputEventKey
	var code: int = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	var digit := -1
	if code >= KEY_0 and code <= KEY_9: digit = code - KEY_0
	elif code >= KEY_KP_0 and code <= KEY_KP_9: digit = code - KEY_KP_0
	if digit < 0:
		typed_digits = ""
		return
	typed_digits = (typed_digits + str(digit)).right(ADMIN_CODE.length())
	if typed_digits != ADMIN_CODE: return
	typed_digits = ""
	toggle_admin.call_deferred()

## Leaving the codex -- closing it or moving to another tab, which builds a new book -- ends admin mode (2026-10-30 user).
func _exit_tree() -> void:
	if tutorial_mode: return
	var app: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("App")
	if app != null: app.admin_mode = false

func toggle_admin() -> void:
	var app: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("App")
	if app == null: return
	app.admin_mode = not bool(app.admin_mode)
	if search != null and search.text.ends_with(ADMIN_CODE):
		search.text = search.text.left(search.text.length() - ADMIN_CODE.length())
		search.text_changed.emit(search.text)
	select(selected)

func select(index: int) -> void:
	if entries.is_empty():
		_empty_page()
		return
	selected = clampi(index, 0, entries.size() - 1)
	for k in buttons.size(): buttons[k].set_pressed_no_signal(k == selected)
	for child: Node in page_box.get_children():
		page_box.remove_child(child)
		child.queue_free()
	preview = null
	page_scroll.scroll_vertical = 0
	var entry: Dictionary = entries[selected]
	match tab:
		Info.METEORS: _meteor_page(entry)
		Info.BUFFS: _buff_page(entry)
		_: _card_page(entry)

func _empty_page() -> void:
	for child: Node in page_box.get_children():
		page_box.remove_child(child)
		child.queue_free()
	var note := Label.new()
	note.text = "찾는 항목이 없습니다." if (search != null and search.text.strip_edges() != "") or (not _ticked(grade_checks).is_empty() or not _ticked(attr_checks).is_empty()) else "아직 획득한 카드가 없습니다."
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 20)
	note.add_theme_color_override("font_color", MUTED)
	page_box.add_child(note)

## The text of the page as plain words (for tests and for reading it aloud).
func page_text() -> String:
	var parts: Array[String] = []
	_collect_text(page_box, parts)
	return "\n".join(parts).replace(char(0x2060), "")

## Selects the meteor with this id (no effect on the other tabs).
func select_id(id: int) -> void:
	for i in entries.size():
		if int(entries[i].get("id", -1)) == id:
			select(i)
			return

func _collect_text(node: Node, parts: Array[String]) -> void:
	if node is RichTextLabel: parts.append((node as RichTextLabel).get_parsed_text())
	elif node is Label: parts.append((node as Label).text)
	for child: Node in node.get_children(): _collect_text(child, parts)

# --- The pages.
func _title(text: String, colour: Color, size: int = 32) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", FONT_TITLE)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour.lightened(0.3))
	label.add_theme_color_override("font_outline_color", Color(colour.darkened(0.6), 0.9))
	label.add_theme_constant_override("outline_size", 6)
	return label

func _stat_row(grid: GridContainer, caption: String, value: String, colour: Color = Color(1.0, 0.9, 0.55)) -> void:
	var name_label := Label.new()
	name_label.text = caption
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", MUTED)
	grid.add_child(name_label)
	var number := Label.new()
	number.text = value
	number.add_theme_font_override("font", FONT_NUM)
	number.add_theme_font_size_override("font_size", 18)
	number.add_theme_color_override("font_color", colour)
	grid.add_child(number)

func _rule(colour: Color) -> Control:
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(colour, 0.5)
	return rule

## TEMPORARY test tool (user request 2026-10-29): summon the meteor of this page into the run, plain or infected. Not for bosses.
## Shown only in admin mode (1128 typed in the codex, 2026-10-30 user).
func _test_summon_row(kind: int) -> void:
	if tutorial_mode: return
	var app: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("App")
	if app == null or not bool(app.admin_mode): return
	var s: RefCounted = view.state
	if s == null or not view.in_run or kind in s.BossFlow.KINDS: return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var note := Rich.label("테스트 소환 · %s" % String(view.catalog.meteors[kind].name), 16) # named even while the page is ??? (test only)
	row.add_child(note)
	for infected in [false, true]:
		var b := Button.new()
		b.text = "감염체 소환" if infected else "소환"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(130, 36)
		b.pressed.connect(func() -> void: s.spawn_test_enemy(kind, infected))
		row.add_child(b)
	page_box.add_child(row)

func _meteor_page(entry: Dictionary) -> void:
	var kind: int = entry.id
	var can_infect := CodexData.infected_available(kind)
	var showing_infected := can_infect and infected_view
	var colour: Color = Color("a64dff") if showing_infected else entry.colour
	_test_summon_row(kind)
	if not bool(entry.known):
		page_box.add_child(_title("???", colour, 40))
		page_box.add_child(Rich.label("아직 관측하지 못한 운석입니다.\n화면에서 마주치면 기록이 열립니다.", 20))
		return
	var meteor: Dictionary = view.catalog.meteors[kind]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	page_box.add_child(top)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _box(Color(0.02, 0.03, 0.09), Color(colour, 0.7), 2, 6, 2))
	top.add_child(frame)
	var picture := MeteorPreview.new()
	frame.add_child(picture)
	picture.show_kind(kind, view.catalog, showing_infected)
	preview = picture
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	top.add_child(side)
	if can_infect:
		var toggle := Button.new()
		toggle.name = "InfectedCodexToggle"
		toggle.toggle_mode = true
		toggle.button_pressed = showing_infected
		toggle.text = "감염 기록 보는 중  ◈" if showing_infected else "감염 기록 보기  ◇"
		toggle.tooltip_text = "일반 운석과 감염 운석의 기록을 전환합니다."
		toggle.custom_minimum_size = Vector2(0, 34)
		toggle.add_theme_font_override("font", Fonts.button())
		toggle.add_theme_font_size_override("font_size", 15)
		for key in ["normal", "hover", "pressed", "hover_pressed"]:
			toggle.add_theme_stylebox_override(key, _box(Color(0.18, 0.04, 0.28, 0.92), Color(colour, 0.9), 2, 5, 8))
		toggle.toggled.connect(func(on: bool) -> void:
			infected_view = on
			select(selected))
		side.add_child(toggle)
	side.add_child(_title(("감염된 " if showing_infected else "") + String(meteor.name), colour, 30))
	side.add_child(_rule(colour))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	side.add_child(grid)
	# The numbers as such a meteor spawns now in this run (user request 2026-10-22).
	var s: RefCounted = view.state if view.in_run else null
	var infected_hp := State.INFECTED_HEALTH if showing_infected else 1.0
	var infected_speed := State.INFECTED_SPEED if showing_infected else 1.0
	var infected_damage := State.INFECTED_DAMAGE if showing_infected else 1.0
	_stat_row(grid, "체력", CodexData.format_number(CodexData.health_now(meteor, s) * infected_hp), Color(1.0, 0.55, 0.55))
	_stat_row(grid, "속도", CodexData.format_number(CodexData.speed_now(meteor, s) * infected_speed), Color(0.5, 0.95, 1.0))
	_stat_row(grid, "접촉 피해", CodexData.format_number(CodexData.contact_of(kind) * infected_damage), Color(1.0, 0.7, 0.4))
	if showing_infected: _stat_row(grid, "크기", "+15%", Color(0.82, 0.55, 1.0))
	_stat_row(grid, "점수", CodexData.format_number(float(meteor.score)), Color(0.6, 1.0, 0.7))
	if s != null: side.add_child(Rich.label("지금(%02d:%02d) 나오는 운석 기준" % [int(s.elapsed) / 60, int(s.elapsed) % 60], 14))
	page_box.add_child(_rule(colour))
	if showing_infected:
		page_box.add_child(Rich.label("*감염 공통:* 체력 ×10 · 공격력 ×2 · 이동속도 +30% · 크기 +15% · 경험치 ×2\n" + CodexData.infected_text_of(kind), 19))
	else:
		page_box.add_child(Rich.label(CodexData.text_of(kind), 19))

func _buff_page(entry: Dictionary) -> void:
	var colour: Color = entry.colour
	var kind: String = entry.kind
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	page_box.add_child(top)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _box(Color(0.02, 0.03, 0.09), Color(colour, 0.7), 2, 6, 2))
	top.add_child(frame)
	var orb := BuffPreview.new()
	orb.kind = kind
	frame.add_child(orb)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	top.add_child(side)
	side.add_child(_title(String(entry.name), colour, 34))
	side.add_child(_rule(colour))
	side.add_child(Rich.label(String(Info.BUFF_DETAILS[kind]), 21))

func _card_page(entry: Dictionary) -> void:
	if entry.has("line"):
		_line_page(entry)
		return
	if entry.has("perk"):
		_perk_page(entry)
		return
	var card: Dictionary = entry.card
	var colour: Color = entry.colour
	var tier: int = entry.tier
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 8)
	page_box.add_child(tags)
	tags.add_child(_chip(String(view.catalog.rarities[tier]), colour))
	var group: String = view.state.CardLines.group_of(card)
	tags.add_child(AttrBadge.new().setup(group))
	page_box.add_child(_title(String(card.name), colour, 34))
	page_box.add_child(_rule(colour))
	var cap := int(card.cap)
	var count := int(entry.count)
	var stages := HBoxContainer.new()
	stages.add_theme_constant_override("separation", 5)
	page_box.add_child(stages)
	var caption := Label.new()
	caption.text = "보유"
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_color_override("font_color", MUTED)
	stages.add_child(caption)
	for k in cap:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(26, 10)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.color = colour if k < count else Color(colour, 0.18)
		stages.add_child(pip)
	var number := Label.new()
	number.text = "%d / %d" % [count, cap]
	number.add_theme_font_override("font", FONT_NUM)
	number.add_theme_font_size_override("font_size", 16)
	number.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	stages.add_child(number)
	page_box.add_child(Rich.label(load("res://scripts/ui/card_text.gd").live(null, card), 24))
	if String(card.get("note", "")) != "": # the card's cap or condition, small and grey as on the card
		var card_note := Label.new()
		card_note.text = String(card.note)
		card_note.add_theme_font_size_override("font_size", 16)
		card_note.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
		page_box.add_child(card_note)
	if bool(entry.get("special", false)):
		page_box.add_child(Rich.label("스페셜 등급: 보스를 쓰러뜨리면 열리는 스페셜 뽑기에서만 나옵니다. 일반 카드 뽑기에는 나오지 않습니다.", 17))
	if card.has("requires"):
		var before := ""
		for other: Dictionary in view.state.pool:
			if other.id == card.requires: before = String(other.name)
		if before != "": page_box.add_child(Rich.label("먼저 *%s*을(를) 얻어야 나옵니다." % before, 17))

## An attribute card line: its attribute, the values per rarity, the limit and how many times it was taken.
func _line_page(entry: Dictionary) -> void:
	var line: Dictionary = entry.line
	var colour: Color = entry.colour
	var lines_script: Script = view.state.CardLines
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 8)
	page_box.add_child(tags)
	var selected_tier := int(entry.get("tier", 0))
	tags.add_child(_chip(String(view.catalog.rarities[selected_tier]), colour))
	tags.add_child(AttrBadge.new().setup(String(line.attr)))
	page_box.add_child(_title(String(line.name), colour, 34))
	page_box.add_child(_rule(colour))
	page_box.add_child(Rich.label(lines_script.short_text(line), 24))
	# Each catalogue row is one concrete rarity. Show only that row's effect;
	# listing every rarity here made a rare card look as if it granted all tiers.
	var values: Array = line.values
	var unit := String(line.unit)
	var index := int(entry.line_index)
	page_box.add_child(Rich.label("효과 +%s%s" % [lines_script.number_text(float(values[index])), unit], 22))
	var held := Label.new()
	held.text = "보유 %d / %d" % [int(view.state.line_picks.get(lines_script.tier_key(String(line.id), index), 0)), int(lines_script.PER_TIER[index])]
	held.add_theme_font_size_override("font_size", 16)
	held.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
	page_box.add_child(held)
	if String(line.id) in lines_script.KEEP_LIMIT:
		var cap := Label.new()
		cap.text = "최대 %s%s" % [lines_script.number_text(float(line.limit)), unit]
		cap.add_theme_font_size_override("font_size", 15)
		cap.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74))
		page_box.add_child(cap)

## A perk: chosen once per run as one of a pair at its level; the same for every ship.
func _perk_page(entry: Dictionary) -> void:
	var perk: Dictionary = entry.perk
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 8)
	page_box.add_child(tags)
	tags.add_child(_chip("특전", PERK_COLOUR))
	tags.add_child(_chip("선택 %d" % int(entry.stage), PERK_COLOUR))
	page_box.add_child(_title(String(perk.name), PERK_COLOUR, 34))
	page_box.add_child(_rule(PERK_COLOUR))
	page_box.add_child(Rich.label(String(perk.description), 24))
	var other := ""
	for pair_perk: Dictionary in view.state.Synergy.PERK_PAIRS[int(entry.pair_key)]:
		if String(pair_perk.id) != String(perk.id): other = String(pair_perk.name)
	page_box.add_child(Rich.label("특전 게이지가 가득 찬 %d번째 선택에서 *%s*와(과) 둘 중 하나를 고릅니다. 판마다 한 번이며 모든 기체에 같습니다. 일반 카드 뽑기에는 나오지 않습니다." % [int(entry.stage), other], 17))
	if int(entry.count) > 0: page_box.add_child(Rich.label("이번 판에서 고른 특전입니다.", 17))

func _chip(text: String, colour: Color) -> Label:
	var chip := Label.new()
	chip.text = text
	chip.add_theme_font_size_override("font_size", 15)
	chip.add_theme_color_override("font_color", colour.lightened(0.5))
	var style := _box(Color(colour, 0.2), Color(colour, 0.85), 1, 4, 6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	chip.add_theme_stylebox_override("normal", style)
	return chip

# --- Looks.
static func _box(fill: Color, border: Color, border_width: int, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style

## A list row: a coloured bar on the left edge, square on that side.
static func _row(fill: Color, bar: Color, thickness: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = bar
	style.border_width_left = thickness
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 10 + thickness
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

static func _style_scrollbar(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(10, 0)
	bar.add_theme_stylebox_override("scroll", _box(Color(0.02, 0.05, 0.09, 0.9), Color(0, 0, 0, 0), 0, 5, 0))
	var grab := _box(Color(ACCENT, 0.55), Color(0, 0, 0, 0), 0, 5, 0)
	var grab_lit := _box(Color(ACCENT, 0.85), Color(0, 0, 0, 0), 0, 5, 0)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_lit)
	bar.add_theme_stylebox_override("grabber_pressed", grab_lit)
