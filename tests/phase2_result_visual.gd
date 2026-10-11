extends Node
var run: Node
var ready_for_capture := false
func _ready() -> void: call_deferred("show_result")
func show_result() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.elapsed = 300
	run.state.score = 18420
	run.state.level = 12
	run.state.kills = 247
	run.state.max_combo = 38
	run.state.total_damage = 9130
	run.state.chests_opened = 3
	run.state.finish()
	await get_tree().process_frame
	ready_for_capture = true
