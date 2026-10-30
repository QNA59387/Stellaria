extends "res://scripts/ui/guide_special_draw.gd"
const GuideZoneShip = preload("res://scripts/ui/guide_zone.gd")
## The game guide's card page (user request 2026-10-29): a real level-up draw with the game's own cards -- they lie face down, turn
## over at a click, and a click on a turned card takes it; then a fresh draw is dealt. No enemies,
## no picture of a run (the old screenshot showed a test ship's 1,290,000 health).

func _ready() -> void:
	hint = "카드를 눌러 뒤집고, 한 장을 골라 보세요"
	super._ready()

func _deal() -> void:
	state = State.new()
	state.setup(get_tree().root.get_node("App").source_catalog, randi())
	state.apply_ship(GuideZoneShip.chosen_ship)
	state.max_hp = 100.0; state.hp = 100.0
	state.cards.assign(state.draw_cards(state.available_cards(), 3))
	card_age = 0.0
	card_replaced_at.clear()
	special_preview_index = -1
	manual_reveals.clear()
	_build()

func _card_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _needs_reveal(index):
		reveal_card(index)
		accept_event()

func _pick(index: int) -> void:
	if _needs_reveal(index) or index >= state.cards.size(): return
	# The picked card is swapped for a new one, face down; the other two stay (2026-10-30 user).
	var name := String(state.cards[index].get("name", ""))
	var shown: Array = state.cards.map(func(c: Dictionary) -> String: return String(c.id))
	var fresh: Array = state.available_cards().filter(func(c: Dictionary) -> bool: return not shown.has(String(c.id)))
	if fresh.is_empty(): return
	state.cards[index] = state.draw_cards(fresh, 1)[0]
	hint = "%s 선택! 그 자리에 새 카드가 나옵니다" % name
	manual_reveals[index] = -1.0
	_build()

## The cards wait face down for the player (no turning by themselves here).
func _process(dt: float) -> void:
	card_age += dt
	_row.position = (size - _row.get_combined_minimum_size()) * 0.5
	_row.size = _row.get_combined_minimum_size()
