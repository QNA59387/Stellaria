extends Node
var run: Node
var ready_for_capture := false

func _ready() -> void: call_deferred("show_effects")

func show_effects() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	run.state.stats.merge({"incendiary":1.0,"missile":1.0,"chain":1.0,"homing":1.0,"shots":2.0,"freeze":1.0,"drone":2.0,"orbit":3.0,"gravity":2.0,"sun":1.0},true)
	run.state.active_buffs = {"triple":12.0,"overcharge":10.0}
	for at: Vector2 in [Vector2(640,220),Vector2(685,250),Vector2(700,325),Vector2(495,230),Vector2(840,250)]:
		var e: Dictionary = run.state.spawn_enemy(at)
		e.hp = 5000
		e.max_hp = 5000
		e.speed = 0
	for i in 150:
		run.state.tick(1.0/60,Vector2.ZERO,Vector2(640,220))
		run._update_hud()
		await get_tree().process_frame
	run.state.buff_pickups.append({"pos":Vector2(410,460),"kind":"repair","age":0.0})
	run.state.buff_pickups.append({"pos":Vector2(790,480),"kind":"pierce","age":0.0})
	run.state.paused = true
	ready_for_capture = true
