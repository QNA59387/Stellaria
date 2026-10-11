extends Node
## Actual advancing Run + World; test-only high HP, never a paused snapshot.
var run: Node
var ready_for_capture := false
var simulated_seconds := 0.0
var observed_kinds: Dictionary = {}
var cursor := 0
var replenish := 0.0
func _ready() -> void:
	run = load("res://scenes/run.tscn").instantiate()
	add_child(run)
	run.set_physics_process(false)
	run.state.spawning = false
	run.state.elapsed = 240
	run.state.max_hp = 1000000000
	run.state.hp = run.state.max_hp
	ready_for_capture = true
func _physics_process(dt: float) -> void:
	if not ready_for_capture: return
	var s = run.state
	if not s.cards.is_empty():
		if s.chest_choices:
			if s.chest_selected < 0: run._select_card(0)
			elif s.Progression.chest_ready(s): run._confirm_chest_card()
		else: run._select_card(0)
	replenish -= dt
	if replenish <= 0:
		replenish = 1
		while s.has_spawn_slot():
			var kind: int = s.IMPLEMENTED_KINDS[cursor % s.IMPLEMENTED_KINDS.size()]
			cursor += 1
			var enemy: Dictionary = s.spawn_enemy(Vector2(120+(cursor%6)*190,150+(cursor%4)*125),kind)
			enemy.screen_time = 3.1
			observed_kinds[kind] = true
	var target := Vector2(640,420)+Vector2.from_angle(simulated_seconds*0.45)*Vector2(360,200)
	s.tick(dt,s.player.direction_to(target),target)
	simulated_seconds = s.elapsed-240
	run._update_hud()
