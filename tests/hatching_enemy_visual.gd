extends Node
var run: Node
var ready_for_capture := false
var summary := ""
func _ready() -> void: call_deferred("show_pattern")
func show_pattern() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	var parent: Dictionary = run.state.spawn_enemy(Vector2(430,280),21)
	parent.speed = 0
	parent.attack = 0.75
	var hatched: Dictionary = run.state.spawn_enemy(Vector2(790,280),1)
	hatched.hatchling = true
	hatched.velocity = Vector2(80,20)
	run.state.paused = true
	run._update_hud()
	summary = "live hatch warning parent and source-style hatchling silhouette"
	ready_for_capture = true
