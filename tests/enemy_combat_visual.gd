extends Node
var run: Node
var ready_for_capture := false
var hostile_count := 0
func _ready() -> void: call_deferred("show_patterns")
func show_patterns() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	for kind: int in [6,7,8]:
		var e: Dictionary = run.state.spawn_enemy(Vector2(300+(kind-6)*340,190),kind)
		e.speed = 0
	for i in 245:
		run.state.tick(1.0/60,Vector2.ZERO,Vector2.ZERO,false)
		run._update_hud()
		await get_tree().process_frame
	run.state.paused = true
	hostile_count = run.state.hostile.size()
	ready_for_capture = true
