extends Node
const Boss = preload("res://scripts/combat/boss_flow.gd")
var run: Node
var ready_for_capture := false
var case_index := 0
var summary := ""
func _ready() -> void: call_deferred("prepare")
func prepare() -> void:
	show_case(1)
func _input(event: InputEvent) -> void:
	if ready_for_capture and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			show_case(event.keycode-KEY_1+1)
func show_case(index: int) -> void:
	if is_instance_valid(run):
		remove_child(run)
		run.queue_free()
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	run.state.elapsed = 180 if index <= 2 else 320
	run.state.player = Vector2(640,580)
	var kind := 13 if index <= 2 else 14
	var phase := index if index <= 2 else index-2
	var boss: Dictionary = Boss.begin(run.state,kind)
	boss.pos = Vector2(640,340)
	if phase >= 2:
		boss.hp = boss.max_hp*(0.5 if kind == 13 else (0.67 if phase == 2 else 0.34))
		for i in phase-1: run.state.tick(0,Vector2.ZERO,run.state.player,false)
	boss.phase_flash = 0
	run.state.boss_intro = 0
	run.state.paused = true
	run._update_hud()
	case_index = index
	summary = "boss=%d phase=%d; keys1..5 select actual Run HUD/render fixture" % [kind,phase]
	ready_for_capture = true
	print("BOSS_VISUAL: "+summary)
