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
	run.state.bullets.clear()
	run.state.player = Vector2(640,590)
	var lens: Dictionary = run.state.spawn_enemy(Vector2(190,270),15)
	lens.speed = 0
	run.state.bullets.append({"pos":Vector2(90,330),"velocity":Vector2(250,-90),"damage":10.0,"radius":4.0,"age":0.0,"hit":{},"pierce":0})
	Special.step_support(run.state,0.18)
	var prism: Dictionary = run.state.spawn_enemy(Vector2(460,270),17)
	prism.speed = 0; prism.prism_age = 2.2
	Special.emit_prism(run.state,prism)
	Special.step_prisms(run.state,0.6)
	var orbit: Dictionary = run.state.spawn_enemy(Vector2(770,270),23)
	orbit.speed = 0; orbit.support_timer = 0.6
	var protected: Dictionary = run.state.spawn_enemy(Vector2(845,365),0)
	protected.speed = 0; protected.ally_shields = [{"life":4.0,"active":true}]
	var rush: Dictionary = run.state.spawn_enemy(Vector2(1060,270),26)
	rush.pos = Vector2(1060,270); rush.speed = 0; rush.aim = Vector2(1060,650)
	rush.velocity = Vector2.DOWN*Special.RUSH_SPEED; rush.rush_stage = "warning"; rush.warning = 0.75
	run.state.paused = true
	run._update_hud()
	summary = "ID15 gravity field, ID17 rotating walls, ID23 satellites/shield, ID26 locked rush warning"
	ready_for_capture = true
	print("ADVANCED_SPECIAL_VISUAL: READY")
