extends RefCounted
## The look of the screens of a run that are not the field (user request 2026-10-18): the mission report, the record entry and the titles of the
## card screens. Static helpers that build styled controls into a parent; the run keeps the rules and the node names the tests use.

const Fonts = preload("res://scripts/ui/fonts.gd")
const Heading = preload("res://scripts/ui/panel_heading.gd")
const PlateButton = preload("res://scripts/ui/menu_button.gd")
const Medal = preload("res://scripts/ui/medal.gd")
const FONT_NUM := preload("res://assets/fonts/Orbitron-Bold.ttf")
const ACCENT := Color(0.28, 0.85, 1.0)
const MUTED := Color(0.55, 0.65, 0.76)
const GOLD := Color(1.0, 0.9, 0.55)

static func box(fill: Color, border: Color, border_width: int, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style

static func bar(fill: Color, colour: Color, left: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = colour
	style.border_width_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = left
	style.content_margin_right = 14
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style

## The title: Korean in the display font, a small English tag above it, a rule below.
static func heading(parent: Node, text: String, tag: String = "", size: int = 40) -> Label:
	var node := Heading.new()
	node.tag = tag
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	parent.add_child(node)
	return node

static func label(parent: Node, text: String, size: int = 19, colour: Color = Color(0.86, 0.92, 0.98)) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", colour)
	parent.add_child(node)
	return node

static func plate(parent: Node, text: String, action: Callable, width: float = 360.0, primary: bool = false) -> Button:
	var button: Button = PlateButton.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 54 if primary else 46)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.centred = true
	button.set("primary", primary)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

## A figure with its caption (score, time...).
static func tile(parent: Node, caption: String, value: String, colour: Color) -> Label:
	var holder := PanelContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := box(Color(0.03, 0.07, 0.12, 0.88), Color(colour, 0.55), 1, 8, 8)
	style.border_width_left = 4
	holder.add_theme_stylebox_override("panel", style)
	parent.add_child(holder)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	holder.add_child(column)
	var name_label := label(column, caption, 14, MUTED)
	name_label.clip_text = true
	var number := label(column, value, 22, colour.lightened(0.3))
	number.add_theme_font_override("font", FONT_NUM if value.unicode_at(0) < 128 else Fonts.ui_bold())
	return number

## The place a saved record took, large: gold for first, the podium colours for the next two.
static func rank_banner(parent: Node, rank: int) -> void:
	var colour := Color(1.0, 0.82, 0.3) if rank == 1 else (Color(0.85, 0.9, 0.97) if rank == 2 else (Color(0.9, 0.58, 0.34) if rank == 3 else ACCENT))
	var holder := PanelContainer.new()
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := box(Color(colour.darkened(0.75), 0.92), colour, 2, 10, 10)
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.shadow_color = Color(colour, 0.35)
	style.shadow_size = 16
	holder.add_theme_stylebox_override("panel", style)
	parent.add_child(holder)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	holder.add_child(row)
	var words := label(row, "랭킹 등록 완료", 20, Color.WHITE)
	words.add_theme_font_override("font", Fonts.ui_bold())
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var place := label(row, "%d위" % rank, 34, colour.lightened(0.2))
	place.add_theme_font_override("font", Fonts.ui_bold())
	if rank == 1:
		var crown := label(row, "최고 기록!", 20, colour)
		crown.add_theme_font_override("font", Fonts.ui_bold())
		crown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# A short pop when it appears.
	holder.pivot_offset = Vector2(160, 30)
	holder.scale = Vector2(1.25, 1.25)
	holder.modulate.a = 0.0
	var tween := holder.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "scale", Vector2.ONE, 0.45)
	tween.tween_property(holder, "modulate:a", 1.0, 0.25)

## Counts a number label up from zero (the report's figures when it first opens).
static func count_up(number: Label, target: float, format: Callable, seconds: float = 0.9) -> void:
	number.text = format.call(0.0)
	var tween := number.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void: number.text = format.call(v), 0.0, target, seconds)

