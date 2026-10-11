extends Node
## Focused visual harness for the longest card text at the minimum supported size.

func _ready() -> void:
	call_deferred("show_longest_card")

func show_longest_card() -> void:
	get_window().size = Vector2i(960, 540)
	var run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.state.spawning = false
	run.set_physics_process(false)
	var longest_card: Dictionary = {}
	for card: Dictionary in run.state.pool:
		if String(card.id) == "nova":
			longest_card = card
			break
	if longest_card.is_empty():
		push_error("nova card missing from source catalog")
		return
	run.state.cards.clear()
	run.state.cards.append(longest_card)
	run._show_cards()
