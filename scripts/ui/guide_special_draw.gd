extends Control
## A real special-card draw inside the game guide (user request 2026-10-29): the game's own CardViews over a RunState opened on a
## special draw. Right click shows the next stage, a left click on a previewed card turns it back, a left click on a card takes it;
## after three picks a fresh draw is dealt. It stands in for the run screen with exactly the members CardView reads.

const State = preload("res://scripts/core/run_state.gd")
const CardView = preload("res://scripts/ui/card_view.gd")
const UPGRADE_CHARGE := 0.8
const UPGRADE_FLASH := 0.35
const UPGRADE_CLEAR := 0.35

var state: RefCounted
var card_age := 0.0
var upgrade_fx: Dictionary = {}
var manual_reveals: Array = []
var card_replaced_at: Dictionary = {}
var special_preview_index := -1
var special_preview_stage := 0
var special_preview_revision := 0
var card_advice: Dictionary = {}
var modal_kind := "cards"
var card_key := "guide"
var _row: HBoxContainer
var _views: Array = []
var _swallow := false
var hint := "우클릭 다음 레벨 보기 · 좌클릭 선택"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 40)
	add_child(_row)
	_deal()

func _deal() -> void:
	state = State.new()
	state.setup(get_tree().root.get_node("App").source_catalog, randi())
	state.apply_ship("orion")
	state._open_special_chest()
	card_age = 0.0
	card_replaced_at.clear()
	special_preview_index = -1
	_build()

func _build() -> void:
	for child in _row.get_children(): child.queue_free()
	_views.clear()
	manual_reveals.resize(state.cards.size())
	for i in state.cards.size():
		if manual_reveals[i] == null: manual_reveals[i] = -1.0
	for i in state.cards.size():
		var view := CardView.new()
		view.run = self
		view.index = i
		_row.add_child(view)
		var button := Button.new()
		button.flat = true
		button.modulate.a = 0.0
		button.focus_mode = Control.FOCUS_NONE
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.add_child(button)
		button.gui_input.connect(_card_input.bind(i))
		button.pressed.connect(_pick.bind(i))
		_views.append(view)

func _process(dt: float) -> void:
	card_age += dt
	_row.position = (size - _row.get_combined_minimum_size()) * 0.5
	_row.size = _row.get_combined_minimum_size()
	# Cards turn over by themselves one after another once dealt.
	for i in manual_reveals.size():
		if float(manual_reveals[i]) < 0.0 and card_age >= CardView.DEAL_STEP * float(i) + CardView.DEAL_TIME + 0.2:
			manual_reveals[i] = card_age

## CardView asks: a card still face down.
func _needs_reveal(index: int) -> bool:
	return index >= 0 and index < manual_reveals.size() and float(manual_reveals[index]) < 0.0

func reveal_card(index: int) -> void:
	if _needs_reveal(index): manual_reveals[index] = card_age

func _card_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton): return
	var button := (event as InputEventMouseButton).button_index
	if button == MOUSE_BUTTON_RIGHT and event.pressed:
		var card: Dictionary = state.cards[index]
		var cap := int(card.cap)
		# The face is the next level; right click shows only the levels after it, then the face again (user 2026-10-29).
		var owned := int(state.owned.get(card.id, 0))
		if special_preview_index != index and owned + 2 > cap: return
		if special_preview_index != index:
			special_preview_index = index
			special_preview_stage = owned + 2
		elif special_preview_stage + 1 <= cap:
			special_preview_stage += 1
		else:
			special_preview_index = -1
		special_preview_revision += 1
		hint = "%d레벨 미리보기 · 우클릭 다음 레벨 · 좌클릭 원래대로" % special_preview_stage if special_preview_index == index else "우클릭 다음 레벨 보기 · 좌클릭 선택"
		accept_event()
	elif button == MOUSE_BUTTON_LEFT:
		if event.pressed and special_preview_index == index:
			special_preview_index = -1
			special_preview_revision += 1
			hint = "우클릭 다음 레벨 보기 · 좌클릭 선택"
			_swallow = true
			get_viewport().set_input_as_handled()
		elif not event.pressed and _swallow:
			_swallow = false
			get_viewport().set_input_as_handled()

func _pick(index: int) -> void:
	if _needs_reveal(index) or index >= state.cards.size(): return
	var before: Array = state.cards.map(func(c: Dictionary) -> String: return String(c.id))
	if not state.apply_special(index): return
	special_preview_index = -1
	special_preview_revision += 1
	if not state.special_draw or state.cards.is_empty():
		_deal() # three picks made: a fresh draw
		return
	for i in mini(before.size(), state.cards.size()):
		if String(before[i]) == String(state.cards[i].id): continue
		manual_reveals[i] = CardView.DEAL_TIME + CardView.suspense_time(int(state.cards[i].tier))
		card_replaced_at[i] = card_age
	_build()
