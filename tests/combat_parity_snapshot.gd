extends SceneTree
const State = preload("res://scripts/core/run_state.gd")
func _initialize() -> void: call_deferred("snapshot")
func fresh(time: float) -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.spawning = false; s.elapsed = time; s.player = Vector2(1000,600)
	s.shield = 0; s.shield_lock = 100; s.invincible = 10
	return s
func snapshot() -> void:
	var result := {}
	for kind: int in [0,15,23,26]:
		for birth: float in [0.0,59.99,60.0,299.99,300.0,360.0]:
			var s = fresh(birth)
			var e: Dictionary = s.spawn_enemy(Vector2(300,200),kind)
			e.hp = 40; e.max_hp = 100; e.speed = 0; e.velocity = Vector2.ZERO
			s.elapsed = maxf(birth,360)
			s.tick(0,Vector2.ZERO,s.player,false)
			result["health_%d_%.2f" % [kind,birth]] = [e.hp,e.max_hp,e.get("satellites",[])]
	for kind: int in [0,1,2,3]:
		for fps: int in [15,30,60,120]:
			var s = fresh(300)
			s.player = Vector2(1000,200)
			var e: Dictionary = s.spawn_enemy(Vector2(200,200),kind)
			e.speed = 100; e.velocity = Vector2(20,0)
			for frame in fps: s.tick(1.0/fps,Vector2.ZERO,s.player,false)
			result["motion_%d_%d" % [kind,fps]] = [e.pos.x,720-e.pos.y,e.velocity.x,-e.velocity.y]
	for kind: int in [0,4,5,23,24]:
		var s = fresh(300)
		var e: Dictionary = s.spawn_enemy(s.player,kind)
		e.hp = 100; e.max_hp = 100; e.speed = 0; e.velocity = Vector2.ZERO
		s.tick(0,Vector2.ZERO,s.player,false)
		result["contact_%d" % kind] = [e.hp,s.hp]
	for kind: int in [13,14]:
		for birth: float in [180.0,320.0,450.0]:
			var s = fresh(birth)
			var e: Dictionary = s.spawn_enemy(Vector2(300,200),kind)
			result["boss_spawn_%d_%d" % [kind,int(birth)]] = [e.hp,e.max_hp,e.radius,e.speed]
		for phase: int in range(2,3 if kind == 13 else 4):
			var s = fresh(320)
			var e: Dictionary = s.spawn_enemy(Vector2(300,200),kind)
			e.hp = e.max_hp*(0.5 if kind == 13 else (0.67 if phase == 2 else 0.34))
			for step in phase-1: s.tick(0,Vector2.ZERO,s.player,false)
			result["boss_phase_%d_%d" % [kind,phase]] = [e.phase,e.speed,e.hp,e.max_hp]
	print("PARITY_SNAPSHOT:"+JSON.stringify(result))
	quit()
