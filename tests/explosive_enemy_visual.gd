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
	run.state.player = Vector2(640,390)
	var charging: Dictionary = run.state.spawn_enemy(Vector2(430,300),12)
	charging.screen_time = 3.0
	charging.warning = 0.32
	charging.velocity = Vector2.ZERO
	run.state.effect.emit("enemy_explosion",Vector2(860,300),Vector2.ZERO,150)
	run.state.paused = true
	run._update_hud()
	summary = "explosive meteor charge radius and detonation feedback"
	ready_for_capture = true
