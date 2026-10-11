extends Node
var run: Node
var ready_for_capture := false
var summary := ""
func _ready() -> void: call_deferred("show_fixture")
func show_fixture() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	await get_tree().process_frame
	run.set_physics_process(false)
	run.state.spawning = false
	run.state.enemies.clear()
	run.state.player = Vector2(640,520)
	var warning: Dictionary = run.state.spawn_enemy(Vector2(350,330),25)
	warning.speed = 0
	warning.screen_time = 3
	warning.attack = 4
	warning.warning = 0.45
	var spent: Dictionary = run.state.spawn_enemy(Vector2(920,330),25)
	spent.speed = 0
	spent.attack = 3
	run.state.waves.append({"pos":spent.pos,"radius":118.0,"limit":200.0,"hit":false})
	run.state.paused = true
	run._update_hud()
	summary = "ID25 moving warning and emitted expanding shockwave"
	ready_for_capture = true
	print("SHOCKWAVE_VISUAL: READY")
