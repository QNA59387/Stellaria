extends Node
var run: Node
var ready_for_capture := false
var summary := ""
func _ready() -> void: call_deferred("show_patterns")
func show_patterns() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	for kind: int in [4,5]:
		var e: Dictionary = run.state.spawn_enemy(Vector2(250+(kind-4)*480,250),kind)
		e.speed = 0
		for i in 25: run.state.SpecialEnemies.step(run.state,e,1.0/60)
	summary = "two live warning states; natural patterns, fixed positions"
	run.state.paused = true
	run._update_hud()
	ready_for_capture = true
