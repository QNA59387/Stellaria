extends Control
## Local ranking screen (source main.py state 'ranking'): four sort tabs, a detail view
## per record, and the admin flow (Shift+E, PIN, rename or delete).
## Plain lists and buttons only (MASTER_PLAN 1A); styling arrives after the prototype.
signal closed

const Store = preload("res://scripts/meta/score_store.gd")
const Badges = preload("res://scripts/meta/badges.gd")
const Report = preload("res://scripts/meta/report.gd")
const ADMIN_PIN := "1128" # Same value as the source (main.py submit_admin_pin).

var store: RefCounted
var catalog: Dictionary
var rows: Array = []
var tab := 0
var badge_index := 0
var detail_row: Variant = null
var detail_tab := 0
var admin_state := ""   # "", "pin", "active", "edit", "delete"
var admin_row: Variant = null
var message := ""
var column: VBoxContainer
var field: LineEdit
var row_buttons: Array[Button] = []

func setup(score_path: String, source_catalog: Dictionary) -> void:
	store = Store.new(score_path)
	catalog = source_catalog
	rows = store.load_rows()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("050d19")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	render()

func ranked() -> Array:
	return Report.ranking_rows(rows, tab, catalog.badges, badge_index)

func set_tab(index: int) -> void:
	tab = clampi(index, 0, 3)
	render()

func set_badge(index: int) -> void:
	badge_index = posmod(index, catalog.badges.size())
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

func request_admin() -> void:
	if admin_state != "": return
	admin_state = "pin"
	message = ""
	render()

func submit_pin(text: String) -> void:
	if text == ADMIN_PIN:
		admin_state = "active"
		message = ""
	else: message = "PIN이 올바르지 않습니다."
	render()

func begin_edit(row: Dictionary) -> void:
	if admin_state != "active": return
	admin_state = "edit"
	admin_row = row
	message = ""
	render()

func begin_delete(row: Dictionary) -> void:
	if admin_state != "active": return
	admin_state = "delete"
	admin_row = row
	message = ""
	render()

func confirm_admin(text: String = "") -> void:
	# ENTER in the edit or delete step (source: admin_update, then back to 'active').
	if admin_row == null or admin_state not in ["edit", "delete"]: return
	var id := String(admin_row.get("id", ""))
	var result: Dictionary = store.admin_rename(id, text) if admin_state == "edit" else store.admin_delete(id)
	if result.ok:
		rows = store.load_rows()
		admin_state = "active"
		admin_row = null
		message = ""
	else: message = String(result.error)
	render()

func cancel_admin() -> void:
	# ESC leaves the whole admin mode, as in the source.
	admin_state = ""
	admin_row = null
	message = ""
	render()

func close() -> void:
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.is_echo(): return
	var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if admin_state in ["pin", "edit", "delete"]:
		if key == KEY_ESCAPE: cancel_admin()
		elif key in [KEY_ENTER, KEY_KP_ENTER] and admin_state == "delete": confirm_admin()
		else: return
	elif detail_row != null:
		if key in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]: close_detail()
		elif key in [KEY_TAB, KEY_LEFT, KEY_RIGHT]: set_detail_tab(1 - detail_tab)
		else: return
	elif key == KEY_E and event.shift_pressed: request_admin()
	elif key in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]: close()
	elif key in [KEY_1, KEY_2, KEY_3, KEY_4]: set_tab([KEY_1, KEY_2, KEY_3, KEY_4].find(key))
	else: return
	get_viewport().set_input_as_handled()

func _label(text: String, font_size: int = 20, parent: Node = null) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	(parent if parent != null else column).add_child(label)
	return label

func _button(text: String, action: Callable, parent: Node = null) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	(parent if parent != null else column).add_child(button)
	return button

func row_text(index: int, row: Dictionary) -> String:
	var badges: Array = catalog.badges
	var name_text := String(row.get("name", "참가자"))
	if tab == 3:
		var badge: Dictionary = badges[badge_index]
		var tier := int(Badges.row_badges(badges, row).get(badge.id, 0))
		var orders: Variant = row.get("badge_orders")
		var order: Variant = orders.get(badge.id) if orders is Dictionary else null
		return "%d위   %s   [%s]   %s   %s" % [index + 1, name_text, catalog.badge_tier_names[mini(5, tier)],
			Badges.format_value(badge, Badges.row_metric(row, badge)), "#%d" % int(order) if tier >= 5 and order != null else "-"]
	var special := " ★" if Badges.row_has_special(badges, row) else ""
	return "%d위   %s%s   %s점   %.1fs   Lv %d" % [index + 1, name_text, special, Badges.with_commas(int(row.get("score", 0))), float(row.get("time", 0)), int(row.get("level", 0))]

