extends Node
var run: Node
var ready_for_capture := false
func _ready() -> void: call_deferred("show_scaffold")
func show_scaffold() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	for i in 8:
		run.state.gems.append({"pos":Vector2(240+i*7,520),"value":i+1,"velocity":Vector2.ZERO,"attract":0.0})
	run.state.Progression.tick_merges(run.state,1.0)
	run.state.open_chest(0)
	run._select_card(0)
	for i in 100:
		run.state.tick(1.0/60,Vector2.ZERO,Vector2.ZERO,false)
		run._update_hud()
		await get_tree().process_frame
	ready_for_capture = true
