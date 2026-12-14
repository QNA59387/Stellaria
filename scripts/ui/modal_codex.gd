extends Control
## Lobby Codex Modal: hosts the EXACT in-game PanelView + PanelBackdrop + PanelHeading + CodexBook system!
## - Visible tabs: 운석 (Info.METEORS), 카드 (Info.CARDS), 버프 (Info.BUFFS), 기체 업그레이드 (Info.SHIPS).
## - Identical lattice backdrop, glowing tab chips, search/filters, rotating previews, and ESC / arrow navigation.

const Info = preload("res://scripts/ui/info_panel.gd")
const PanelView = preload("res://scripts/ui/panel_view.gd")
const State = preload("res://scripts/core/run_state.gd")

signal closed

const LOBBY_TABS: Array[int] = [Info.METEORS, Info.CARDS, Info.BUFFS, Info.SHIPS]

var _subtab := 0
var _column: VBoxContainer
var _panel_view: RefCounted
var _dummy_state: RefCounted

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dummy_state = State.new()
	_dummy_state.setup(App.source_catalog, 1)
	_dummy_state.apply_ship(App.selected_ship)

	_panel_view = PanelView.new()
	_panel_view.setup(_dummy_state, App.source_catalog, App.discovered, false)
	_panel_view.set_visible_tabs(LOBBY_TABS)
	_panel_view.tab_selected.connect(func(next_tab: int) -> void:
		var idx := LOBBY_TABS.find(next_tab)
		if idx >= 0:
			_subtab = idx
			refresh())
	_panel_view.resume_requested.connect(_close)

	var center := CenterContainer.new()
	center.name = "CodexCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_column = VBoxContainer.new()
	_column.name = "CodexColumn"
	_column.custom_minimum_size = Vector2(900, 0)
	_column.add_theme_constant_override("separation", 12)
	center.add_child(_column)

	refresh()

func select_tab(idx: int) -> void:
	_subtab = clampi(idx, 0, LOBBY_TABS.size() - 1)
	refresh()

func refresh() -> void:
	if _column == null or _panel_view == null: return
	for c: Node in _column.get_children():
		_column.remove_child(c)
		c.queue_free()
	_panel_view.fill(_column, LOBBY_TABS[_subtab])

func _close() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("pause_codex") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
	elif event.is_action_pressed("ui_left"):
		if get_viewport().gui_get_focus_owner() is LineEdit: return
		get_viewport().set_input_as_handled()
		select_tab(posmod(_subtab - 1, LOBBY_TABS.size()))
	elif event.is_action_pressed("ui_right"):
		if get_viewport().gui_get_focus_owner() is LineEdit: return
		get_viewport().set_input_as_handled()
		select_tab(posmod(_subtab + 1, LOBBY_TABS.size()))
