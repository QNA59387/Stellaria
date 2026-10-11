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
	var layer: Dictionary = run.state.spawn_enemy(Vector2(390,280),16)
	layer.screen_time = 3.0
	layer.warning = 0.18
	layer.velocity = Vector2(55,15)
	run.state.mine_zones.append({"pos":Vector2(850,300),"age":0.08,"burst":1,"burst_at":0.16,"hits":1,"damage":28.0,"instant":true})
	run.state.paused = true
	run._update_hud()
	summary = "ID16 moving arm warning and exact-radius second-burst mine zone"
	ready_for_capture = true
