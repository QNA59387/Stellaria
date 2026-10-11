extends Node
const Special = preload("res://scripts/combat/special_enemies.gd")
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
	run.state.hostile.clear()
	run.state.player = Vector2(640,560)
	var laser: Dictionary = run.state.spawn_enemy(Vector2(260,270),9)
	laser.speed = 0; laser.aim = Vector2(1120,380); laser.warning = 0; laser.laser = 0.72
	var sniper: Dictionary = run.state.spawn_enemy(Vector2(640,260),22)
	sniper.speed = 0; sniper.aim = Vector2(980,560); sniper.warning = 0.42
	Special.fire_sniper(run.state,sniper)
	var amplifier: Dictionary = run.state.spawn_enemy(Vector2(1010,270),10)
	amplifier.speed = 0; amplifier.buff_timer = 1.6
	var target: Dictionary = run.state.spawn_enemy(Vector2(1090,390),2)
	target.speed = 0; target.buff_stacks = 1
	run.state.paused = true
	run._update_hud()
	summary = "ID9 active laser, ID22 locked warning and round, ID10 radius and buffed target"
	ready_for_capture = true
	print("RANGED_SUPPORT_VISUAL: READY")
