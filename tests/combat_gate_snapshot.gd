extends SceneTree
## P3-03: moving-player hazard order against the original, not stationary timelines.
const State = preload("res://scripts/core/run_state.gd")
func _initialize() -> void: call_deferred("snapshot")

func fresh() -> RefCounted:
	var s := State.new()
	s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.spawning = false; s.mid_boss_spawned = true; s.final_boss_spawned = true
	s.treasure_next = INF; s.elapsed = 100; s.player = Vector2(640,380)
	s.hp = 1000; s.max_hp = 1000; s.shield = 0; s.stats.shield = 0
	return s

func summary(s: RefCounted) -> Array:
	return [s.hp,s.hits_taken,s.player.x,720-s.player.y,s.invincible,s.waves.size(),s.mine_zones.size()]

func snapshot() -> void:
	var result := {}
	for fps: int in [15,60,120]:
		for motion: int in [-1,0,1]:
			var s := fresh()
			s.velocity = Vector2(210*motion,0)
			s.waves.append({"pos":Vector2(524,380),"radius":100.0,"limit":300.0,"hit":false})
			s.advance_frame(1.0/fps,Vector2(motion,0),s.player,false)
			result["moving_wave_%d_%d" % [fps,motion]] = summary(s)
			s = fresh()
			s.velocity = Vector2(210*motion,0)
			s.trails.append({"pos":Vector2(640,380),"radius":24.0,"life":4.0,"owner":999})
			s.waves.append({"pos":Vector2(540,380),"radius":100.0,"limit":300.0,"hit":false})
			s.advance_frame(1.0/fps,Vector2(motion,0),s.player,false)
			result["trail_before_wave_%d_%d" % [fps,motion]] = summary(s)
	print("COMBAT_GATE_SNAPSHOT:"+JSON.stringify(result))
	quit()
