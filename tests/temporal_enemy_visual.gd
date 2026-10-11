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
	var warper: Dictionary = run.state.spawn_enemy(Vector2(360,270),19)
	warper.screen_time = 3.0
	warper.warning = 0.55
	warper.aim = Vector2(560,300)
	warper.velocity = Vector2.ZERO
	var emitter: Dictionary = run.state.spawn_enemy(Vector2(880,270),19)
	Special.fire_temporal_volley(run.state,emitter)
	for i in run.state.hostile.size():
		var bullet: Dictionary = run.state.hostile[i]
		bullet.pos = emitter.pos+bullet.velocity.normalized()*(55+12*i)
		if i >= 5:
			bullet.target_locked = true
			bullet.target_pos = run.state.player
			bullet.turn_left = 0.2
	for i in 5:
		run.state.temporal_summons.append({"pos":Vector2(545+i*48,535),"life":0.16+0.11*i,"duration":0.8})
	run.state.paused = true
	run._update_hud()
	summary = "ID19 warp warning, ten temporal bullets, and five independent summon warnings"
	ready_for_capture = true
