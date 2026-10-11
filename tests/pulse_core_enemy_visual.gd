extends Node
const Special = preload("res://scripts/combat/special_enemies.gd")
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
	var charging: Dictionary = run.state.spawn_enemy(Vector2(390,285),18)
	charging.screen_time = 3.0
	charging.warning = 0.36
	charging.velocity = Vector2(55,12)
	var emitter: Dictionary = run.state.spawn_enemy(Vector2(870,285),18)
	Special.fire_pulse_volley(run.state,emitter)
	for i in run.state.hostile.size():
		var bullet: Dictionary = run.state.hostile[i]
		bullet.pos = emitter.pos+bullet.velocity.normalized()*(58+float(i%3)*18)
	run.state.effect.emit("pulse_core",emitter.pos,Vector2.ZERO,Special.PULSE_RADIUS)
	run.state.paused = true
	run._update_hud()
	summary = "ID18 moving radius warning and twenty-four-direction pulse volley"
	ready_for_capture = true