## A tab chip (toggle): the selected one glows.
static func chip(parent: Node, text: String, selected: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_pressed = selected
	button.custom_minimum_size = Vector2(170, 42)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_font_override("font", Fonts.ui_bold())
	button.add_theme_color_override("font_color", MUTED.lightened(0.2))
	for key in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: button.add_theme_color_override(key, Color.WHITE)
	var normal := box(Color(0.04, 0.09, 0.15, 0.9), Color(ACCENT, 0.28), 1, 5, 10)
	var hover := box(Color(0.07, 0.16, 0.26, 0.95), Color(ACCENT, 0.7), 1, 5, 10)
	var chosen := box(Color(0.1, 0.34, 0.5, 0.98), ACCENT.lightened(0.2), 2, 5, 10)
	chosen.shadow_color = Color(ACCENT, 0.5)
	chosen.shadow_size = 8
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", chosen)
	button.add_theme_stylebox_override("hover_pressed", chosen)
	button.add_theme_stylebox_override("focus", hover)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

## A scroll frame with the thin glowing scrollbar.
static func frame(scroll: ScrollContainer) -> void:
	scroll.add_theme_stylebox_override("panel", box(Color(0.02, 0.05, 0.09, 0.82), Color(ACCENT, 0.4), 1, 6, 8))
	var scrollbar := scroll.get_v_scroll_bar()
	scrollbar.custom_minimum_size = Vector2(10, 0)
	scrollbar.add_theme_stylebox_override("scroll", box(Color(0.02, 0.05, 0.09, 0.9), Color(0, 0, 0, 0), 0, 5, 0))
	scrollbar.add_theme_stylebox_override("grabber", box(Color(ACCENT, 0.55), Color(0, 0, 0, 0), 0, 5, 0))
	scrollbar.add_theme_stylebox_override("grabber_highlight", box(Color(ACCENT, 0.85), Color(0, 0, 0, 0), 0, 5, 0))
	scrollbar.add_theme_stylebox_override("grabber_pressed", box(Color(ACCENT, 0.85), Color(0, 0, 0, 0), 0, 5, 0))

## One badge of the report: a medal, the badge and its value, the next goal and, for gold, the order it was earned in.
static func badge_row(parent: Node, medal_tier: int, tier_name: String, colour: Color, badge_name: String, value_text: String, next_text: String, order: int) -> void:
	var plate_box := PanelContainer.new()
	var style := box(Color(0.04, 0.09, 0.15, 0.85), Color(colour, 0.5 if medal_tier > 0 else 0.25), 1, 6, 6)
	style.border_width_left = 5
	style.content_margin_right = 22
	plate_box.add_theme_stylebox_override("panel", style)
	parent.add_child(plate_box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	plate_box.add_child(line)
	var medal := Medal.new()
	medal.tier = medal_tier
	medal.tier_name = tier_name
	medal.colour = colour
	line.add_child(medal)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(names)
	var title := label(names, badge_name, 20, Color.WHITE if medal_tier > 0 else MUTED.lightened(0.2))
	title.add_theme_font_override("font", Fonts.ui_bold())
	if next_text != "":
		var goal := label(names, "다음  " + next_text, 14, MUTED)
		goal.add_theme_font_override("font", Fonts.ui())
	var value := label(line, value_text, 21, GOLD if medal_tier > 0 else MUTED)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_theme_font_override("font", FONT_NUM if value_text.unicode_at(0) < 128 else Fonts.ui_bold())
	if order >= 0:
		var tag := label(line, "#%d" % order, 17, Color(1.0, 0.78, 0.3))
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.add_theme_font_override("font", FONT_NUM)

## A statistics group: a heading with a bar and striped name / value rows.
static func stat_group(parent: Node, title: String, pairs: Array) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	parent.add_child(column)
	var head := label(column, title, 17, ACCENT.lightened(0.3))
	head.add_theme_font_override("font", Fonts.ui_bold())
	head.add_theme_stylebox_override("normal", bar(Color(ACCENT, 0.12), ACCENT, 10))
	var stripe := false
	for pair: Array in pairs:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", bar(Color(0.05, 0.1, 0.17, 0.7 if stripe else 0.4), Color(ACCENT, 0.4), 12))
		stripe = not stripe
		column.add_child(row)
		var line := HBoxContainer.new()
		row.add_child(line)
		var name_label := label(line, String(pair[0]), 15)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		var text := String(pair[1])
		var value := label(line, text, 15, GOLD)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_override("font", FONT_NUM if text != "" and text.unicode_at(0) < 128 else Fonts.ui_bold())

## The text field of the record entry.
static func entry_field(edit: LineEdit, number: bool) -> void:
	edit.custom_minimum_size = Vector2(420, 62)
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.add_theme_font_override("font", FONT_NUM if number else Fonts.ui_bold())
	edit.add_theme_font_size_override("font_size", 32 if number else 28)
	edit.add_theme_color_override("font_color", Color.WHITE)
	edit.add_theme_color_override("font_placeholder_color", Color(MUTED, 0.6))
	edit.add_theme_color_override("caret_color", ACCENT)
	edit.add_theme_stylebox_override("normal", box(Color(0.03, 0.07, 0.12, 0.95), Color(ACCENT, 0.45), 2, 6, 10))
	var focused := box(Color(0.04, 0.1, 0.17, 0.98), ACCENT, 2, 6, 10)
	focused.shadow_color = Color(ACCENT, 0.4)
	focused.shadow_size = 8
	edit.add_theme_stylebox_override("focus", focused)

## The steps of the record entry as pills: the current one lit.
static func steps(parent: Node, names: Array, current: int) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	for i in names.size():
		var lit := i == current
		var pill := label(row, "%d  %s" % [i + 1, names[i]], 17, Color.WHITE if lit else MUTED)
		pill.add_theme_font_override("font", Fonts.ui_bold())
		var style := box(Color(0.1, 0.34, 0.5, 0.95) if lit else Color(0.04, 0.09, 0.15, 0.8), ACCENT if lit else Color(ACCENT, 0.25), 2 if lit else 1, 14, 6)
		style.content_margin_left = 16
		style.content_margin_right = 16
		pill.add_theme_stylebox_override("normal", style)

## The framed card of the record entry.
static func entry_card(parent: Node) -> VBoxContainer:
	var holder := PanelContainer.new()
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.custom_minimum_size = Vector2(620, 0)
	var style := box(Color(0.03, 0.07, 0.12, 0.9), Color(ACCENT, 0.4), 1, 10, 22)
	style.shadow_color = Color(ACCENT, 0.12)
	style.shadow_size = 14
	holder.add_theme_stylebox_override("panel", style)
	parent.add_child(holder)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	holder.add_child(column)
	return column

## One line of the record entry: its name, a 필수 / 선택 tag and the field. A field that is not being typed is shown read-only and dimmed.
static func entry_line(parent: Node, caption: String, tag: String, number: bool, active: bool, placeholder: String) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var names := VBoxContainer.new()
	names.custom_minimum_size = Vector2(96, 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 2)
	row.add_child(names)
	var title := label(names, caption, 22, Color.WHITE if active else MUTED)
	title.add_theme_font_override("font", Fonts.ui_bold())
	var required := tag == "필수"
	var tag_colour := Color(1.0, 0.72, 0.4) if required else Color(0.55, 0.9, 0.7)
	var pill := label(names, tag, 13, tag_colour)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.add_theme_font_override("font", Fonts.ui_bold())
	var pill_style := box(Color(tag_colour, 0.12), Color(tag_colour, 0.6), 1, 9, 2)
	pill_style.content_margin_left = 9
	pill_style.content_margin_right = 9
	pill.add_theme_stylebox_override("normal", pill_style)
	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	entry_field(edit, number)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 58)
	edit.add_theme_font_size_override("font_size", (30 if number else 26) if active or edit.text != "" else 20)
	if not active:
		edit.editable = false
		edit.focus_mode = Control.FOCUS_NONE
		edit.add_theme_color_override("font_uneditable_color", Color(0.75, 0.85, 0.95))
		edit.add_theme_stylebox_override("read_only", box(Color(0.02, 0.05, 0.09, 0.7), Color(ACCENT, 0.18), 1, 6, 10))
	row.add_child(edit)
	return edit
