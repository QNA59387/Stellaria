extends SceneTree
## Godot side of tests/compare_arcade_death.py. Keys and layouts mirror that script.
## Arcade is y-up: positions are reported as (x, 720 - y); player start (640, 340) is (640, 380) here.
const State = preload("res://scripts/core/run_state.gd")
func _initialize() -> void: call_deferred("snapshot")

func quiet(elapsed: float = 100.0) -> RefCounted:
	var s := State.new(); s.setup(root.get_node("App").source_catalog,77); s.surge_time = 300.0 # source SPIKE_TIME
	s.spawning = false; s.treasure_next = INF; s.elapsed = elapsed
	s.mid_boss_spawned = true; s.final_boss_spawned = true
	s.player = Vector2(640,380); s.hp = 1; s.max_hp = 100; s.shield = 0; s.stats.shield = 0; s.invincible = 0
	return s

func update(s: RefCounted, dt: float, movement: Vector2 = Vector2.ZERO, firing: bool = false) -> void:
	s.advance_frame(dt,movement,s.player,firing)

func bullet_case(steps: Array) -> Array:
	var s := quiet(); s.hurt(50)
	s.hostile.append({"pos":Vector2(100,620),"velocity":Vector2(100,0),"age":0.0,"radius":5.0,"damage":10.0,"source":0})
	var trail: Array = []
	for dt: float in steps:
		update(s,dt,Vector2.ZERO,true)
		trail.append([s.hostile[0].pos.x if not s.hostile.is_empty() else null,s.death_timer,s.over])
	return trail

func repeated(value: float, count: int) -> Array:
	var result: Array = []
	for i in count: result.append(value)
	return result

func snapshot() -> void:
	var result := {"duration":State.DEATH_DURATION}
	var s := quiet(); s.score = 1234; s.combo = 6; s.combo_timer = 2.0
	s.hurt(50)
	var start: Array = [s.dying,s.over,s.hp,s.death_timer,s.combo,[s.death_pos.x,720-s.death_pos.y]]
	var frames := 0
	var quarter: Array = []
	while not s.over and frames < 1000:
		update(s,1.0/60,Vector2.RIGHT,true); frames += 1
		if frames == 39: quarter = [s.dying,s.death_timer,s.elapsed,s.player.x,720-s.player.y]
	result.timeline = [start,quarter,frames,s.over,s.dying,s.elapsed,s.player.x,s.score]
	result.slow_motion_60fps = bullet_case(repeated(1.0/60,60))[-1]
	result.slow_motion_big_steps = bullet_case([1.0,0.1,2.0])
	result.slow_motion_30fps = bullet_case(repeated(1.0/30,30))[-1]
	s = quiet(); s.hurt(50)
	update(s,0.5)
	var before: Array = [s.death_timer,s.hp,s.dying]
	s.hurt(50); s.start_death()
	result.no_second_death = [before,[s.death_timer,s.hp,s.dying]]
	s = quiet(); s.hurt(50)
	s.hostile.append({"pos":s.player,"velocity":Vector2.ZERO,"age":0.0,"radius":5.0,"damage":10.0,"source":0})
	update(s,1.0/60)
	result.shot_passes_wreck = [s.hostile.size(),s.dying,s.hp]
	s = quiet(); s.active_buffs["rapid"] = 5.0; s.combo = 4; s.combo_timer = 2.0
	s.hurt(50)
	for frame in 60: update(s,1.0/60)
	result.frozen_clocks = [s.active_buffs.get("rapid"),s.elapsed,s.combo]
	s = quiet(); s.stats.revive = 1
	s.hurt(50)
	result.revive = [s.dying,s.over,s.hp,s.invincible,s.stat("revive")]
	s = quiet(); s.hurt(50); s.boss_intro = 1.0
	update(s,0.5)
	var held: Array = [s.boss_intro,s.death_timer]
	update(s,0.6); update(s,0.5)
	result.intro_holds_death = [held,[s.boss_intro,s.death_timer,s.dying]]
	s = quiet(); s.score = 500
	s.finish()
	result.give_up = [s.over,s.dying,s.score]
	s = quiet()
	var e: Dictionary = s.spawn_enemy(s.player,0)
	e.hp = 20; e.max_hp = 20; e.speed = 0; e.velocity = Vector2.ZERO
	s.tick(0,Vector2.ZERO,s.player,false)
	result.fatal_contact_kill = [s.kills,s.dying,s.over]
	s = quiet(); s.spawning = true; s.spawn_timer = 0; s.hurt(50)
	for frame in 120: update(s,1.0/60,Vector2.ZERO,true)
	result.spawn_while_dying = [s.enemies.size(),s.spawn_timer]
	s = quiet(); s.hurt(50)
	e = s.spawn_enemy(s.player,0); e.hp = 60; e.max_hp = 60; e.speed = 0; e.velocity = Vector2.ZERO
	update(s,1.0/60)
	result.recoil_while_dying = [e.hp,s.kills]
	s = quiet(); s.stats.drone = 2; s.hurt(50)
	e = s.spawn_enemy(Vector2(300,420),0); e.hp = 1e9; e.max_hp = 1e9; e.speed = 0; e.velocity = Vector2.ZERO
	for frame in 120: update(s,1.0/60,Vector2.RIGHT,true)
	result.drones_while_dying = [s.shots_fired,s.dying]
	s = quiet(); s.shield_lock = 5; s.player_burn_ticks = 3; s.player_burn_timer = 0.1
	s.hurt(50)
	for frame in 60: update(s,1.0/60)
	result.player_clocks = [s.invincible,s.shield_lock,s.player_burn_ticks,s.player_burn_timer,s.special_timer,s.fire_timer]
	s = quiet(); s.hurt(50)
	s.buff_pickups.append({"pos":s.player,"kind":"phase","age":0.0})
	update(s,1.0/60)
	result.pickup_while_dying = [s.buff_pickups.size(),s.powers_collected,s.phase_charges]
	print("DEATH_SEQUENCE_SNAPSHOT:"+JSON.stringify(result))
	quit()