func render() -> void:
	for child: Node in column.get_children():
		column.remove_child(child)
		child.queue_free()
	row_buttons.clear()
	field = null
	if detail_row != null:
		_render_detail()
		return
	_label("LEADERBOARD", 34)
	if store.warning != "": _label(store.warning, 16)
	var tabs := HBoxContainer.new()
	column.add_child(tabs)
	for i in Report.RANK_TABS.size():
		var tab_button := _button("%d %s%s" % [i + 1, Report.RANK_TABS[i], "  ◀" if i == tab else ""], set_tab.bind(i), tabs)
		tab_button.custom_minimum_size.x = 170
	if tab == 3:
		var picker := HBoxContainer.new()
		column.add_child(picker)
		_button("◀ 이전 배지", set_badge.bind(badge_index - 1), picker)
		_label("  %s  (%d / %d)  " % [String(catalog.badges[badge_index].name), badge_index + 1, catalog.badges.size()], 18, picker)
		_button("다음 배지 ▶", set_badge.bind(badge_index + 1), picker)
	if admin_state == "pin": _render_field("관리자 PIN 4자리", "", 4, true, submit_pin)
	elif admin_state == "edit": _render_field("이름 수정 (최대 24자) · ENTER 저장 · ESC 취소", String(admin_row.get("name", "")), Store.NAME_LIMIT, false, confirm_admin)
	elif admin_state == "delete":
		_label("이 기록을 삭제할까요?  %s" % String(admin_row.get("name", "")), 18)
		var choice := HBoxContainer.new()
		column.add_child(choice)
		_button("삭제 / ENTER", confirm_admin.bind(""), choice)
		_button("취소 / ESC", cancel_admin, choice)
	if message != "": _label(message, 16)
	var scroll := ScrollContainer.new()
	scroll.name = "RankingScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var listed := ranked()
	if listed.is_empty(): _label("저장된 기록이 없습니다.", 18, list)
	for i in listed.size():
		var row: Dictionary = listed[i]
		var line := HBoxContainer.new()
		list.add_child(line)
		var button := _button(row_text(i, row), open_detail.bind(row), line)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_buttons.append(button)
		if admin_state == "active":
			_button("이름 수정", begin_edit.bind(row), line)
			_button("삭제", begin_delete.bind(row), line)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	_button("메인 메뉴 / ESC", close, footer)
	if admin_state == "": _button("관리자 / Shift+E", request_admin, footer)
	elif admin_state == "active": _button("관리자 종료", cancel_admin, footer)
	_label("   기록을 누르면 배지와 상세 통계를 볼 수 있습니다 · 1~4 정렬", 15, footer)

func _render_field(title: String, value: String, limit: int, secret: bool, submit: Callable) -> void:
	_label(title, 18)
	field = LineEdit.new()
	field.text = value
	field.max_length = limit
	field.secret = secret
	field.custom_minimum_size.x = 420
	field.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# Submitting rebuilds the screen and frees this field, so the field cannot accept the
	# ENTER itself; mark it handled or the same press also reaches _unhandled_input (close).
	field.text_submitted.connect(func(text: String) -> void:
		submit.call(text)
		get_viewport().set_input_as_handled())
	# A focused field would spend the first ESC on ending its own edit mode.
	field.gui_input.connect(func(event: InputEvent) -> void:
		if not event.is_action_pressed("ui_cancel"): return
		cancel_admin()
		get_viewport().set_input_as_handled())
	column.add_child(field)
	field.grab_focus()
	field.caret_column = value.length()

func detail_lines() -> Array[String]:
	# Text of the detail view: badge list (tab 0) or the four statistic groups (tab 1).
	var lines: Array[String] = []
	if detail_row == null: return lines
	var badges: Array = catalog.badges
	if detail_tab == 0:
		var tiers: Dictionary = Badges.row_badges(badges, detail_row)
		var orders: Variant = detail_row.get("badge_orders")
		for badge: Dictionary in badges:
			var tier := int(tiers.get(badge.id, 0))
			var order: Variant = orders.get(badge.id) if orders is Dictionary else null
			lines.append("[%s] %s   %s%s" % [catalog.badge_tier_names[mini(5, tier)], String(badge.name),
				Badges.format_value(badge, Badges.row_metric(detail_row, badge)), "   #%d" % int(order) if tier >= 5 and order != null else ""])
	else:
		for group: Array in Report.ranking_detail_groups(detail_row):
			lines.append("■ " + String(group[0]))
			for pair: Array in group[1]: lines.append("    %s   %s" % [pair[0], pair[1]])
	return lines

func _render_detail() -> void:
	_label(String(detail_row.get("name", "참가자")), 30)
	_label("%s점  ·  %.1f초  ·  LEVEL %d" % [Badges.with_commas(int(detail_row.get("score", 0))), float(detail_row.get("time", 0)), int(detail_row.get("level", 0))], 17)
	var scroll := ScrollContainer.new()
	scroll.name = "DetailScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var body := Label.new()
	body.text = "\n".join(detail_lines())
	body.add_theme_font_size_override("font_size", 17)
	scroll.add_child(body)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	_button("배지%s" % ("  ◀" if detail_tab == 0 else ""), set_detail_tab.bind(0), footer)
	_button("상세 통계%s" % ("  ◀" if detail_tab == 1 else ""), set_detail_tab.bind(1), footer)
	_button("닫기 / ESC", close_detail, footer)
