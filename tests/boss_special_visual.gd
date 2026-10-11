extends Node
const Boss = preload("res://scripts/combat/boss_flow.gd")
const Special = preload("res://scripts/combat/boss_special.gd")
var run: Node
var ready_for_capture := false
var summary := ""
var case_id := 0
func _ready() -> void: call_deferred("prepare",1)
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4: prepare(int(event.keycode-KEY_1)+1)
func prepare(which: int) -> void:
	if not ready_for_capture and run != null: return
	ready_for_capture = false; case_id = which
	if run != null:
		run.queue_free(); await get_tree().process_frame
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run); await get_tree().process_frame
	run.set_physics_process(false)
	var s: RefCounted = run.state
	s.spawning = false; s.elapsed = 220 if which in [1,3] else 360
	s.player = Vector2(920,530)
	var e: Dictionary = Boss.begin(s,13 if which in [1,3] else 14)
	e.pos = Vector2(410,310); e.speed = 0; e.phase = 2 if int(e.kind) == 13 else 3
	e.hp = e.max_hp*(0.45 if int(e.kind) == 13 else 0.3)
	e.special_timer = 0; e.attack = 100; e.screen_time = 3; s.boss_intro = 0
	match which:
		1:
			Special.summon(s,e); Special.advance(s,0.7)
			var child: Dictionary = s.enemies[1]; child.pos = Vector2(670,570)
			Boss.advance_attacks(s,0.41)
			Special.special(s,e,0,true)
			var core: Dictionary = Special.core(s,e); core.pos = Vector2(720,300); core.life = 6.3
			summary = "MID: core immunity + active tether + shatter/radial warnings"
		2:
			s.boss_arena_radius = 300
			Special.constrain_boss(s,e); Special.constrain_player(s)
			Special.rotating(s,e,2); Boss.advance_attacks(s,2)
			e.boss_pattern = 2; Special.special(s,e,0,true)
			summary = "FINAL phase3: compressed arena + two active rotating beams + cage warnings"
		3:
			e.core_cycle = 1; Special.special(s,e,0,true)
			Special.summon(s,e); s.boss_summons[0].pos = Vector2(720,340)
			summary = "MID: teleport and summon warning circles"
		4:
			e.core_cycle = 1; Special.special(s,e,0,true)
			for frame in 48: s.Effects.hostile_step(s,1.0/60)
			e.overdrive_timer = 7.2
			summary = "FINAL: five timed homing shots + overdrive HUD"
	s.paused = true; run._update_hud(); ready_for_capture = true
	print("BOSS_SPECIAL_VISUAL: "+summary)
