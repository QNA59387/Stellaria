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
	var comet: Dictionary = run.state.spawn_enemy(Vector2(820,270),20)
	comet.velocity = Vector2(260,40)
	comet.trail_started = true
	comet.trail_pos = Vector2(330,270)
	for i in 12:
		var ratio := float(i)/11.0
		run.state.trails.append({"pos":Vector2(330,270).lerp(comet.pos,ratio),"radius":comet.radius,"life":1.0+ratio*3.095,"owner":comet.id})
	run.state.player = run.state.trails[4].pos
	run.state.player_burn_ticks = 5
	run.state.player_burn_timer = 1.0
	run.state.paused = true
	run._update_hud()
	summary = "live comet, shrinking distance trail, and player burn marker"
	ready_for_capture = true
