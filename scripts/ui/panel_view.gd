extends RefCounted
## Builds the tabbed pause panel (source panels.draw) into a column of the host screen.
## The run screen and the main menu both host it; content comes from info_panel.gd.

const Info = preload("res://scripts/ui/info_panel.gd")
# Modal names of the host; the older single-purpose screens keep their names.
const KINDS := {Info.PAUSE: "pause", Info.METEORS: "codex", Info.ODDS: "probability", Info.OWNED: "card_catalog", Info.CARDS: "card_catalog"}
const SCROLL_NAMES := {Info.METEORS: "MeteorCodexScroll", Info.OWNED: "CardCatalogScroll", Info.CARDS: "CardCatalogScroll"}
const SCROLL_SIZE := Vector2(840, 330)

signal tab_selected(tab: int)
signal resume_requested
signal give_up_requested

var state: RefCounted
var catalog: Dictionary = {}
var discovered: Dictionary = {}
var in_run := true
var tab := Info.PAUSE
var tab_buttons: Array[Button] = []
var close_button: Button
var give_up_button: Button

func setup(run_state: RefCounted, source_catalog: Dictionary, found: Dictionary, from_run: bool) -> void:
	state = run_state
	catalog = source_catalog
	discovered = found
	in_run = from_run

static func kind(index: int) -> String:
	return String(KINDS.get(index, "panel"))

static func is_panel(modal_kind: String) -> bool:
	return modal_kind == "panel" or modal_kind in KINDS.values()

func next_tab(step: int) -> int:
	return posmod(tab + step, Info.TABS.size())

func fill(column: VBoxContainer, index: int) -> void:
	tab = clampi(index, 0, Info.TABS.size() - 1)
	tab_buttons.clear()
	give_up_button = null
	var heading := Label.new()
	heading.text = Info.title(tab, in_run)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	column.add_child(heading)
	var tabs := HFlowContainer.new()
	tabs.name = "PanelTabs"
	tabs.alignment = FlowContainer.ALIGNMENT_CENTER
	column.add_child(tabs)
	for i in Info.TABS.size():
		var button := Button.new()
		button.text = Info.title(i, in_run)
		button.toggle_mode = true
		button.button_pressed = i == tab
		button.add_theme_font_size_override("font_size", 16)
		button.custom_minimum_size = Vector2(88, 36)
		button.pressed.connect(func() -> void: tab_selected.emit(i))
		tabs.add_child(button)
		tab_buttons.append(button)
	if tab == Info.PAUSE:
		var hint := Label.new()
		hint.text = "좌우 방향키 또는 TAB: 탭 전환  ·  ESC: 닫기" + ("  ·  Q: 출격 포기" if in_run else "")
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 18)
		column.add_child(hint)
	else:
		var scroll := ScrollContainer.new()
		scroll.name = String(SCROLL_NAMES.get(tab, "PanelScroll"))
		scroll.custom_minimum_size = SCROLL_SIZE
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(scroll)
		var lines := Info.tab_lines(tab, state, catalog, discovered)
		if tab in [Info.OWNED, Info.CARDS]:
			# One entry per card so that long descriptions wrap inside the list.
			var entries := VBoxContainer.new()
			entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(entries)
			for line: String in lines: entries.add_child(_text(line, true))
		else:
			scroll.add_child(_text("\n".join(lines), tab != Info.METEORS))
	var actions := HBoxContainer.new()
	actions.name = "PanelActions"
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	column.add_child(actions)
	close_button = _action(actions, "계속하기 / ESC" if in_run else "닫기 / ESC", func() -> void: resume_requested.emit())
	if in_run and tab == Info.PAUSE:
		give_up_button = _action(actions, "출격 포기 / Q", func() -> void: give_up_requested.emit())
	close_button.grab_focus()

func _text(value: String, wrapped: bool) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 18)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if wrapped: label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _action(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(240, 42)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
