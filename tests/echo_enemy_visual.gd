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
	var resting: Dictionary = run.state.spawn_enemy(Vector2(390,280),11)
	resting.velocity = Vector2(30,0)
	var boosted: Dictionary = run.state.spawn_enemy(Vector2(830,280),11)
	boosted.velocity = Vector2(140,0)
	boosted.echo_boost = log(140.0/30.0)/log(5.0)
	boosted.echo_boost_active = true
	run.state.paused = true
	run._update_hud()
	summary = "speed-30 echo and accelerated echo with minimal velocity wake"
	ready_for_capture = true
