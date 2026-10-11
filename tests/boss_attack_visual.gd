extends Node
const Boss = preload("res://scripts/combat/boss_flow.gd")
var run: Node
var ready_for_capture := false
var summary := ""
func _ready() -> void: call_deferred("prepare")
func prepare() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	await get_tree().process_frame
	run.set_physics_process(false)
	run.state.spawning = false
	run.state.elapsed = 220
	run.state.player = Vector2(1000,570)
	var boss: Dictionary = Boss.begin(run.state,13)
	boss.pos = Vector2(400,310); boss.speed = 0; boss.phase = 2
	boss.hp = boss.max_hp*0.5; boss.screen_time = 3; boss.attack = 0
	Boss.step(run.state,boss,0,0)
	Boss.step(run.state,boss,0,0.951)
	boss.boss_pattern = 2; boss.attack = 0; boss.warning = 0
	Boss.step(run.state,boss,0,0)
	Boss.step(run.state,boss,0,0.951)
	Boss.advance_attacks(run.state,0)
	# Keep both the telegraphed triple beam and the first live ring visible.
	for hazard: Dictionary in run.state.boss_hazards: hazard.age = maxf(0,float(hazard.delay)-0.03)
	run.state.paused = true
	run.state.boss_intro = 0
	run._update_hud()
	summary = "mid boss phase2: staged triple laser + seventeen-shot ring + HUD"
	ready_for_capture = true
	print("BOSS_ATTACK_VISUAL: READY")
